//! `plugin:sql` (tauri-plugin-sql 2.3.0, sqlite driver) on rusqlite, byte-compatible with the desktop app.
//!
//! What the desktop does, read from the exact upstream versions (upstream src-tauri/Cargo.lock):
//! - tauri-plugin-sql 2.3.0 `wrapper.rs`: bind JSON null -> NULL, string -> TEXT, number -> f64 (REAL),
//!   anything else (bool, array, object) -> the value's JSON text (sqlx `Encode for JsonValue` = Json<T> text).
//!   `select` rows are ordered maps column name -> value; `execute` returns (rows_affected, last_insert_id).
//! - tauri-plugin-sql 2.3.0 `decode/sqlite.rs` + sqlx-sqlite 0.8.6 `value.rs`: a value is decoded by its runtime
//!   storage class: TEXT -> string (invalid UTF-8 -> null), INTEGER -> i64, REAL -> f64, BLOB -> array of bytes,
//!   NULL -> null.
//! - sqlx-sqlite 0.8.6 `arguments.rs`: parameters `?NNN` / `$NNN` take argument NNN (1-based, not offset by
//!   earlier statements); anonymous `?` take the next argument, counting across the statements of one query;
//!   a parameter past the end of the values stays NULL; `:name` / `@name` are an error.
//! - sqlx-sqlite 0.8.6 `options/mod.rs`: `foreign_keys = ON`, journal mode left alone, busy timeout 5 s.
//! - sqlx runs every statement of a multi-statement query; rows_affected is the sum of `sqlite3_changes()`
//!   after each statement, last_insert_id the connection's last rowid at the end.
use rusqlite::types::{Null, ValueRef};
use rusqlite::{Batch, Connection, Statement};
use serde_json::{Map, Number, Value};
use std::collections::HashMap;
use std::path::Path;
use std::time::Duration;

/// Open connections by absolute file path. Lives on the core worker thread only.
#[derive(Default)]
pub struct Databases {
    open: HashMap<String, Connection>,
}

impl Databases {
    /// `load`: create the file if missing and keep one connection per path. Loading an open path again keeps
    /// the existing connection (the desktop replaces its pool; ours is a single connection, so replacing it
    /// would end an open transaction).
    pub fn load(&mut self, path: &str) -> Result<(), String> {
        if self.open.contains_key(path) {
            return Ok(());
        }
        if let Some(parent) = Path::new(path).parent() {
            std::fs::create_dir_all(parent).map_err(|e| format!("failed to create database directory: {e}"))?;
        }
        let conn = Connection::open(path).map_err(db_error)?;
        conn.busy_timeout(Duration::from_secs(5)).map_err(db_error)?;
        conn.pragma_update(None, "foreign_keys", "ON").map_err(db_error)?;
        self.open.insert(path.to_string(), conn);
        Ok(())
    }

    /// `close`: one path, or all when `path` is None. Unknown path = the plugin's DatabaseNotLoaded error.
    pub fn close(&mut self, path: Option<&str>) -> Result<bool, String> {
        match path {
            Some(p) => {
                self.open.remove(p).ok_or_else(|| format!("database {p} not loaded"))?;
            }
            None => self.open.clear(),
        }
        Ok(true)
    }

    fn get(&self, path: &str) -> Result<&Connection, String> {
        self.open.get(path).ok_or_else(|| format!("database {path} not loaded"))
    }

    /// `execute`: returns `[rowsAffected, lastInsertId]` as the JS side destructures it.
    pub fn execute(&self, path: &str, query: &str, values: &[Value]) -> Result<Value, String> {
        let conn = self.get(path)?;
        let mut changes: u64 = 0;
        run(conn, query, values, |stmt| {
            let mut rows = stmt.raw_query();
            while rows.next().map_err(db_error)?.is_some() {}
            changes += conn.changes();
            Ok(())
        })?;
        Ok(Value::Array(vec![Value::from(changes), Value::from(conn.last_insert_rowid())]))
    }

    /// `select`: rows of every statement, each an ordered object column name -> value.
    pub fn select(&self, path: &str, query: &str, values: &[Value]) -> Result<Value, String> {
        let conn = self.get(path)?;
        let mut out: Vec<Value> = Vec::new();
        run(conn, query, values, |stmt| {
            let names: Vec<String> = stmt.column_names().iter().map(|s| s.to_string()).collect();
            let mut rows = stmt.raw_query();
            while let Some(row) = rows.next().map_err(db_error)? {
                let mut obj = Map::new();
                for (i, name) in names.iter().enumerate() {
                    obj.insert(name.clone(), to_json(row.get_ref(i).map_err(db_error)?));
                }
                out.push(Value::Object(obj));
            }
            Ok(())
        })?;
        Ok(Value::Array(out))
    }
}

