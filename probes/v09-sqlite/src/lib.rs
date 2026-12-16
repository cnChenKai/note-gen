//! V-09 S1: feature probes + upstream DDL replay on the bundled SQLite.
use rusqlite::Connection;
use serde_json::{json, Value};

/// One statement from docs/audit/schema.sql with its "-- file:line" origin.
pub struct Stmt {
    pub origin: String,
    pub sql: String,
}

/// Split schema.sql: each block starts with "-- <file>:<line>"; blocks marked [dynamic] are skipped.
pub fn parse_schema(text: &str) -> (Vec<Stmt>, usize) {
    let mut out = Vec::new();
    let mut skipped = 0;
    let mut origin: Option<String> = None;
    let mut buf = String::new();
    let flush = |origin: &mut Option<String>, buf: &mut String, out: &mut Vec<Stmt>, skipped: &mut usize| {
        if let Some(o) = origin.take() {
            let s = buf.trim().to_string();
            if o.contains("[dynamic]") || s.contains("${") {
                *skipped += 1;
            } else if !s.is_empty() {
                out.push(Stmt { origin: o, sql: s });
            }
        }
        buf.clear();
    };
    for line in text.lines() {
        if let Some(rest) = line.strip_prefix("-- ") {
            if rest.contains(".rs:") || rest.contains(".ts:") || rest.contains(".tsx:") {
                flush(&mut origin, &mut buf, &mut out, &mut skipped);
                origin = Some(rest.to_string());
                continue;
            }
        }
        if origin.is_some() {
            buf.push_str(line);
            buf.push('\n');
        }
    }
    flush(&mut origin, &mut buf, &mut out, &mut skipped);
    (out, skipped)
}

fn one(c: &Connection, sql: &str) -> Value {
    match c.query_row(sql, [], |r| r.get::<_, rusqlite::types::Value>(0)) {
        Ok(v) => json!({"ok": true, "value": format!("{v:?}")}),
        Err(e) => json!({"ok": false, "error": e.to_string()}),
    }
}

fn exec(c: &Connection, sql: &str) -> Value {
    match c.execute_batch(sql) {
        Ok(()) => json!({"ok": true}),
        Err(e) => json!({"ok": false, "error": e.to_string()}),
    }
}

/// Feature probes on a fresh in-memory DB (the list in VERIFICATION-PLAN V-09).
pub fn feature_probes(tmp_dir: &str) -> Value {
    let c = Connection::open_in_memory().unwrap();
    let opts: Vec<String> = c
        .prepare("pragma compile_options").unwrap()
        .query_map([], |r| r.get(0)).unwrap()
        .filter_map(Result::ok).collect();
    exec(&c, "create table t(id integer primary key, k text unique, j text); create table p(id integer primary key); create table ch(id integer primary key, pid integer references p(id) on delete cascade);");
    let vacuum_target = format!("{}/v09-vacuum-into.db", tmp_dir.replace('\\', "/"));
    let _ = std::fs::remove_file(&vacuum_target);
    json!({
        "sqlite_version": one(&c, "select sqlite_version()"),
        "compile_options": opts,
        "json_each": one(&c, "select count(*) from json_each('[1,2,3]')"),
        "json_extract": one(&c, "select json_extract('{\"a\":{\"b\":5}}','$.a.b')"),
        "json_set": one(&c, "select json_set('{\"a\":1}','$.b',2)"),
        "json_valid": one(&c, "select json_valid('{\"a\":1}')"),
        "jsonb": one(&c, "select json(jsonb('{\"a\":1}'))"),
        "upsert": exec(&c, "insert into t(k,j) values('x','1') on conflict(k) do update set j=excluded.j; insert into t(k,j) values('x','2') on conflict(k) do update set j=excluded.j;"),
        "upsert_result": one(&c, "select j from t where k='x'"),
        "returning": one(&c, "insert into t(k,j) values('y','3') returning id"),
        "window_fn": one(&c, "select max(rn) from (select row_number() over (order by id) rn from t)"),
        "without_rowid": exec(&c, "create table wr(a text primary key, b) without rowid; insert into wr values('k',1);"),
        "instead_of_trigger": exec(&c, "create view v as select id, k from t; create trigger v_ins instead of insert on v begin insert into t(k,j) values(new.k,'via-view'); end; insert into v(k) values('z');"),
        "instead_of_result": one(&c, "select j from t where k='z'"),
        "foreign_keys_cascade": exec(&c, "pragma foreign_keys=on; insert into p values(1); insert into ch values(1,1); delete from p where id=1;"),
        "foreign_keys_result": one(&c, "select count(*) from ch"),
        "lower_non_ascii": one(&c, "select lower('ÄÖÜ ÉCOLE Straße')"),
        "fts5": exec(&c, "create virtual table f using fts5(body); insert into f values('hello world');"),
        "rtree": exec(&c, "create virtual table r using rtree(id, x0, x1);"),
        "vacuum_into": exec(&c, &format!("vacuum into '{vacuum_target}'")),
        "wal_on_file": wal_on_file(tmp_dir),
    })
}

