//! notegen-core: C ABI for the HarmonyOS host (harmony/entry/src/main/cpp/ng_core.h).
//!
//! One worker thread owns every database connection and does every file write, in the order the calls
//! arrive. That gives the ArkTS side a FIFO guarantee (a store save queued before a note save lands first)
//! and keeps SQLite and fsync off the ArkTS UI thread. Replies go back through a C callback that is called
//! on the worker thread; the C++ shell hops to the ArkTS thread with a napi_threadsafe_function.
//! No HarmonyOS API is used here.
use std::ffi::{c_char, c_void, CStr};
use std::panic::{catch_unwind, AssertUnwindSafe};
use std::path::Path;
use std::sync::mpsc::{channel, Sender};
use std::sync::OnceLock;

use serde_json::Value;

pub mod files;
pub mod sql;

/// Reply callback: `ok` 1 = `json` is the result as JSON text, 0 = `json` is the error message (plain UTF-8).
/// `json` points to `len` bytes, is not NUL-terminated, and is valid only during the call.
pub type NgReplyCb = extern "C" fn(ud: *mut c_void, ok: i32, json: *const c_char, len: usize);

struct Job {
    cmd: String,
    args: String,
    data: Vec<u8>,
    reply: Box<dyn FnOnce(Result<String, String>) + Send>,
}

#[derive(Default)]
struct State {
    dbs: sql::Databases,
}

fn worker() -> &'static Sender<Job> {
    static TX: OnceLock<Sender<Job>> = OnceLock::new();
    TX.get_or_init(|| {
        let (tx, rx) = channel::<Job>();
        std::thread::Builder::new()
            .name("ng-core".into())
            .spawn(move || {
                let mut st = State::default();
                for job in rx {
                    let r = catch_unwind(AssertUnwindSafe(|| dispatch(&mut st, &job.cmd, &job.args, &job.data)))
                        .unwrap_or_else(|p| Err(format!("core panic in {}: {}", job.cmd, panic_text(&p))));
                    (job.reply)(r.map(|v| v.to_string()));
                }
            })
            .expect("spawn ng-core worker");
        tx
    })
}

fn panic_text(p: &Box<dyn std::any::Any + Send>) -> String {
    p.downcast_ref::<&str>().map(|s| s.to_string()).or_else(|| p.downcast_ref::<String>().cloned()).unwrap_or_default()
}

/// Queue a call; `reply` runs on the worker thread.
pub fn invoke(cmd: String, args: String, data: Vec<u8>, reply: Box<dyn FnOnce(Result<String, String>) + Send>) {
    let job = Job { cmd, args, data, reply };
    if let Err(e) = worker().send(job) {
        (e.0.reply)(Err("core worker stopped".into()));
    }
}

/// Blocking form for tests and tools.
pub fn invoke_wait(cmd: &str, args: &str, data: &[u8]) -> Result<String, String> {
    let (tx, rx) = channel();
    invoke(cmd.into(), args.into(), data.to_vec(), Box::new(move |r| {
        let _ = tx.send(r);
    }));
    rx.recv().unwrap_or_else(|_| Err("core worker stopped".into()))
}

fn arg<'a>(a: &'a Value, k: &str) -> Result<&'a str, String> {
    a.get(k).and_then(Value::as_str).ok_or_else(|| format!("missing string argument '{k}'"))
}

fn flag(a: &Value, k: &str, d: bool) -> bool {
    a.get(k).and_then(Value::as_bool).unwrap_or(d)
}

fn dispatch(st: &mut State, cmd: &str, args: &str, data: &[u8]) -> Result<Value, String> {
    let a: Value = if args.is_empty() { Value::Null } else { serde_json::from_str(args).map_err(|e| format!("bad arguments for {cmd}: {e}"))? };
    let empty: Vec<Value> = Vec::new();
    let values = a.get("values").and_then(Value::as_array).unwrap_or(&empty);
    match cmd {
        "core.ping" => Ok(Value::from("pong")),
        "core.cleanup" => Ok(Value::from(files::cleanup(Path::new(arg(&a, "dir")?)))),
        "fs.write" => {
            let o = files::WriteOpts {
                append: flag(&a, "append", false),
                create: flag(&a, "create", true),
                create_new: flag(&a, "createNew", false),
            };
            files::write(Path::new(arg(&a, "path")?), data, o).map(|_| Value::Null)
        }
        "sql.load" => st.dbs.load(arg(&a, "path")?).map(|_| Value::Null),
        "sql.execute" => st.dbs.execute(arg(&a, "path")?, arg(&a, "query")?, values),
        "sql.select" => st.dbs.select(arg(&a, "path")?, arg(&a, "query")?, values),
        "sql.close" => st.dbs.close(a.get("path").and_then(Value::as_str)).map(Value::from),
        "sql.record_transaction" => {
            let stmts = a.get("statements").and_then(Value::as_array).cloned().unwrap_or_default();
            st.dbs.record_transaction(arg(&a, "path")?, &stmts)
        }
        "diag.pss" => Ok(proc_pss(arg(&a, "prefix")?)),
        _ => Err(format!("unknown core command: {cmd}")),
    }
}