impl Databases {
    /// upstream src-tauri/src/record_transaction.rs `execute_record_transaction`: all statements in one
    /// transaction on note.db; values must be scalars (bool -> INTEGER 0/1, integral number -> INTEGER, other
    /// number -> REAL); `expectedRows` guards against a concurrent tag edit. Any error rolls everything back.
    pub fn record_transaction(&self, path: &str, statements: &[Value]) -> Result<Value, String> {
        let conn = self.get(path).map_err(|_| "Record database is not loaded".to_string())?;
        let tx = conn.unchecked_transaction().map_err(db_error)?;
        for s in statements {
            let sql = s.get("sql").and_then(Value::as_str).ok_or("record statement without sql")?;
            let empty = Vec::new();
            let values = s.get("values").and_then(Value::as_array).unwrap_or(&empty);
            if values.iter().any(|v| v.is_array() || v.is_object()) {
                return Err("Record SQL parameters must be scalar values".into());
            }
            let mut changes: u64 = 0;
            run_with(conn, sql, values, bind_record, |stmt| {
                let mut rows = stmt.raw_query();
                while rows.next().map_err(db_error)?.is_some() {}
                changes += conn.changes();
                Ok(())
            })?;
            if let Some(expected) = s.get("expectedRows").and_then(Value::as_u64) {
                if expected != changes {
                    return Err("Record tags changed. Reopen the tag editor and try again.".into());
                }
            }
        }
        tx.commit().map_err(db_error)?;
        Ok(Value::Null)
    }
}

