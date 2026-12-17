//! Pure embedding codec from upstream `src-tauri/src/vector_search.rs`.
//! That file also needs sqlx pools, `tauri::State` and tauri-plugin-sql, so it cannot be compiled
//! verbatim yet. The bodies below are copied unchanged; `tests/v04.rs::upstream_text_unchanged`
//! fails if upstream edits any of them.
//! shortcut: copy + drift test; upgrade together with portable_path.rs.

// ---- BEGIN COPY vector_search.rs (bodies must match upstream text) ----
fn encode_embedding(values: &[f64]) -> Vec<u8> {
    values.iter().flat_map(|v| v.to_le_bytes()).collect()
}

fn binary_values(bytes: &[u8]) -> impl ExactSizeIterator<Item = f64> + '_ {
    bytes
        .chunks_exact(8)
        .map(|b| f64::from_le_bytes(b.try_into().unwrap()))
}

fn cosine(
    query: &[f64],
    query_norm: f64,
    values: impl ExactSizeIterator<Item = f64>,
) -> Result<f64, String> {
    if values.len() != query.len() {
        return Err("向量维度不匹配".into());
    }
    let mut dot = 0.0;
    let mut norm = 0.0;
    for (value, q) in values.zip(query) {
        dot += value * q;
        norm += value * value;
    }
    Ok(if query_norm == 0.0 || norm == 0.0 {
        0.0
    } else {
        dot / (query_norm * norm.sqrt())
    })
}
// ---- END COPY ----

/// Test entry points (outside the copied block).
pub fn encode(values: &[f64]) -> Vec<u8> {
    encode_embedding(values)
}
pub fn decode(bytes: &[u8]) -> Vec<f64> {
    binary_values(bytes).collect()
}
/// Same query-norm expression as upstream `search_vector_documents`.
pub fn cosine_of(query: &[f64], stored: &[u8]) -> Result<f64, String> {
    let query_norm = query.iter().map(|n| n * n).sum::<f64>().sqrt();
    cosine(query, query_norm, binary_values(stored))
}
