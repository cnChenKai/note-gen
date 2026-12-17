//! Backup reading/extraction from upstream `src-tauri/src/backup_manager.rs` and `backup.rs`.
//! Those files also need `AppHandle`, tauri-plugin-store and sqlx, so they cannot be compiled
//! verbatim yet. The bodies below are copied unchanged; `tests/v04.rs::upstream_text_unchanged`
//! fails if upstream edits any of them.
//! shortcut: copy + drift test; upgrade together with portable_path.rs.
#![allow(dead_code)]
use serde::{Deserialize, Serialize};
use std::fs;
use std::io::Read;
use std::path::Path;
use zip::ZipArchive;

// ---- BEGIN COPY backup.rs ----
pub(crate) const PRIVATE_SYNC_CREDENTIALS_DIRECTORY: &str = ".notegen-sync-credentials";

pub(crate) fn is_bm25_cache_file(path: &Path) -> bool {
    path.file_name().and_then(|name| name.to_str()).is_some_and(|name| {
        ["bm25.db", "bm25.db-wal", "bm25.db-shm", "bm25.db-journal"]
            .iter()
            .any(|cache_name| name.eq_ignore_ascii_case(cache_name))
    })
}

pub(crate) fn is_sync_credential_path(path: &Path) -> bool {
    path.iter().filter_map(|component| component.to_str()).any(|name| {
        name.eq_ignore_ascii_case(PRIVATE_SYNC_CREDENTIALS_DIRECTORY)
            || name.eq_ignore_ascii_case("self-hosted-secrets.json")
            || name.eq_ignore_ascii_case(".self-hosted-secrets.json.tmp")
    })
}
// ---- END COPY ----

// ---- BEGIN COPY backup_manager.rs ----
const BACKUP_FORMAT: &str = "notegen-backup";
const BACKUP_VERSION: u32 = 1;
const BACKUP_EXTENSION: &str = "ngbackup";
const MANIFEST_FILE: &str = "manifest.json";

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ManagedBackupManifest {
    format: String,
    version: u32,
    created_at: u64,
    app_version: String,
    reason: String,
    workspace_included: bool,
    workspace_was_custom: bool,
}

fn read_manifest(path: &Path) -> Result<ManagedBackupManifest, String> {
    let file = fs::File::open(path).map_err(|error| format!("Failed to open backup: {error}"))?;
    let mut archive =
        ZipArchive::new(file).map_err(|error| format!("Invalid backup archive: {error}"))?;
    let mut manifest_file = archive
        .by_name(MANIFEST_FILE)
        .map_err(|_| "Backup manifest is missing".to_string())?;
    let mut content = String::new();
    manifest_file
        .read_to_string(&mut content)
        .map_err(|error| format!("Failed to read backup manifest: {error}"))?;
    let manifest: ManagedBackupManifest = serde_json::from_str(&content)
        .map_err(|error| format!("Invalid backup manifest: {error}"))?;
    if manifest.format != BACKUP_FORMAT || manifest.version != BACKUP_VERSION {
        return Err("Unsupported NoteGen backup format".to_string());
    }
    Ok(manifest)
}

fn extract_archive(path: &Path, destination: &Path) -> Result<(), String> {
    let file =
        fs::File::open(path).map_err(|error| format!("Failed to open backup archive: {error}"))?;
    let mut archive =
        ZipArchive::new(file).map_err(|error| format!("Invalid backup archive: {error}"))?;
    for index in 0..archive.len() {
        let mut entry = archive
            .by_index(index)
            .map_err(|error| format!("Failed to read backup entry: {error}"))?;
        let relative = entry
            .enclosed_name()
            .ok_or_else(|| "Backup contains an unsafe path".to_string())?;
        if is_sync_credential_path(&relative) || (!entry.is_dir() && is_bm25_cache_file(&relative)) {
            continue;
        }
        let output = destination.join(relative);
        if entry.is_dir() {
            fs::create_dir_all(&output)
                .map_err(|error| format!("Failed to create restore directory: {error}"))?;
        } else {
            if let Some(parent) = output.parent() {
                fs::create_dir_all(parent)
                    .map_err(|error| format!("Failed to prepare restore directory: {error}"))?;
            }
            let mut file = fs::File::create(&output)
                .map_err(|error| format!("Failed to create restored file: {error}"))?;
            std::io::copy(&mut entry, &mut file)
                .map_err(|error| format!("Failed to restore backup entry: {error}"))?;
        }
    }
    Ok(())
}
// ---- END COPY ----

/// Test entry points (outside the copied blocks).
pub fn manifest_json(path: &Path) -> Result<serde_json::Value, String> {
    read_manifest(path).map(|m| serde_json::to_value(m).unwrap())
}
pub fn extract(path: &Path, destination: &Path) -> Result<(), String> {
    extract_archive(path, destination)
}
