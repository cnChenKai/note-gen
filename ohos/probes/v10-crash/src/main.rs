//! V-10 crash-safety harness (host). A child process loops "save store.json + save a note + one SQLite
//! transaction"; the parent kills it after a random delay, then checks the files the way a restarted app
//! would. Process kill only: it says nothing about power loss (that needs a real device, see V-10 plan).
//!
//!   v10-crash run <dir> <plain|atomic> <iterations> <store_bytes>
//!   v10-crash child <dir> <plain|atomic> <store_bytes>        (internal)
use rusqlite::Connection;
use std::fs::{self, File};
use std::io::{self, Write};
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

const NOTE_BYTES: usize = 64 * 1024;

/// Desktop behaviour today: tauri-plugin-store `save` = `fs::write`; tauri-plugin-fs `writeTextFile` =
/// `File::create` (truncate) + write. Neither syncs nor renames.
fn plain_write(path: &Path, data: &[u8]) -> io::Result<()> {
    fs::write(path, data)
}

/// tmp in the same directory -> write -> fsync -> rename over the target -> fsync the directory (unix).
/// Same pattern upstream already uses in cloud_folder_sync.rs / plugins.rs / apple_sync_credentials.rs.
fn atomic_write(path: &Path, data: &[u8]) -> io::Result<()> {
    let tmp = path.with_file_name(format!(".{}.tmp-{}", path.file_name().unwrap().to_string_lossy(), std::process::id()));
    {
        let mut f = File::create(&tmp)?;
        f.write_all(data)?;
        f.sync_all()?;
    }
    fs::rename(&tmp, path)?;
    #[cfg(unix)]
    File::open(path.parent().unwrap())?.sync_all()?;
    Ok(())
}

fn store_bytes(n: u64, size: usize) -> Vec<u8> {
    let pad = "x".repeat(size);
    serde_json::to_vec(&serde_json::json!({ "n": n, "pad": pad })).unwrap()
}

fn note_bytes(n: u64) -> Vec<u8> {
    let mut s = format!("n={n}\n");
    s.push_str(&"y".repeat(NOTE_BYTES - s.len()));
    s.into_bytes()
}

fn open_db(dir: &Path) -> rusqlite::Result<Connection> {
    let c = Connection::open(dir.join("note.db"))?;
    c.pragma_update(None, "journal_mode", "WAL")?;
    c.execute_batch(
        "CREATE TABLE IF NOT EXISTS marks(id INTEGER PRIMARY KEY, n INTEGER NOT NULL, payload BLOB NOT NULL);
         CREATE TABLE IF NOT EXISTS meta(k TEXT PRIMARY KEY, v INTEGER NOT NULL);
         INSERT OR IGNORE INTO meta VALUES('n', 0);",
    )?;
    Ok(c)
}

fn child(dir: &Path, mode: &str, size: usize) -> ! {
    let write: fn(&Path, &[u8]) -> io::Result<()> = if mode == "atomic" { atomic_write } else { plain_write };
    let mut db = open_db(dir).expect("db");
    let mut n: u64 = db.query_row("SELECT v FROM meta WHERE k='n'", [], |r| r.get::<_, i64>(0)).unwrap() as u64;
    loop {
        n += 1;
        write(&dir.join("store.json"), &store_bytes(n, size)).expect("store");
        write(&dir.join("note.md"), &note_bytes(n)).expect("note");
        let tx = db.transaction().unwrap();
        tx.execute("INSERT INTO marks(n, payload) VALUES(?1, zeroblob(4096))", [n as i64]).unwrap();
        tx.execute("UPDATE meta SET v=?1 WHERE k='n'", [n as i64]).unwrap();
        tx.commit().unwrap();
    }
}

#[derive(Default, Debug)]
struct Tally {
    store_bad: u32,
    store_missing: u32,
    note_bad: u32,
    db_bad: u32,
    db_mismatch: u32,
    leftover_tmp: u32,
    max_n: u64,
}

