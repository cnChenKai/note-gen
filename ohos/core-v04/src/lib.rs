//! V-04 core seed.
//!
//! `self_hosted_crypto` is the upstream file compiled VERBATIM (no copy): `#[tauri::command]`
//! resolves to the no-op shim in `tauri-shim/`. Upstream changes flow in with zero patching.
#[path = "../../upstream/src-tauri/src/self_hosted_crypto.rs"]
pub mod self_hosted_crypto;

pub mod portable_path;
pub mod vector_codec;
pub mod backup_read;
