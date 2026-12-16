//! V-04: upstream core logic vs golden vectors from independent implementations.
use core_v04::portable_path as pp;
use core_v04::self_hosted_crypto as c;
use serde_json::Value;

fn vectors() -> Value {
    serde_json::from_str(include_str!("vectors.json")).unwrap()
}
fn s(v: &Value) -> String {
    v.as_str().unwrap().to_string()
}

#[test]
fn sha256_matches_hashlib() {
    for v in vectors()["sha256"].as_array().unwrap() {
        assert_eq!(c::self_hosted_sha256(s(&v["input"])), s(&v["b64u"]));
    }
}

#[test]
fn decrypt_libsodium_vectors() {
    for v in vectors()["aead"].as_array().unwrap() {
        let pt = c::self_hosted_decrypt(s(&v["key"]), s(&v["nonce"]), s(&v["ciphertext"]), s(&v["aad"])).unwrap();
        assert_eq!(pt, s(&v["plaintext"]));
        let pt2 = c::self_hosted_decrypt_packed(s(&v["key"]), s(&v["packed"]), s(&v["aad"])).unwrap();
        assert_eq!(pt2, s(&v["plaintext"]));
        // AAD changed by one byte must fail.
        let bad = format!("{}x", s(&v["aad"]));
        assert!(c::self_hosted_decrypt_packed(s(&v["key"]), s(&v["packed"]), bad).is_err());
    }
}

#[test]
fn encrypt_roundtrip_and_hash_fields() {
    let v = &vectors()["aead"][1];
    let out = serde_json::to_value(c::self_hosted_encrypt(s(&v["key"]), s(&v["plaintext"]), s(&v["aad"])).unwrap()).unwrap();
    let packed = s(&out["packedCiphertext"]);
    assert_eq!(c::self_hosted_decrypt_packed(s(&v["key"]), packed.clone(), s(&v["aad"])).unwrap(), s(&v["plaintext"]));
    // Field contract: hashes are SHA-256 (Base64URL) of the exact ciphertext / packed bytes.
    assert_eq!(s(&out["packedCiphertextHash"]).len(), 43);
    assert_ne!(s(&out["nonce"]), s(&v["nonce"]), "nonce must be random, not fixed");
}

#[test]
fn argon2id_matches_reference() {
    for v in vectors()["argon2id"].as_array().unwrap() {
        let params: c::Argon2idParameters = serde_json::from_value(serde_json::json!({
            "memoryKib": v["memory_kib"], "iterations": v["iterations"], "parallelism": v["parallelism"]
        })).unwrap();
        assert_eq!(c::self_hosted_derive_argon2id_key(s(&v["passphrase"]), s(&v["salt"]), params).unwrap(), s(&v["key"]));
    }
}

#[test]
fn unwrap_workspace_key_from_reference_wrap() {
    let w = &vectors()["wrap"];
    let k = c::self_hosted_unwrap_workspace_key(
        s(&w["recipient_private"]), s(&w["ephemeral_public"]), s(&w["nonce"]), s(&w["ciphertext"]), s(&w["aad"]),
    ).unwrap();
    assert_eq!(k, s(&w["workspace_key"]));
    // And our own wrap can be unwrapped by the same code.
    let ours = serde_json::to_value(c::self_hosted_wrap_workspace_key(s(&w["workspace_key"]), s(&w["recipient_public"]), s(&w["aad"])).unwrap()).unwrap();
    let k2 = c::self_hosted_unwrap_workspace_key(
        s(&w["recipient_private"]), s(&ours["ephemeralPublicKey"]), s(&ours["nonce"]), s(&ours["ciphertext"]), s(&w["aad"]),
    ).unwrap();
    assert_eq!(k2, s(&w["workspace_key"]));
}

#[test]
fn object_ids_match_python_uuid5() {
    let v = vectors();
    let ws = s(&v["workspace_id"]);
    for p in v["paths"].as_array().unwrap() {
        assert_eq!(pp::self_hosted_import_object_id(ws.clone(), s(&p["input"])).unwrap(), s(&p["import_object_id"]), "{}", p["input"]);
    }
    for t in v["structured"].as_array().unwrap() {
        assert_eq!(pp::self_hosted_structured_object_id(ws.clone(), s(&t["domain"]), s(&t["local_key"])).unwrap(), s(&t["id"]));
    }
}

/// Rust `to_lowercase` vs Python `str.lower` (both full Unicode). Differences are printed, not hidden.
#[test]
fn portable_path_normalization() {
    let mut diffs = Vec::new();
    for p in vectors()["paths"].as_array().unwrap() {
        let r = pp::self_hosted_portable_path(s(&p["input"])).unwrap();
        assert_eq!(r.normalized, s(&p["normalized"]), "{}", p["input"]);
        if r.case_folded != s(&p["case_folded_python_lower"]) {
            diffs.push(format!("{} rust={} python={}", p["input"], r.case_folded, p["case_folded_python_lower"]));
        }
    }
    println!("case-fold differences rust vs python: {diffs:?}");
}

