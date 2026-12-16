"""V-11: summarize a desktop .ngbackup WITHOUT printing secrets.

Prints: manifest, note.db (sqlite version, tables/indexes/triggers/views, row counts,
comparison with docs/audit/schema.sql), store.json key NAMES and value sizes only,
workspace files with sha256 and Unicode normalization form of each name.

Usage: python tools/v11-inspect.py <extracted-backup-dir>
"""
import hashlib
import json
import os
import re
import sqlite3
import sys
import unicodedata

root = sys.argv[1]
repo = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
out = {}

with open(os.path.join(root, "manifest.json"), encoding="utf-8") as f:
    out["manifest"] = json.load(f)

db = os.path.join(root, "app-data", "note.db")
con = sqlite3.connect(f"file:{db}?mode=ro", uri=True)
cur = con.cursor()
rows = cur.execute("select type, name, tbl_name, sql from sqlite_master order by type, name").fetchall()
objs = {}
for t, name, tbl, sql in rows:
    objs.setdefault(t, []).append(name)
tables = [n for n in objs.get("table", []) if not n.startswith("sqlite_")]
counts = {}
for t in tables:
    try:
        counts[t] = cur.execute(f'select count(*) from "{t}"').fetchone()[0]
    except sqlite3.Error as e:  # virtual tables etc.
        counts[t] = f"error: {e}"
out["note_db"] = {
    "host_python_sqlite_version": sqlite3.sqlite_version,
    "journal_mode": cur.execute("pragma journal_mode").fetchone()[0],
    "user_version": cur.execute("pragma user_version").fetchone()[0],
    "counts_by_type": {k: len(v) for k, v in objs.items()},
    "row_counts_nonzero": {k: v for k, v in counts.items() if v not in (0,)},
    "ddl_sha256": hashlib.sha256("\n".join((s or "") for _, _, _, s in rows).encode()).hexdigest(),
}
schema_sql = os.path.join(repo, "docs", "audit", "schema.sql")
if os.path.exists(schema_sql):
    text = open(schema_sql, encoding="utf-8").read()
    up = set(re.findall(r'CREATE\s+(?:VIRTUAL\s+)?TABLE\s+(?:IF\s+NOT\s+EXISTS\s+)?["`]?(\w+)', text, re.I))
    got = set(tables)
    out["note_db"]["vs_upstream_0.41_schema_sql"] = {
        "only_in_desktop_db": sorted(got - up),
        "only_in_upstream_source": sorted(up - got),
        "common": len(got & up),
    }
con.close()

store = os.path.join(root, "app-data", "store.json")
with open(store, encoding="utf-8") as f:
    s = json.load(f)
out["store_json"] = {
    "key_count": len(s),
    "keys_and_value_bytes": {k: len(json.dumps(v, ensure_ascii=False)) for k, v in sorted(s.items())},
}

files = []
ws = os.path.join(root, "workspace")
for dp, dn, fn in os.walk(ws):
    for n in fn:
        p = os.path.join(dp, n)
        rel = os.path.relpath(p, ws).replace(os.sep, "/")
        b = open(p, "rb").read()
        form = "NFC" if unicodedata.is_normalized("NFC", rel) else ("NFD" if unicodedata.is_normalized("NFD", rel) else "mixed")
        files.append({"path": rel, "bytes": len(b), "sha256": hashlib.sha256(b).hexdigest()[:16],
                      "name_form": form, "bom": b.startswith(b"\xef\xbb\xbf"), "crlf": b"\r\n" in b})
out["workspace_files"] = sorted(files, key=lambda x: x["path"])
print(json.dumps(out, ensure_ascii=False, indent=1))