fn check(dir: &Path, size: usize, t: &mut Tally) {
    match fs::read(dir.join("store.json")) {
        Err(_) => t.store_missing += 1,
        Ok(b) => match serde_json::from_slice::<serde_json::Value>(&b) {
            Ok(v) if v["pad"].as_str().map(str::len) == Some(size) => t.max_n = t.max_n.max(v["n"].as_u64().unwrap_or(0)),
            _ => t.store_bad += 1,
        },
    }
    if let Ok(b) = fs::read(dir.join("note.md")) {
        let ok = b.len() == NOTE_BYTES && b.starts_with(b"n=");
        if !ok {
            t.note_bad += 1;
        }
    }
    match open_db(dir) {
        Err(_) => t.db_bad += 1,
        Ok(c) => {
            let qc: String = c.query_row("PRAGMA quick_check", [], |r| r.get(0)).unwrap_or_default();
            if qc != "ok" {
                t.db_bad += 1;
            }
            let meta: i64 = c.query_row("SELECT v FROM meta WHERE k='n'", [], |r| r.get(0)).unwrap_or(-1);
            let max: i64 = c.query_row("SELECT coalesce(max(n),0) FROM marks", [], |r| r.get(0)).unwrap_or(-2);
            if meta != max {
                t.db_mismatch += 1;
            }
        }
    }
    // A restarted app ignores and deletes stray temp files; count them.
    for e in fs::read_dir(dir).unwrap().flatten() {
        let name = e.file_name().to_string_lossy().to_string();
        if name.contains(".tmp-") {
            t.leftover_tmp += 1;
            let _ = fs::remove_file(e.path());
        }
    }
}

fn run(dir: &Path, mode: &str, iterations: u32, size: usize) {
    let _ = fs::remove_dir_all(dir);
    fs::create_dir_all(dir).unwrap();
    // A first good save exists before any crash, as on a real install; "missing" then means data loss.
    atomic_write(&dir.join("store.json"), &store_bytes(0, size)).unwrap();
    atomic_write(&dir.join("note.md"), &note_bytes(0)).unwrap();
    let exe: PathBuf = std::env::current_exe().unwrap();
    let mut seed = SystemTime::now().duration_since(UNIX_EPOCH).unwrap().as_nanos() as u64 | 1;
    let mut next = || {
        seed ^= seed << 13;
        seed ^= seed >> 7;
        seed ^= seed << 17;
        seed
    };
    let mut t = Tally::default();
    let started = Instant::now();
    for _ in 0..iterations {
        let mut c = Command::new(&exe)
            .args(["child", dir.to_str().unwrap(), mode, &size.to_string()])
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .spawn()
            .unwrap();
        std::thread::sleep(Duration::from_millis(20 + next() % 180));
        let _ = c.kill(); // TerminateProcess on Windows, SIGKILL on unix
        let _ = c.wait();
        check(dir, size, &mut t);
    }
    println!(
        "{{\"mode\":\"{mode}\",\"iterations\":{iterations},\"store_bytes\":{size},\"seconds\":{:.1},\"store_bad\":{},\"store_missing\":{},\"note_bad\":{},\"db_bad\":{},\"db_mismatch\":{},\"leftover_tmp\":{},\"max_n\":{}}}",
        started.elapsed().as_secs_f64(), t.store_bad, t.store_missing, t.note_bad, t.db_bad, t.db_mismatch, t.leftover_tmp, t.max_n
    );
}

fn main() {
    let a: Vec<String> = std::env::args().collect();
    match a.get(1).map(String::as_str) {
        Some("child") => child(Path::new(&a[2]), &a[3], a[4].parse().unwrap()),
        Some("run") => run(Path::new(&a[2]), &a[3], a[4].parse().unwrap(), a[5].parse().unwrap()),
        _ => eprintln!("usage: v10-crash run <dir> <plain|atomic> <iterations> <store_bytes>"),
    }
}
