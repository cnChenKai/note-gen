//! V-02 probe. Each function touches one crate so its code (incl. C parts) is linked.
use std::ffi::c_char;

#[no_mangle]
pub extern "C" fn v02_ring_sha256_first_byte() -> u8 {
    ring::digest::digest(&ring::digest::SHA256, b"abc").as_ref()[0]
}

#[no_mangle]
pub extern "C" fn v02_sha2_first_byte() -> u8 {
    use sha2::Digest;
    sha2::Sha256::digest(b"abc")[0]
}

#[no_mangle]
pub extern "C" fn v02_aead_roundtrip() -> i32 {
    use chacha20poly1305::{aead::{Aead, KeyInit}, ChaCha20Poly1305, Nonce};
    let c = ChaCha20Poly1305::new(&[7u8; 32].into());
    let n = Nonce::from_slice(&[1u8; 12]);
    let ct = c.encrypt(n, b"hi".as_ref()).unwrap();
    (c.decrypt(n, ct.as_ref()).unwrap() == b"hi") as i32
}

#[no_mangle]
pub extern "C" fn v02_argon2_ok() -> i32 {
    let mut out = [0u8; 32];
    argon2::Argon2::default().hash_password_into(b"pw", b"saltsalt", &mut out).is_ok() as i32
}

#[no_mangle]
pub extern "C" fn v02_x25519_hkdf() -> u8 {
    let s = x25519_dalek::StaticSecret::random_from_rng(rand_core::OsRng);
    let p = x25519_dalek::PublicKey::from(&s);
    let h = hkdf::Hkdf::<sha2::Sha256>::new(None, s.diffie_hellman(&p).as_bytes());
    let mut okm = [0u8; 4];
    h.expand(b"info", &mut okm).unwrap();
    okm[0]
}

#[no_mangle]
pub extern "C" fn v02_uuid_v5_first_byte() -> u8 {
    uuid::Uuid::new_v5(&uuid::Uuid::NAMESPACE_URL, b"x").as_bytes()[0] ^ uuid::Uuid::new_v4().as_bytes()[0] & 0
}

/// sqlite (bundled C) via sqlx, in-memory: returns sqlite_version() length.
#[no_mangle]
pub extern "C" fn v02_sqlite_version_len() -> i32 {
    let rt = tokio::runtime::Builder::new_current_thread().enable_all().build().unwrap();
    rt.block_on(async {
        use sqlx::Connection;
        let mut c = sqlx::SqliteConnection::connect("sqlite::memory:").await.unwrap();
        let v: (String,) = sqlx::query_as("select sqlite_version()").fetch_one(&mut c).await.unwrap();
        v.0.len() as i32
    })
}

/// reqwest + rustls(ring) + webpki roots: build a client only (no network).
#[no_mangle]
pub extern "C" fn v02_reqwest_client_ok() -> i32 {
    let ok = reqwest::Client::builder().use_rustls_tls().build().is_ok();
    let _ = reqwest_dav::ClientBuilder::new().set_host("https://example.invalid/".into()).build();
    let _ = std::any::type_name::<reqwest_websocket::WebSocket>();
    ok as i32
}

#[no_mangle]
pub extern "C" fn v02_zip_ok() -> i32 {
    use std::io::Write;
    let mut buf = std::io::Cursor::new(Vec::new());
    let mut w = zip::ZipWriter::new(&mut buf);
    w.start_file::<_, ()>("a.txt", zip::write::FileOptions::default()).unwrap();
    w.write_all(b"hello").unwrap();
    w.finish().is_ok() as i32
}

#[no_mangle]
pub extern "C" fn v02_misc(p: *const c_char) -> i32 {
    let s = if p.is_null() { "a/B" } else { unsafe { std::ffi::CStr::from_ptr(p) }.to_str().unwrap_or("") };
    use fuzzy_matcher::FuzzyMatcher;
    use rayon::prelude::*;
    use unicode_normalization::UnicodeNormalization;
    let m = fuzzy_matcher::skim::SkimMatcherV2::default().fuzzy_match("abc", "ac").unwrap_or(0) as i32;
    let r: i32 = (0..4).into_par_iter().sum();
    let re = regex::Regex::new("[a-z]").unwrap().is_match(s) as i32;
    let n = s.nfc().count() as i32;
    let y: serde_yaml::Value = serde_yaml::from_str("a: 1").unwrap();
    let j = serde_json_canonicalizer::to_string(&serde_json::json!({"b":1,"a":2})).unwrap().len() as i32;
    let sv = semver::Version::parse("1.2.3").is_ok() as i32;
    let b = base64::Engine::encode(&base64::engine::general_purpose::STANDARD, b"x").len() as i32;
    let u = url::Url::parse("https://a.b/c").is_ok() as i32 + urlencoding::encode(s).len() as i32
        + percent_encoding::utf8_percent_encode(s, percent_encoding::NON_ALPHANUMERIC).count() as i32;
    let _ = tokio_util::sync::CancellationToken::new();
    let _ = futures_util::future::ready(1);
    let st = rustix::fs::statat(rustix::fs::CWD, ".", rustix::fs::AtFlags::empty()).is_ok() as i32;
    m + r + re + n + y.is_mapping() as i32 + j + sv + b + u + st
}

/// anydoc: parse a tiny CSV from bytes-on-disk path; returns text length or -1.
#[no_mangle]
pub extern "C" fn v02_anydoc_type_present() -> i32 {
    std::mem::size_of::<fn(&str)>() as i32 + anydoc_probe()
}

fn anydoc_probe() -> i32 {
    // shortcut: only link the crate; real parse is a V-04 host test.
    // same call as upstream document_parser.rs L123
    match anydoc::to_markdown_bytes(b"a,b\n1,2\n", anydoc::Format::Csv) { Ok(m) => m.len() as i32, Err(_) => -1 }
}
