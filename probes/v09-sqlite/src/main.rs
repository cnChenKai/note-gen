//! Host runner: cargo run -- <schema.sql> <tmp_dir> [<desktop note.db>]
use v09_sqlite::*;

fn main() {
    let a: Vec<String> = std::env::args().collect();
    let schema = std::fs::read_to_string(&a[1]).expect("schema.sql");
    let tmp = &a[2];
    let (stmts, skipped) = parse_schema(&schema);
    let fresh = rusqlite::Connection::open_in_memory().unwrap();
    let mut out = serde_json::json!({
        "statements": stmts.len(),
        "skipped_dynamic": skipped,
        "features": feature_probes(tmp),
        "fresh_replay": replay(&fresh, &stmts),
        "fresh_objects": master_digest(&fresh)["counts"],
    });
    if let Some(db) = a.get(3) {
        let copy = format!("{tmp}/v09-desktop-copy.db");
        std::fs::copy(db, &copy).expect("copy note.db");
        // bm25.db has its own file (src/lib/bm25-disk.ts, bm25_index.rs); keep note.db statements only.
        let note_stmts: Vec<Stmt> = stmts
            .iter()
            .filter(|s| !s.origin.contains("bm25-disk") && !s.origin.contains("bm25_index"))
            .map(|s| Stmt { origin: s.origin.clone(), sql: s.sql.clone() })
            .collect();
        out["desktop_sample"] = desktop_sample(&copy, &note_stmts);
    }
    println!("{}", serde_json::to_string_pretty(&out).unwrap());
}