#[test]
fn rejected_paths() {
    for p in vectors()["rejected_paths"].as_array().unwrap() {
        assert!(pp::self_hosted_portable_path(s(p)).is_err(), "should reject {p}");
    }
}

// ---------------------------------------------------------------- JS parity (tests/gen_js.mjs)
fn js() -> Value {
    serde_json::from_str(include_str!("js_vectors.json")).unwrap()
}
fn hex(bytes: &[u8]) -> String {
    bytes.iter().map(|b| format!("{b:02x}")).collect()
}
fn unhex(text: &str) -> Vec<u8> {
    (0..text.len()).step_by(2).map(|i| u8::from_str_radix(&text[i..i + 2], 16).unwrap()).collect()
}

/// Every Unicode scalar value: Rust `to_lowercase` (used for `caseFolded`) vs JS `toLowerCase`
/// (used in outbox.ts:716). Any difference would let a blocked path slip through the JS check.
#[test]
fn lowercase_every_scalar_matches_js() {
    let j = js();
    let mut table = std::collections::HashMap::new();
    for e in j["lower"].as_array().unwrap() {
        table.insert(e[0].as_u64().unwrap() as u32, s(&e[1]));
    }
    // `gaps`: JS leaves the char unchanged because its engine ships an older Unicode table
    // (case pairs added in a later Unicode version). `diffs`: both map it, but differently.
    let mut diffs = Vec::new();
    let mut gaps = Vec::new();
    let mut changed = 0;
    for cp in 0..=0x10ffffu32 {
        let Some(ch) = char::from_u32(cp) else { continue };
        let one = ch.to_string();
        let rust = one.to_lowercase();
        let js = table.get(&cp).cloned().unwrap_or(one.clone());
        if rust != one {
            changed += 1;
        }
        if rust != js && js == one {
            gaps.push(format!("U+{cp:04X}"));
        } else if rust != js {
            diffs.push(format!("U+{cp:04X} rust={rust:?} js={js:?}"));
        }
    }
    println!("rust unicode {:?}; {}; rust-changed={changed} js-changed={}", char::UNICODE_VERSION, s(&j["generator"]), table.len());
    println!("unicode-version gaps (rust lowercases, js keeps): {} {:?}", gaps.len(), gaps);
    for e in j["contextual"].as_array().unwrap() {
        if s(&e[0]).to_lowercase() != s(&e[1]) {
            diffs.push(format!("{} rust={:?} js={:?}", e[0], s(&e[0]).to_lowercase(), e[1]));
        }
    }
    assert!(diffs.is_empty(), "{} differences: {:?}", diffs.len(), &diffs[..diffs.len().min(40)]);
}

/// The JS outbox casefold expression and the Rust `self_hosted_portable_path().caseFolded` agree.
#[test]
fn outbox_casefold_matches_rust_portable_path() {
    for e in js()["paths"].as_array().unwrap() {
        let r = pp::self_hosted_portable_path(s(&e[0])).unwrap();
        assert_eq!(r.case_folded, s(&e[1]), "{}", e[0]);
    }
}

/// JSON produced by JS `JSON.stringify` → serde_json (float_roundtrip, as upstream) → f64 LE BLOB.
#[test]
fn embedding_blob_bytes_match_js_float64array() {
    for e in js()["embeddings"].as_array().unwrap() {
        let values: Vec<f64> = serde_json::from_str(&s(&e["json"])).unwrap();
        let blob = core_v04::vector_codec::encode(&values);
        assert_eq!(hex(&blob), s(&e["le_hex"]), "{} values", values.len());
        assert_eq!(core_v04::vector_codec::decode(&blob), values);
    }
}

#[test]
fn cosine_matches_js_bit_for_bit() {
    let c = &js()["cosine"];
    let q: Vec<f64> = serde_json::from_str(&s(&c["query_json"])).unwrap();
    let got = core_v04::vector_codec::cosine_of(&q, &unhex(&s(&c["stored_le_hex"]))).unwrap();
    assert_eq!(got.to_bits(), c["value"].as_f64().unwrap().to_bits(), "rust={got} js={}", c["value"]);
    assert!(core_v04::vector_codec::cosine_of(&q[..3], &unhex(&s(&c["stored_le_hex"]))).is_err());
}

