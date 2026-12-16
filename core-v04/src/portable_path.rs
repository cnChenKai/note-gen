//! Pure path/identity functions from upstream `src-tauri/src/self_hosted_files.rs`.
//! That file also needs tauri `AppHandle`, sqlx and `crate::backup`, so it cannot be compiled
//! verbatim yet. The function BODIES below are copied unchanged; `tests/v04.rs::upstream_text_unchanged`
//! fails if upstream edits any of them, so drift is caught instead of silently diverging.
//! shortcut: copy + drift test; upgrade by splitting self_hosted_files.rs upstream or via a sync script.
use serde::Serialize;
use std::path::{Component, Path};
use unicode_normalization::UnicodeNormalization;
use uuid::Uuid;

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
pub struct PortablePath {
    pub normalized: String,
    pub case_folded: String,
}

// ---- BEGIN COPY self_hosted_files.rs (bodies must match upstream text) ----
pub fn self_hosted_portable_path(relative_path: String) -> Result<PortablePath, String> {
    let normalized = validate_relative_path(&relative_path)?;
    Ok(PortablePath {
        case_folded: normalized.to_lowercase(),
        normalized,
    })
}

pub fn self_hosted_import_object_id(
    workspace_id: String,
    relative_path: String,
) -> Result<String, String> {
    let namespace = Uuid::parse_str(&workspace_id).map_err(|_| "Workspace ID is invalid".to_string())?;
    let normalized = validate_relative_path(&relative_path)?;
    Ok(Uuid::new_v5(&namespace, normalized.as_bytes()).to_string())
}

pub fn self_hosted_structured_object_id(
    workspace_id: String,
    domain: String,
    local_key: String,
) -> Result<String, String> {
    let namespace = Uuid::parse_str(&workspace_id).map_err(|_| "Workspace ID is invalid".to_string())?;
    if !matches!(domain.as_str(), "tag" | "mark" | "conversation" | "message" | "memory" | "canvas" | "setting")
        || local_key.is_empty()
    {
        return Err("Structured object identity is invalid".to_string());
    }
    let identity = format!("{domain}/{local_key}").nfc().collect::<String>();
    // Preserve UUIDs produced by the original importer for portable keys.
    // Logical keys such as quick-record:<uuid> never become filesystem paths.
    let normalized = validate_relative_path(&identity).unwrap_or(identity);
    Ok(Uuid::new_v5(&namespace, normalized.as_bytes()).to_string())
}

fn validate_relative_path(value: &str) -> Result<String, String> {
    normalize_relative_path(value, true)
}

fn normalize_relative_path(value: &str, require_portable: bool) -> Result<String, String> {
    let nfc = value.nfc().collect::<String>().replace('\\', "/");
    let path = Path::new(&nfc);
    if nfc.is_empty() || path.is_absolute() {
        return Err("Workspace path must be relative".to_string());
    }
    let mut normalized = Vec::new();
    for component in path.components() {
        let Component::Normal(name) = component else {
            return Err("Workspace path contains an unsafe component".to_string());
        };
        let name = name.to_str().ok_or_else(|| "Workspace path is not valid UTF-8".to_string())?;
        if require_portable {
            validate_portable_name(name)?;
        }
        normalized.push(name);
    }
    Ok(normalized.join("/"))
}

fn validate_portable_name(name: &str) -> Result<(), String> {
    let upper = name
        .trim_end_matches(|character| character == '.' || character == ' ')
        .to_ascii_uppercase();
    let stem = upper.split('.').next().unwrap_or(&upper);
    let reserved = matches!(stem, "CON" | "PRN" | "AUX" | "NUL")
        || (stem.len() == 4
            && (stem.starts_with("COM") || stem.starts_with("LPT"))
            && stem.as_bytes()[3].is_ascii_digit()
            && stem.as_bytes()[3] != b'0');
    if name.is_empty()
        || name.ends_with('.')
        || name.ends_with(' ')
        || name.chars().any(|value| value < ' ' || "<>:\"/\\|?*".contains(value))
        || reserved
    {
        return Err(format!("File name is not portable across platforms: {name}"));
    }
    Ok(())
}
// ---- END COPY ----
