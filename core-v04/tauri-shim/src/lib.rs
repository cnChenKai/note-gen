//! `#[tauri::command]` as a no-op, so upstream command functions become plain Rust functions.
use proc_macro::TokenStream;

#[proc_macro_attribute]
pub fn command(_attr: TokenStream, item: TokenStream) -> TokenStream {
    item
}