// ---------------------------------------------------------------- backup (V-11 sample)
fn temp_dir(tag: &str) -> std::path::PathBuf {
    let d = std::env::temp_dir().join(format!("core-v04-{tag}-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&d);
    std::fs::create_dir_all(&d).unwrap();
    d
}
fn files_under(root: &std::path::Path) -> Vec<String> {
    let mut out = Vec::new();
    let mut stack = vec![root.to_path_buf()];
    while let Some(d) = stack.pop() {
        for e in std::fs::read_dir(&d).unwrap() {
            let p = e.unwrap().path();
            if p.is_dir() { stack.push(p) } else { out.push(p.strip_prefix(root).unwrap().to_string_lossy().replace('\\', "/")) }
        }
    }
    out.sort();
    out
}

/// Desktop NoteGen v0.40.1 backup (V-11) read by the upstream code; compared with Python's extraction
/// in .toolchain/v11-extract. Skipped (with a message) when the gitignored sample is absent.
#[test]
fn desktop_backup_sample_reads_and_extracts() {
    let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("..");
    let sample = root.join("samples/desktop/NoteGen备份/NoteGen-backup-1797399942482.ngbackup");
    let reference = root.join(".toolchain/v11-extract");
    if !sample.exists() || !reference.exists() {
        println!("SKIP: V-11 sample not present");
        return;
    }
    let m = core_v04::backup_read::manifest_json(&sample).unwrap();
    let py: Value = serde_json::from_str(&std::fs::read_to_string(reference.join("manifest.json")).unwrap()).unwrap();
    assert_eq!(m, py);
    let out = temp_dir("v11");
    core_v04::backup_read::extract(&sample, &out).unwrap();
    assert_eq!(files_under(&out), files_under(&reference));
    for f in files_under(&reference) {
        assert_eq!(std::fs::read(out.join(&f)).unwrap(), std::fs::read(reference.join(&f)).unwrap(), "{f}");
    }
    println!("v11 sample: {} files byte-identical to python extraction", files_under(&out).len());
    std::fs::remove_dir_all(&out).unwrap();
}

/// Zip-slip entries are refused; credential and BM25 cache entries are skipped.
#[test]
fn hostile_backup_entries() {
    use std::io::Write;
    let dir = temp_dir("hostile");
    let build = |name: &str, entries: &[&str]| {
        let path = dir.join(name);
        let mut z = zip::ZipWriter::new(std::fs::File::create(&path).unwrap());
        for e in entries {
            z.start_file(*e, zip::write::SimpleFileOptions::default()).unwrap();
            z.write_all(b"x").unwrap();
        }
        z.finish().unwrap();
        path
    };
    for (i, evil) in ["../evil.txt", "workspace/../../evil.txt", "/abs/evil.txt", "C:/evil.txt"].iter().enumerate() {
        let a = build(&format!("evil{i}.zip"), &["manifest.json", evil]);
        let out = dir.join(format!("out{i}"));
        assert!(core_v04::backup_read::extract(&a, &out).is_err(), "should refuse {evil}");
        assert!(!dir.join("evil.txt").exists());
    }
    let a = build("skip.zip", &["workspace/a.md", "app-data/.notegen-sync-credentials/k", "app-data/SELF-HOSTED-SECRETS.json", "workspace/BM25.db-wal"]);
    let out = dir.join("skip");
    core_v04::backup_read::extract(&a, &out).unwrap();
    assert_eq!(files_under(&out), vec!["workspace/a.md".to_string()]);
    let bad = build("nomanifest.zip", &["workspace/a.md"]);
    assert_eq!(core_v04::backup_read::manifest_json(&bad).unwrap_err(), "Backup manifest is missing");
    std::fs::remove_dir_all(&dir).unwrap();
}

// ---------------------------------------------------------------- drift guard
/// Copied blocks in src/*.rs must still appear verbatim in upstream; each `\n\n`-separated chunk is
/// one function/struct/const group. `#[tauri::command]` lines above upstream fns are outside the chunk.
#[test]
fn upstream_text_unchanged() {
    let root = concat!(env!("CARGO_MANIFEST_DIR"), "/..");
    let read = |p: &str| std::fs::read_to_string(format!("{root}/{p}")).unwrap().replace("\r\n", "\n");
    let cases = [
        ("core-v04/src/portable_path.rs", "self_hosted_files.rs", 6),
        ("core-v04/src/vector_codec.rs", "vector_search.rs", 3),
        ("core-v04/src/backup_read.rs", "backup.rs", 3),
        ("core-v04/src/backup_read.rs", "backup_manager.rs", 4),
    ];
    for (ours, upstream_file, expected) in cases {
        let ours_text = read(ours);
        let upstream = read(&format!("upstream/src-tauri/src/{upstream_file}"));
        let marker = format!("// ---- BEGIN COPY {upstream_file}");
        let start = ours_text.find(&marker).unwrap_or_else(|| panic!("{ours}: no marker {marker}"));
        let from = start + ours_text[start..].find('\n').unwrap() + 1;
        let end = from + ours_text[from..].find("// ---- END COPY").unwrap();
        let mut checked = 0;
        for chunk in ours_text[from..end].split("\n\n").map(str::trim).filter(|c| !c.is_empty()) {
            assert!(upstream.contains(chunk), "{upstream_file} changed or {ours} drifted:\n{chunk}");
            checked += 1;
        }
        assert_eq!(checked, expected, "{ours} vs {upstream_file}");
    }
}