fn wal_on_file(tmp_dir: &str) -> Value {
    let p = format!("{}/v09-wal.db", tmp_dir.replace('\\', "/"));
    let _ = std::fs::remove_file(&p);
    let f = Connection::open(&p).unwrap();
    one(&f, "pragma journal_mode=wal")
}

/// Replays upstream DDL. Order in schema.sql is by source file, so re-run failed statements until
/// no more succeed (dependencies between files). Expected leftovers: ALTER TABLE ADD COLUMN on a
/// column that already exists (upstream wraps those in try/catch).
pub fn replay(c: &Connection, stmts: &[Stmt]) -> Value {
    let mut pending: Vec<&Stmt> = stmts.iter().collect();
    let mut ok = 0usize;
    loop {
        let mut next = Vec::new();
        for s in &pending {
            match c.execute_batch(&s.sql) {
                Ok(()) => ok += 1,
                Err(_) => next.push(*s),
            }
        }
        if next.len() == pending.len() || next.is_empty() {
            pending = next;
            break;
        }
        pending = next;
    }
    let failures: Vec<Value> = pending
        .iter()
        .map(|s| {
            let err = c.execute_batch(&s.sql).err().map(|e| e.to_string()).unwrap_or_default();
            json!({"origin": s.origin, "error": err, "head": s.sql.lines().next().unwrap_or("")})
        })
        .collect();
    json!({"executed_ok": ok, "failed": failures.len(), "failures": failures})
}

pub fn master_digest(c: &Connection) -> Value {
    let mut st = c.prepare("select type, name, sql from sqlite_master where name not like 'sqlite_%' order by type, name").unwrap();
    let rows: Vec<(String, String, Option<String>)> = st
        .query_map([], |r| Ok((r.get(0)?, r.get(1)?, r.get(2)?))).unwrap()
        .filter_map(Result::ok).collect();
    let mut by_type = serde_json::Map::new();
    for (t, _, _) in &rows {
        let e = by_type.entry(t.clone()).or_insert(json!(0));
        *e = json!(e.as_u64().unwrap() + 1);
    }
    json!({"counts": by_type, "names": rows.iter().map(|(t, n, _)| format!("{t}:{n}")).collect::<Vec<_>>()})
}

/// Everything that can run on the device without the desktop sample: feature probes in `dir`
/// (an app-sandbox path such as filesDir) + replay of the embedded upstream DDL on a fresh DB.
pub fn device_report(dir: &str) -> String {
    let (stmts, skipped) = parse_schema(include_str!("../../../docs/audit/schema.sql"));
    let fresh = Connection::open_in_memory().unwrap();
    let r = json!({
        "statements": stmts.len(),
        "skipped_dynamic": skipped,
        "features": feature_probes(dir),
        "fresh_replay": replay(&fresh, &stmts),
        "fresh_objects": master_digest(&fresh)["counts"],
    });
    r.to_string()
}

/// Desktop sample: integrity, then replay upstream 0.41 DDL on a COPY (old DB -> new init code).
pub fn desktop_sample(copy_path: &str, stmts: &[Stmt]) -> Value {
    let c = Connection::open(copy_path).unwrap();
    let before = master_digest(&c);
    let quick = one(&c, "pragma quick_check");
    let fk: Vec<String> = c
        .prepare("pragma foreign_key_check").unwrap()
        .query_map([], |r| Ok(format!("{:?}", r.get::<_, rusqlite::types::Value>(0)?))).unwrap()
        .filter_map(Result::ok).collect();
    let marks = one(&c, "select count(*) from marks");
    let replay1 = replay(&c, stmts);
    let after1 = master_digest(&c);
    let replay2 = replay(&c, stmts);
    let after2 = master_digest(&c);
    json!({
        "quick_check": quick,
        "foreign_key_check_rows": fk.len(),
        "marks_rows_before": marks,
        "marks_rows_after": one(&c, "select count(*) from marks"),
        "objects_before": before["counts"],
        "replay_1": replay1,
        "objects_after_1": after1["counts"],
        "replay_2_idempotent": replay2["failed"],
        "objects_after_2": after2["counts"],
        "new_objects": after1["names"].as_array().unwrap().iter()
            .filter(|n| !before["names"].as_array().unwrap().contains(n)).cloned().collect::<Vec<_>>(),
    })
}