/// Diagnostics build only: PSS (+SwapPss) in KB of every process whose name starts with `prefix` (the app and its
/// ArkWeb render process), read from /proc/<pid>/smaps_rollup like hidebug.getPss does for the own process.
/// Other processes may be unreadable (sandbox); that is reported per process instead of failing.
fn proc_pss(prefix: &str) -> Value {
    let mut out = Vec::new();
    let Ok(rd) = std::fs::read_dir("/proc") else { return Value::Array(out) };
    for e in rd.flatten() {
        let pid = e.file_name().to_string_lossy().into_owned();
        if !pid.bytes().all(|b| b.is_ascii_digit()) {
            continue;
        }
        let Ok(cmd) = std::fs::read(format!("/proc/{pid}/cmdline")) else { continue };
        let name = String::from_utf8_lossy(cmd.split(|b| *b == 0).next().unwrap_or_default()).into_owned();
        if !name.starts_with(prefix) {
            continue;
        }
        let mut row = serde_json::Map::new();
        row.insert("pid".into(), Value::from(pid.clone()));
        row.insert("name".into(), Value::from(name));
        match std::fs::read_to_string(format!("/proc/{pid}/smaps_rollup")) {
            Ok(t) => {
                let kb = |key: &str| -> u64 {
                    t.lines()
                        .find(|l| l.starts_with(key))
                        .and_then(|l| l.split_whitespace().nth(1))
                        .and_then(|n| n.parse().ok())
                        .unwrap_or(0)
                };
                row.insert("pssKB".into(), Value::from(kb("Pss:") + kb("SwapPss:")));
            }
            Err(e) => {
                row.insert("error".into(), Value::from(e.to_string()));
            }
        }
        out.push(Value::Object(row));
    }
    Value::Array(out)
}

/// Version string of this core build (static, do not free).
#[no_mangle]
pub extern "C" fn ng_core_version() -> *const c_char {
    concat!("notegen-core ", env!("CARGO_PKG_VERSION"), "\0").as_ptr() as *const c_char
}

struct SendPtr(*mut c_void);
unsafe impl Send for SendPtr {}

/// Queue `cmd` with JSON `args` and optional bytes. `cb(ud, ...)` is called exactly once, on the worker thread.
///
/// # Safety
/// `cmd` and `args` are NUL-terminated UTF-8; `data` points to `len` readable bytes (or is null with len 0).
/// All three are copied before this returns.
#[no_mangle]
pub unsafe extern "C" fn ng_invoke(cmd: *const c_char, args: *const c_char, data: *const u8, len: usize, cb: NgReplyCb, ud: *mut c_void) {
    let text = |p: *const c_char| if p.is_null() { String::new() } else { CStr::from_ptr(p).to_string_lossy().into_owned() };
    let cmd = text(cmd);
    let args = text(args);
    let bytes = if data.is_null() || len == 0 { Vec::new() } else { std::slice::from_raw_parts(data, len).to_vec() };
    let ud = SendPtr(ud);
    invoke(cmd, args, bytes, Box::new(move |r| {
        let ud = ud;
        let (ok, body) = match r {
            Ok(s) => (1, s),
            Err(e) => (0, e),
        };
        // Bytes plus length: an interior NUL (possible in an error text) is passed through, not truncated.
        cb(ud.0, ok, body.as_ptr() as *const c_char, body.len());
    }));
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn worker_round_trip_and_errors() {
        assert_eq!(invoke_wait("core.ping", "", &[]).unwrap(), "\"pong\"");
        assert!(invoke_wait("nope", "{}", &[]).unwrap_err().contains("unknown core command"));
        let d = std::env::temp_dir().join(format!("ngcore-lib-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&d);
        std::fs::create_dir_all(&d).unwrap();
        let p = d.join("store.json");
        let a = serde_json::json!({ "path": p.to_string_lossy() }).to_string();
        invoke_wait("fs.write", &a, br#"{"k":1}"#).unwrap();
        assert_eq!(std::fs::read(&p).unwrap(), br#"{"k":1}"#);
        let db = serde_json::json!({ "path": d.join("note.db").to_string_lossy(), "query": "SELECT 1 AS one" }).to_string();
        invoke_wait("sql.load", &db, &[]).unwrap();
        assert_eq!(invoke_wait("sql.select", &db, &[]).unwrap(), r#"[{"one":1}]"#);
    }
}