type Binder = fn(&mut Statement<'_>, usize, &Value) -> Result<(), String>;

/// Prepare each statement of `query` in turn, bind like sqlx, then hand it to `each`.
fn run(
    conn: &Connection,
    query: &str,
    values: &[Value],
    each: impl FnMut(&mut Statement<'_>) -> Result<(), String>,
) -> Result<(), String> {
    run_with(conn, query, values, bind_one, each)
}

fn run_with(
    conn: &Connection,
    query: &str,
    values: &[Value],
    binder: Binder,
    mut each: impl FnMut(&mut Statement<'_>) -> Result<(), String>,
) -> Result<(), String> {
    let mut batch = Batch::new(conn, query);
    let mut used = 0usize;
    while let Some(mut stmt) = batch.next().map_err(db_error)? {
        used += bind(&mut stmt, values, used, binder)?;
        each(&mut stmt)?;
    }
    Ok(())
}

/// record_transaction.rs value binding (sqlx: bool encodes as INTEGER).
fn bind_record(stmt: &mut Statement<'_>, i: usize, v: &Value) -> Result<(), String> {
    let r = match v {
        Value::Null => stmt.raw_bind_parameter(i, Null),
        Value::String(s) => stmt.raw_bind_parameter(i, s.as_str()),
        Value::Bool(b) => stmt.raw_bind_parameter(i, *b as i32),
        Value::Number(n) => match n.as_i64() {
            Some(x) => stmt.raw_bind_parameter(i, x),
            None => stmt.raw_bind_parameter(i, n.as_f64().ok_or("Invalid numeric value")?),
        },
        _ => return Err("Record SQL parameters must be scalar values".into()),
    };
    r.map_err(db_error)
}

/// sqlx-sqlite 0.8.6 `SqliteArguments::bind`. Returns how many anonymous parameters this statement used.
fn bind(stmt: &mut Statement<'_>, values: &[Value], offset: usize, binder: Binder) -> Result<usize, String> {
    let mut arg_i = offset;
    for param_i in 1..=stmt.parameter_count() {
        let n = match stmt.parameter_name(param_i) {
            Some(name) => {
                let digits = name.strip_prefix('?').or_else(|| name.strip_prefix('$'));
                match digits {
                    Some(d) => leading_number(d).ok_or_else(|| {
                        format!("parameters with non-integer names are not currently supported: {}", &name[1..])
                    })?,
                    None => return Err(format!("unsupported SQL parameter format: {name}")),
                }
            }
            None => {
                arg_i += 1;
                arg_i
            }
        };
        if n == 0 {
            return Err("SQL parameter index 0 is invalid".into());
        }
        if n > values.len() {
            break; // unbound parameters stay NULL, as in sqlx
        }
        binder(stmt, param_i, &values[n - 1])?;
    }
    Ok(arg_i - offset)
}

/// `atoi` semantics: the leading decimal digits, None when there are none.
fn leading_number(s: &str) -> Option<usize> {
    let end = s.bytes().take_while(u8::is_ascii_digit).count();
    if end == 0 {
        return None;
    }
    s[..end].parse().ok()
}

/// tauri-plugin-sql 2.3.0 `wrapper.rs` value binding.
fn bind_one(stmt: &mut Statement<'_>, i: usize, v: &Value) -> Result<(), String> {
    let r = match v {
        Value::Null => stmt.raw_bind_parameter(i, Null),
        Value::String(s) => stmt.raw_bind_parameter(i, s.as_str()),
        Value::Number(n) => stmt.raw_bind_parameter(i, n.as_f64().unwrap_or_default()),
        other => stmt.raw_bind_parameter(i, other.to_string()),
    };
    r.map_err(db_error)
}

/// tauri-plugin-sql 2.3.0 `decode/sqlite.rs` by storage class.
fn to_json(v: ValueRef<'_>) -> Value {
    match v {
        ValueRef::Null => Value::Null,
        ValueRef::Integer(i) => Value::Number(i.into()),
        ValueRef::Real(f) => Number::from_f64(f).map(Value::Number).unwrap_or(Value::Null),
        ValueRef::Text(t) => std::str::from_utf8(t).map(|s| Value::String(s.to_string())).unwrap_or(Value::Null),
        ValueRef::Blob(b) => Value::Array(b.iter().map(|x| Value::from(*x)).collect()),
    }
}

/// sqlx's Display for a database error: "error returned from database: (code: N) message", with SQLite's
/// extended result code. Upstream matches on the message text (e.g. db/conversations.ts "duplicate column name").
fn db_error(e: rusqlite::Error) -> String {
    match &e {
        rusqlite::Error::SqliteFailure(f, msg) => format!(
            "error returned from database: (code: {}) {}",
            f.extended_code,
            msg.clone().unwrap_or_else(|| f.to_string())
        ),
        rusqlite::Error::SqlInputError { error, msg, .. } => {
            format!("error returned from database: (code: {}) {}", error.extended_code, msg)
        }
        _ => e.to_string(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;

    fn db() -> (Databases, String) {
        let dir = std::env::temp_dir().join(format!("ngcore-sql-{}-{:?}", std::process::id(), std::thread::current().id()));
        let _ = std::fs::remove_dir_all(&dir);
        let path = dir.join("sub").join("t.db").to_string_lossy().into_owned();
        let mut d = Databases::default();
        d.load(&path).unwrap();
        (d, path)
    }

    #[test]
    fn binds_like_the_desktop_plugin() {
        let (d, p) = db();
        d.execute(&p, "CREATE TABLE t(i INTEGER, r REAL, s TEXT, b, j TEXT)", &[]).unwrap();
        let r = d
            .execute(&p, "INSERT INTO t VALUES($1,$2,$3,$4,$5)", &[json!(3), json!(1.5), json!("中文 abc"), json!(true), json!({"a":[1,2]})])
            .unwrap();
        assert_eq!(r, json!([1, 1]));
        let rows = d.select(&p, "SELECT i, typeof(i) ti, r, s, b, typeof(b) tb, j FROM t", &[]).unwrap();
        // number -> f64; INTEGER affinity turns 3.0 into 3. bool -> JSON text "true". object -> JSON text.
        assert_eq!(rows, json!([{"i":3,"ti":"integer","r":1.5,"s":"中文 abc","b":"true","tb":"text","j":"{\"a\":[1,2]}"}]));
    }

    #[test]
    fn number_into_untyped_column_is_real() {
        let (d, p) = db();
        d.execute(&p, "CREATE TABLE t(x)", &[]).unwrap();
        d.execute(&p, "INSERT INTO t VALUES(?)", &[json!(7)]).unwrap();
        let rows = d.select(&p, "SELECT x, typeof(x) t FROM t", &[]).unwrap();
        assert_eq!(rows, json!([{"x":7.0,"t":"real"}]));
    }

    #[test]
    fn numbered_and_anonymous_parameters() {
        let (d, p) = db();
        // $2 before $1: the number decides, not the position.
        let rows = d.select(&p, "SELECT $2 AS a, $1 AS b", &[json!("one"), json!("two")]).unwrap();
        assert_eq!(rows, json!([{"a":"two","b":"one"}]));
        // ?3 style and a missing value -> NULL.
        let rows = d.select(&p, "SELECT ?1 AS a, ?3 AS c", &[json!("x")]).unwrap();
        assert_eq!(rows, json!([{"a":"x","c":null}]));
        // :name is refused like sqlx does.
        let e = d.select(&p, "SELECT :name", &[json!(1)]).unwrap_err();
        assert!(e.contains("unsupported SQL parameter format"), "{e}");
    }

    #[test]
    fn multi_statement_execute_sums_changes_and_runs_triggers() {
        let (d, p) = db();
        let ddl = "CREATE TABLE a(id INTEGER PRIMARY KEY, v TEXT);
                   CREATE TABLE log(n INTEGER);
                   CREATE TRIGGER a_ins AFTER INSERT ON a BEGIN INSERT INTO log VALUES(new.id); END;";
        d.execute(&p, ddl, &[]).unwrap();
        // anonymous ? continue across statements
        let r = d.execute(&p, "INSERT INTO a(v) VALUES(?); INSERT INTO a(v) VALUES(?);", &[json!("x"), json!("y")]).unwrap();
        assert_eq!(r, json!([2, 2]));
        let rows = d.select(&p, "SELECT v FROM a ORDER BY id; SELECT count(*) n FROM log", &[]).unwrap();
        assert_eq!(rows, json!([{"v":"x"},{"v":"y"},{"n":2}]));
    }

    #[test]
    fn execute_accepts_statements_that_return_rows() {
        let (d, p) = db();
        d.execute(&p, "PRAGMA auto_vacuum = INCREMENTAL", &[]).unwrap();
        d.execute(&p, "CREATE TABLE t(id INTEGER PRIMARY KEY, v)", &[]).unwrap();
        let r = d.execute(&p, "INSERT INTO t(v) VALUES('a') RETURNING id", &[]).unwrap();
        assert_eq!(r, json!([1, 1]));
        d.execute(&p, "PRAGMA incremental_vacuum", &[]).unwrap();
    }

    #[test]
    fn decode_blob_null_text_and_foreign_keys() {
        let (d, p) = db();
        let rows = d.select(&p, "SELECT x'00ff' b, zeroblob(0) e, NULL n, CAST(x'ff' AS TEXT) bad", &[]).unwrap();
        assert_eq!(rows, json!([{"b":[0,255],"e":[],"n":null,"bad":null}]));
        let fk = d.select(&p, "PRAGMA foreign_keys", &[]).unwrap();
        assert_eq!(fk, json!([{"foreign_keys":1}]));
    }

    #[test]
    fn error_text_matches_sqlx() {
        let (d, p) = db();
        d.execute(&p, "CREATE TABLE t(a)", &[]).unwrap();
        let e = d.execute(&p, "ALTER TABLE t ADD COLUMN a TEXT", &[]).unwrap_err();
        assert_eq!(e, "error returned from database: (code: 1) duplicate column name: a");
        let e = d.select(&p, "SELECT * FROM nope", &[]).unwrap_err();
        assert!(e.starts_with("error returned from database: (code: 1) no such table: nope"), "{e}");
        assert!(d.select("/no/such.db", "SELECT 1", &[]).unwrap_err().contains("not loaded"));
    }

    #[test]
    fn record_transaction_binds_scalars_and_rolls_back() {
        let (d, p) = db();
        d.execute(&p, "CREATE TABLE t(i, b, s)", &[]).unwrap();
        let ok = json!([
            {"sql": "INSERT INTO t VALUES(?, ?, ?)", "values": [5, true, "x"]},
            {"sql": "UPDATE t SET s = 'y' WHERE i = ?", "values": [5], "expectedRows": 1}
        ]);
        d.record_transaction(&p, ok.as_array().unwrap()).unwrap();
        let rows = d.select(&p, "SELECT i, typeof(i) ti, b, typeof(b) tb, s FROM t", &[]).unwrap();
        assert_eq!(rows, json!([{"i":5,"ti":"integer","b":1,"tb":"integer","s":"y"}]));
        let bad = json!([
            {"sql": "INSERT INTO t VALUES(6, 0, 'z')", "values": []},
            {"sql": "UPDATE t SET s = 'q' WHERE i = 99", "values": [], "expectedRows": 1}
        ]);
        let e = d.record_transaction(&p, bad.as_array().unwrap()).unwrap_err();
        assert!(e.starts_with("Record tags changed"), "{e}");
        assert_eq!(d.select(&p, "SELECT count(*) c FROM t", &[]).unwrap(), json!([{"c":1}]));
        let e = d.record_transaction(&p, json!([{"sql":"SELECT ?","values":[[1]]}]).as_array().unwrap()).unwrap_err();
        assert_eq!(e, "Record SQL parameters must be scalar values");
    }

    #[test]
    fn transaction_across_calls_on_one_connection() {
        let (d, p) = db();
        d.execute(&p, "CREATE TABLE t(v)", &[]).unwrap();
        d.execute(&p, "BEGIN", &[]).unwrap();
        d.execute(&p, "INSERT INTO t VALUES('x')", &[]).unwrap();
        d.execute(&p, "ROLLBACK", &[]).unwrap();
        assert_eq!(d.select(&p, "SELECT count(*) c FROM t", &[]).unwrap(), json!([{"c":0}]));
    }
}
