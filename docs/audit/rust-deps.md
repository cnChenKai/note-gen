# Rust 依赖静态审计（脚本生成，勿手改）

由 `node tools/audit/audit-rust.mjs` 生成。目标 cfg：`{"target_os":"linux","target_env":"ohos","target_family":"unix","target_vendor":"unknown","target_arch":"aarch64","target_pointer_width":"64","target_endian":"little"}` + `unix`。

- 包：note-gen，rust-version 1.88；Cargo.lock 共 921 个包（773 个不同名）。
- [patch]：tauri-plugin-clipboard → vendor/tauri-plugin-clipboard；vendor 目录：tauri-plugin-clipboard

## 1. Cargo.toml 分段在 ohos 上是否为真

| 分段 | kind | ohos | android | ios | linux-gnu | windows | macos | 依赖数 |
|---|---|---|---|---|---|---|---|---|
| (无条件) | dependencies | **是** | 是 | 是 | 是 | 是 | 是 | 42 |
| (无条件) | build-dependencies | **是** | 是 | 是 | 是 | 是 | 是 | 2 |
| `cfg(any(target_os = "macos", target_os = "ios", target_os = "linux", target_os = "android"))` | dependencies | **是** | 是 | 是 | 是 | 否 | 是 | 1 |
| `cfg(not(any(target_os = "android", target_os = "ios")))` | dependencies | **是** | 否 | 否 | 是 | 是 | 是 | 15 |
| `cfg(target_os = "windows")` | dependencies | **否** | 否 | 否 | 否 | 是 | 否 | 5 |
| `cfg(target_os = "android")` | dependencies | **否** | 是 | 否 | 否 | 否 | 否 | 1 |
| `cfg(target_os = "macos")` | dependencies | **否** | 否 | 否 | 否 | 否 | 是 | 4 |
| `cfg(any(target_os = "macos", target_os = "ios"))` | dependencies | **否** | 否 | 是 | 否 | 否 | 是 | 3 |
| `cfg(target_os = "linux")` | dependencies | **是** | 否 | 否 | 是 | 否 | 否 | 1 |

## 2. 在 ohos 上被"误开"的桌面分段依赖

条件段在 ohos 为真，且在 android/ios 为假、linux-gnu 为真（即靠"排除移动端"或"含 linux"打开）：

| crate | 锁定版本 | 分段 |
|---|---|---|
| portable-pty | 0.9.0 | `cfg(not(any(target_os = "android", target_os = "ios")))` |
| axum | 0.8.9 | `cfg(not(any(target_os = "android", target_os = "ios")))` |
| tauri-plugin-deep-link | 2.4.1 | `cfg(not(any(target_os = "android", target_os = "ios")))` |
| tauri-plugin-global-shortcut | 2.3.0 | `cfg(not(any(target_os = "android", target_os = "ios")))` |
| tauri-plugin-updater | 2.9.0 | `cfg(not(any(target_os = "android", target_os = "ios")))` |
| tauri-plugin-window-state | 2.3.0 | `cfg(not(any(target_os = "android", target_os = "ios")))` |
| tauri-plugin-clipboard | 2.1.11 | `cfg(not(any(target_os = "android", target_os = "ios")))` |
| xcap | 0.6.0 | `cfg(not(any(target_os = "android", target_os = "ios")))` |
| reqwest_dav | 0.2.1 | `cfg(not(any(target_os = "android", target_os = "ios")))` |
| tauri-plugin-process | 2.2.2 | `cfg(not(any(target_os = "android", target_os = "ios")))` |
| machine-uid | 0.5.3 | `cfg(not(any(target_os = "android", target_os = "ios")))` |
| font-kit | 0.14.3 | `cfg(not(any(target_os = "android", target_os = "ios")))` |
| tauri-plugin-autostart | 2.4.0 | `cfg(not(any(target_os = "android", target_os = "ios")))` |
| trash | 5.2.6 | `cfg(not(any(target_os = "android", target_os = "ios")))` |
| tauri | 2.11.6 | `cfg(not(any(target_os = "android", target_os = "ios")))` |
| keyring | 3.6.3 | `cfg(target_os = "linux")` |

## 3. 直接依赖（含使用位置）

| crate | 锁定 | 分段(kind) | ohos | features | 使用于 src |
|---|---|---|---|---|---|
| tauri | 2.11.6 | dependencies | 是 | macos-private-api,protocol-asset,image-png,devtools,tray-icon,unstable | src/ai.rs, src/analytics.rs, src/android_cloud_folder.rs, src/android_ocr.rs, src/apple_sync_credentials.rs, src/app_setup.rs, src/article_search.rs, src/backup.rs, src/backup_manager.rs, src/bm25_index.rs, src/browser.rs, src/cloud_folder_sync.rs, src/database_recovery.rs, src/deep_link.rs, src/device.rs, src/document_parser.rs, src/file_open.rs, src/fonts.rs, src/fuzzy_search.rs, src/initial_setup.rs, src/ios_ocr.rs, src/lib.rs, src/local_mcp.rs, src/main.rs, src/mcp.rs, src/mcp_runtime.rs, src/microsoft_oauth.rs, src/mobile_system_bars.rs, src/notion_import.rs, src/ocr_packages.rs, src/plugins.rs, src/plugin_terminal.rs, src/printing.rs, src/quick_record.rs, src/record_file.rs, src/record_transaction.rs, src/remote_skills.rs, src/screenshot.rs, src/screenshot_cleanup.rs, src/self_hosted_crypto.rs, src/self_hosted_files.rs, src/self_hosted_security.rs, src/skills.rs, src/skill_runtime.rs, src/statusbar.rs, src/storefront.rs, src/system_permissions.rs, src/system_trash.rs, src/tray.rs, src/vector_search.rs, src/web_clipper.rs, src/window.rs |
| tauri-plugin-shell | 2.3.0 | dependencies | 是 |  | src/lib.rs, src/main.rs |
| serde | 1.0.229 | dependencies | 是 | derive | src/ai.rs, src/analytics.rs, src/android_cloud_folder.rs, src/android_ocr.rs, src/article_search.rs, src/backup_manager.rs, src/bm25_index.rs, src/browser.rs, src/cloud_folder_sync.rs, src/deep_link.rs, src/document_parser.rs, src/fonts.rs, src/fuzzy_search.rs, src/ios_ocr.rs, src/local_mcp.rs, src/mcp_runtime.rs, src/microsoft_oauth.rs, src/mobile_system_bars.rs, src/ocr_packages.rs, src/plugins.rs, src/plugin_terminal.rs, src/record_file.rs, src/record_transaction.rs, src/remote_skills.rs, src/screenshot.rs, src/self_hosted_crypto.rs, src/self_hosted_files.rs, src/skills.rs, src/skill_runtime.rs, src/system_permissions.rs, src/tray.rs, src/vector_search.rs, src/web_clipper.rs |
| serde_json | 1.0.140 | dependencies | 是 | float_roundtrip | src/ai.rs, src/analytics.rs, src/android_cloud_folder.rs, src/apple_sync_credentials.rs, src/backup_manager.rs, src/browser.rs, src/initial_setup.rs, src/ios_ocr.rs, src/local_mcp.rs, src/mcp.rs, src/mobile_system_bars.rs, src/ocr_packages.rs, src/plugins.rs, src/plugin_terminal.rs, src/printing.rs, src/record_file.rs, src/record_transaction.rs, src/remote_skills.rs, src/self_hosted_security.rs, src/vector_search.rs, src/web_clipper.rs |
| serde_json_canonicalizer | 0.3.2 | dependencies | 是 |  | src/plugins.rs |
| serde_yaml | 0.9.34+deprecated | dependencies | 是 |  | src/skills.rs |
| tauri-plugin-store | 2.3.0 | dependencies | 是 |  | src/backup_manager.rs, src/initial_setup.rs, src/lib.rs, src/local_mcp.rs, src/main.rs, src/plugins.rs, src/plugin_terminal.rs, src/tray.rs, src/web_clipper.rs, src/window.rs |
| tauri-plugin-fs | 2.4.0 | dependencies | 是 | watch | src/article_search.rs, src/document_parser.rs, src/lib.rs, src/main.rs |
| tauri-plugin-dialog | 2.3.0 | dependencies | 是 |  | src/lib.rs, src/main.rs |
| tauri-plugin-http | 2.3.0 | dependencies | 是 | unsafe-headers | src/lib.rs, src/main.rs |
| tauri-plugin-os | 2.3.2 | dependencies | 是 |  | src/lib.rs, src/main.rs |
| tauri-plugin-single-instance | 2.3.2 | dependencies | 是 | deep-link | src/main.rs |
| urlencoding | 2.1.3 | dependencies | 是 |  | src/remote_skills.rs |
| percent-encoding | 2.3.1 | dependencies | 是 |  | src/notion_import.rs, src/remote_skills.rs |
| fuzzy-matcher | 0.3.7 | dependencies | 是 |  | src/article_search/sparse_skim.rs, src/article_search.rs, src/fuzzy_search.rs |
| rayon | 1.10.0 | dependencies | 是 |  | src/fuzzy_search.rs |
| tokio | 1.46.1 | dependencies | 是 | full | src/ai.rs, src/app_setup.rs, src/backup_manager.rs, src/browser.rs, src/initial_setup.rs, src/local_mcp.rs, src/mcp.rs, src/mcp_runtime.rs, src/plugins.rs, src/remote_skills.rs, src/screenshot.rs, src/screenshot_cleanup.rs, src/self_hosted_security.rs, src/skill_runtime.rs, src/tray.rs, src/vector_search.rs, src/web_clipper.rs |
| tokio-util | 0.7.15 | dependencies | 是 |  | src/ai.rs, src/remote_skills.rs |
| reqwest | 0.12.22,0.13.5 | dependencies | 是 | json,multipart,stream,rustls-tls,socks | src/ai.rs, src/analytics.rs, src/microsoft_oauth.rs, src/plugins.rs, src/remote_skills.rs |
| reqwest-websocket | 0.4.4 | dependencies | 是 |  | src/ai.rs |
| futures-util | 0.3.31 | dependencies | 是 |  | src/ai.rs, src/plugins.rs, src/remote_skills.rs, src/vector_search.rs |
| url | 2.5.4 | dependencies | 是 |  | src/ai.rs, src/browser.rs, src/deep_link.rs, src/file_open.rs, src/plugins.rs, src/remote_skills.rs, src/screenshot.rs |
| reqwest_dav | 0.2.1 | dependencies | 是 |  | 无直接引用 |
| tauri-plugin-opener | 2.4.0 | dependencies | 是 |  | src/lib.rs, src/main.rs |
| tauri-plugin-clipboard-manager | 2.3.0 | dependencies | 是 |  | src/lib.rs, src/main.rs |
| uuid | 1.17.0 | dependencies | 是 | v4,v5 | src/apple_sync_credentials.rs, src/backup_manager.rs, src/cloud_folder_sync.rs, src/device.rs, src/local_mcp.rs, src/plugins.rs, src/plugin_terminal.rs, src/printing.rs, src/remote_skills.rs, src/screenshot.rs, src/screenshot_cleanup.rs, src/self_hosted_files.rs, src/skills.rs, src/skill_runtime.rs, src/web_clipper.rs, src/windows_installer.rs |
| zip | 4.6.1,8.6.0 | dependencies | 是 | deflate (no-default) | src/backup.rs, src/backup_manager.rs, src/notion_import.rs, src/plugins.rs, src/remote_skills.rs, src/skills.rs |
| sha2 | 0.10.9 | dependencies | 是 |  | src/cloud_folder_sync.rs, src/local_mcp.rs, src/plugins.rs, src/remote_skills.rs, src/self_hosted_crypto.rs, src/self_hosted_files.rs, src/self_hosted_security.rs, src/skills.rs, src/skill_runtime.rs, src/web_clipper.rs |
| chacha20poly1305 | 0.10.1 | dependencies | 是 |  | src/self_hosted_crypto.rs |
| x25519-dalek | 2.0.1 | dependencies | 是 | static_secrets | src/self_hosted_crypto.rs |
| argon2 | 0.5.3 | dependencies | 是 |  | src/self_hosted_crypto.rs |
| hkdf | 0.12.4 | dependencies | 是 |  | src/self_hosted_crypto.rs |
| rand_core | 0.5.1,0.6.4,0.9.3,0.10.1 | dependencies | 是 | getrandom | src/self_hosted_crypto.rs |
| sqlx | 0.8.6 | dependencies | 是 | runtime-tokio,sqlite (no-default) | src/backup_manager.rs, src/bm25_index.rs, src/initial_setup.rs, src/record_transaction.rs, src/self_hosted_files.rs, src/vector_search.rs |
| base64 | 0.21.7,0.22.1,0.23.1 | dependencies | 是 |  | src/ai.rs, src/browser.rs, src/cloud_folder_sync.rs, src/local_mcp.rs, src/plugins.rs, src/plugin_terminal.rs, src/screenshot.rs, src/self_hosted_crypto.rs, src/self_hosted_files.rs, src/self_hosted_security.rs, src/web_clipper.rs |
| anydoc | 0.1.8 | dependencies | 是 |  | src/document_parser.rs |
| unicode-normalization | 0.1.24 | dependencies | 是 |  | src/plugins.rs, src/plugin_terminal.rs, src/self_hosted_files.rs |
| ring | 0.17.14 | dependencies | 是 |  | src/plugins.rs |
| semver | 1.0.26 | dependencies | 是 |  | src/plugins.rs |
| regex | 1.13.1 | dependencies | 是 |  | src/plugins.rs, src/skill_runtime.rs |
| tauri-plugin-notification | 2.4.0 | dependencies | 是 |  | src/lib.rs, src/main.rs |
| tauri-plugin-sql | 2.3.0 | dependencies | 是 | sqlite | src/bm25_index.rs, src/lib.rs, src/main.rs, src/record_transaction.rs, src/vector_search.rs |
| tauri-build | 2.6.3 | build-dependencies | 是 |  | — |
| tauri-utils | 2.9.3 | build-dependencies | 是 |  | — |
| rustix | 0.38.44,1.0.8 | `cfg(any(target_os = "macos", target_os = "ios", target_os = "linux", t` | 是 | fs | src/self_hosted_files.rs |
| portable-pty | 0.9.0 | `cfg(not(any(target_os = "android", target_os = "ios")))` | 是 |  | src/plugin_terminal.rs |
| axum | 0.8.9 | `cfg(not(any(target_os = "android", target_os = "ios")))` | 是 |  | src/local_mcp.rs, src/web_clipper.rs |
| tauri-plugin-deep-link | 2.4.1 | `cfg(not(any(target_os = "android", target_os = "ios")))` | 是 |  | src/deep_link.rs, src/main.rs |
| tauri-plugin-global-shortcut | 2.3.0 | `cfg(not(any(target_os = "android", target_os = "ios")))` | 是 |  | src/main.rs |
| tauri-plugin-updater | 2.9.0 | `cfg(not(any(target_os = "android", target_os = "ios")))` | 是 |  | src/main.rs |
| tauri-plugin-window-state | 2.3.0 | `cfg(not(any(target_os = "android", target_os = "ios")))` | 是 |  | src/main.rs |
| tauri-plugin-clipboard | 2.1.11 | `cfg(not(any(target_os = "android", target_os = "ios")))` | 是 |  | src/main.rs |
| xcap | 0.6.0 | `cfg(not(any(target_os = "android", target_os = "ios")))` | 是 |  | src/screenshot.rs |
| reqwest_dav | 0.2.1 | `cfg(not(any(target_os = "android", target_os = "ios")))` | 是 |  | 无直接引用 |
| tauri-plugin-process | 2.2.2 | `cfg(not(any(target_os = "android", target_os = "ios")))` | 是 |  | src/main.rs |
| machine-uid | 0.5.3 | `cfg(not(any(target_os = "android", target_os = "ios")))` | 是 |  | src/device.rs |
| font-kit | 0.14.3 | `cfg(not(any(target_os = "android", target_os = "ios")))` | 是 |  | src/fonts.rs |
| tauri-plugin-autostart | 2.4.0 | `cfg(not(any(target_os = "android", target_os = "ios")))` | 是 |  | src/main.rs |
| trash | 5.2.6 | `cfg(not(any(target_os = "android", target_os = "ios")))` | 是 |  | src/plugins.rs, src/self_hosted_files.rs, src/system_trash.rs |
| tauri | 2.11.6 | `cfg(not(any(target_os = "android", target_os = "ios")))` | 是 |  | src/ai.rs, src/analytics.rs, src/android_cloud_folder.rs, src/android_ocr.rs, src/apple_sync_credentials.rs, src/app_setup.rs, src/article_search.rs, src/backup.rs, src/backup_manager.rs, src/bm25_index.rs, src/browser.rs, src/cloud_folder_sync.rs, src/database_recovery.rs, src/deep_link.rs, src/device.rs, src/document_parser.rs, src/file_open.rs, src/fonts.rs, src/fuzzy_search.rs, src/initial_setup.rs, src/ios_ocr.rs, src/lib.rs, src/local_mcp.rs, src/main.rs, src/mcp.rs, src/mcp_runtime.rs, src/microsoft_oauth.rs, src/mobile_system_bars.rs, src/notion_import.rs, src/ocr_packages.rs, src/plugins.rs, src/plugin_terminal.rs, src/printing.rs, src/quick_record.rs, src/record_file.rs, src/record_transaction.rs, src/remote_skills.rs, src/screenshot.rs, src/screenshot_cleanup.rs, src/self_hosted_crypto.rs, src/self_hosted_files.rs, src/self_hosted_security.rs, src/skills.rs, src/skill_runtime.rs, src/statusbar.rs, src/storefront.rs, src/system_permissions.rs, src/system_trash.rs, src/tray.rs, src/vector_search.rs, src/web_clipper.rs, src/window.rs |
| keyring | 3.6.3 | `cfg(target_os = "windows")` | 否 | windows-native (no-default) | src/self_hosted_security.rs |
| winreg | 0.10.1,0.52.0,0.55.0 | `cfg(target_os = "windows")` | 否 |  | src/windows_installer.rs |
| windows | 0.56.0,0.58.0,0.59.0,0.61.3 | `cfg(target_os = "windows")` | 否 | Foundation,Foundation_Collections,Globalization,Graphics_Imaging,Media_Ocr,Storage,Storage_Streams,Win32_Foundation,Win32_Storage_FileSystem,Win32_System_Threading,Win32_UI_WindowsAndMessaging | src/mcp.rs, src/ocr_packages.rs, src/plugins.rs, src/quick_record.rs, src/screenshot.rs, src/self_hosted_files.rs, src/skill_runtime.rs |
| webview2-com | 0.38.0 | `cfg(target_os = "windows")` | 否 |  | src/browser.rs, src/window.rs |
| windows (as windows61) | 0.56.0,0.58.0,0.59.0,0.61.3 | `cfg(target_os = "windows")` | 否 | Win32_Foundation,Win32_System_Com,Win32_System_Com_StructuredStorage,Win32_UI_Input_KeyboardAndMouse | src/browser.rs, src/window.rs |
| openssl | 0.10.73 | `cfg(target_os = "android")` | 否 | vendored | 无直接引用 |
| block2 | 0.5.1,0.6.1 | `cfg(target_os = "macos")` | 否 |  | src/browser.rs |
| core-graphics | 0.23.2,0.24.0,0.25.0 | `cfg(target_os = "macos")` | 否 |  | src/system_permissions.rs |
| objc2-app-kit | 0.3.1 | `cfg(target_os = "macos")` | 否 | NSBitmapImageRep,NSGraphics,NSImage,NSImageRep,NSPrintInfo,NSPrintOperation,NSResponder,NSRunningApplication,NSScreen,NSWindow,NSWorkspace,NSCell,NSControl,NSImageView,NSView (no-default) | src/browser.rs, src/printing.rs, src/screenshot.rs |
| objc2-web-kit | 0.3.1 | `cfg(target_os = "macos")` | 否 | WKWebView,WKNavigation,WKSnapshotConfiguration,block2,objc2-app-kit (no-default) | src/browser.rs, src/printing.rs |
| objc2 | 0.5.2,0.6.4 | `cfg(any(target_os = "macos", target_os = "ios"))` | 否 |  | src/apple_sync_credentials.rs, src/browser.rs, src/printing.rs, src/screenshot.rs, src/storefront.rs, src/system_permissions.rs |
| objc2-foundation | 0.2.2,0.3.2 | `cfg(any(target_os = "macos", target_os = "ios"))` | 否 | NSDictionary,NSError,NSFileManager,NSValue,NSObject,NSString,NSURL (no-default) | src/apple_sync_credentials.rs, src/browser.rs, src/cloud_folder_sync.rs, src/printing.rs, src/screenshot.rs, src/system_permissions.rs |
| objc2-store-kit | 0.3.2 | `cfg(any(target_os = "macos", target_os = "ios"))` | 否 | std,SKPaymentQueue,SKStorefront (no-default) | src/storefront.rs |
| keyring | 3.6.3 | `cfg(target_os = "linux")` | 是 | async-secret-service,tokio,crypto-rust (no-default) | src/self_hosted_security.rs |

## 4. Cargo.lock 原生库线索

- `*-sys` 包（52）：atk-sys@0.18.2, cairo-sys-rs@0.18.2, clang-sys@1.8.1, core-foundation-sys@0.8.7, dirs-sys@0.3.7, dirs-sys@0.5.0, drm-sys@0.8.0, freetype-sys@0.20.1, fsevent-sys@4.1.0, gbm-sys@0.4.0, gdk-pixbuf-sys@0.18.0, gdk-sys@0.18.2, gdkwayland-sys@0.18.2, gdkx11-sys@0.18.2, gio-sys@0.18.1, glib-sys@0.18.1, gobject-sys@0.18.0, gtk-sys@0.18.2, inotify-sys@0.1.8, javascriptcore-rs-sys@1.1.1, jni-sys@0.3.0, js-sys@0.3.106, kqueue-sys@1.0.4, libappindicator-sys@0.9.0, libdbus-sys@0.2.7, libspa-sys@0.8.0, libsqlite3-sys@0.30.1, libz-rs-sys@0.5.5, linux-raw-sys@0.4.15, linux-raw-sys@0.6.5, linux-raw-sys@0.9.4, mac-notification-sys@0.6.15, ndk-sys@0.6.0+11769913, objc-sys@0.3.5, openssl-sys@0.9.109, pango-sys@0.18.0, pipewire-sys@0.8.0, security-framework-sys@2.17.0, soup3-sys@0.5.0, system-configuration-sys@0.6.0, vswhom-sys@0.1.3, wayland-sys@0.31.6, web-sys@0.3.106, webkit2gtk-sys@2.0.2, webview2-com-sys@0.38.0, windows-sys@0.45.0, windows-sys@0.48.0, windows-sys@0.52.0, windows-sys@0.59.0, windows-sys@0.60.2, windows-sys@0.61.2, yeslogic-fontconfig-sys@6.0.1

- 原生库/构建工具相关包：

| 包 | 版本 | 被依赖(前12) |
|---|---|---|
| ring | 0.17.14 | note-gen, quinn-proto, rustls, rustls-webpki |
| openssl | 0.10.73 | native-tls, note-gen |
| openssl-sys | 0.9.109 | native-tls, openssl |
| openssl-src | 300.5.1+3.5.1 | openssl-sys |
| libsqlite3-sys | 0.30.1 | sqlx-sqlite |
| libz-rs-sys | 0.5.5 | flate2 |
| freetype-sys | 0.20.1 | font-kit |
| libdbus-sys | 0.2.7 | dbus |
| xcb | 1.5.0 | xcap |
| x11 | 2.21.0 | gdkx11, gdkx11-sys |
| x11-dl | 2.21.0 | tao, wry |
| wayland-sys | 0.31.6 | wayland-backend |
| pipewire | 0.8.0 | xcap |
| libspa-sys | 0.8.0 | libspa, pipewire, pipewire-sys |
| pipewire-sys | 0.8.0 | pipewire |
| webkit2gtk-sys | 2.0.2 | webkit2gtk, wry |
| gtk-sys | 0.18.2 | gtk, libappindicator, libappindicator-sys, rfd, webkit2gtk, webkit2gtk-sys |
| glib-sys | 0.18.1 | atk-sys, cairo-sys-rs, gdk-pixbuf-sys, gdk-sys, gdkwayland-sys, gdkx11-sys, gio-sys, glib, gobject-sys, gtk-sys, javascriptcore-rs-sys, pango-sys |
| gio-sys | 0.18.1 | gdk-pixbuf-sys, gdk-sys, gio, glib, gtk-sys, soup3-sys, webkit2gtk, webkit2gtk-sys |
| gdk-sys | 0.18.2 | gdk, gdkwayland-sys, gdkx11-sys, gtk-sys, webkit2gtk, webkit2gtk-sys |
| cairo-sys-rs | 0.18.2 | cairo-rs, gdk-sys, gtk-sys, webkit2gtk-sys |
| pango-sys | 0.18.0 | gdk-sys, gtk-sys, pango |
| bindgen | 0.69.5 | libspa-sys, pipewire-sys |
| cc | 1.2.29 | embed-resource, freetype-sys, iana-time-zone-haiku, libspa, libspa-sys, libsqlite3-sys, mac-notification-sys, objc2-exception-helper, openssl-src, openssl-sys, ring, vswhom-sys |
| pkg-config | 0.3.32 | freetype-sys, gdk-sys, gdkwayland-sys, gtk, khronos-egl, libdbus-sys, libsqlite3-sys, openssl-sys, system-deps, wayland-sys, webkit2gtk-sys, x11 |
| vcpkg | 0.2.15 | libsqlite3-sys, openssl-sys |

- 依赖构建工具链的包数：

  - `cc`：13 个包：embed-resource@3.0.5, freetype-sys@0.20.1, iana-time-zone-haiku@0.1.2, libspa@0.8.0, libspa-sys@0.8.0, libsqlite3-sys@0.30.1, mac-notification-sys@0.6.15, objc2-exception-helper@0.1.1, openssl-src@300.5.1+3.5.1, openssl-sys@0.9.109, ring@0.17.14, vswhom-sys@0.1.3, wayland-backend@0.3.10
  - `cmake`：0 个包
  - `bindgen`：2 个包：libspa-sys@0.8.0, pipewire-sys@0.8.0
  - `pkg-config`：14 个包：freetype-sys@0.20.1, gdk-sys@0.18.2, gdkwayland-sys@0.18.2, gtk@0.18.2, khronos-egl@6.0.0, libdbus-sys@0.2.7, libsqlite3-sys@0.30.1, openssl-sys@0.9.109, system-deps@6.2.2, wayland-sys@0.31.6, webkit2gtk-sys@2.0.2, x11@2.21.0, x11-dl@2.21.0, yeslogic-fontconfig-sys@6.0.1
  - `vcpkg`：2 个包：libsqlite3-sys@0.30.1, openssl-sys@0.9.109
  - `system-deps`：17 个包：atk-sys@0.18.2, cairo-sys-rs@0.18.2, gdk-pixbuf-sys@0.18.0, gdk-sys@0.18.2, gdkwayland-sys@0.18.2, gdkx11-sys@0.18.2, gio-sys@0.18.1, glib-sys@0.18.1, gobject-sys@0.18.0, gtk-sys@0.18.2, javascriptcore-rs-sys@1.1.1, libspa@0.8.0, libspa-sys@0.8.0, pango-sys@0.18.0, pipewire-sys@0.8.0, soup3-sys@0.5.0, webkit2gtk-sys@2.0.2
  - `autocfg`：5 个包：indexmap@1.9.3, lock_api@0.4.13, memoffset@0.9.1, num-iter@0.1.45, num-traits@0.2.19

- 平台相关 crate 名（锁文件里出现即代表某 target 下可能编入，是否在 ohos 编入需 `cargo tree --target aarch64-unknown-linux-ohos` 验证，当前无 cargo，**未验证**）：

  android-tzdata, android_system_properties, ashpd, atk, atk-sys, cairo-rs, cairo-sys-rs, core-foundation, core-foundation-sys, core-graphics, core-graphics-types, core-text, dbus, dbus-secret-service, freetype-sys, gdk, gdk-pixbuf, gdk-pixbuf-sys, gdk-sys, gdkwayland-sys, gdkx11, gdkx11-sys, gio, gio-sys, glib, glib-macros, glib-sys, gtk, gtk-sys, gtk3-macros, javascriptcore-rs, javascriptcore-rs-sys, jni, jni-sys, libappindicator, libappindicator-sys, libspa, libspa-sys, muda, ndk, ndk-sys, nix, objc2, objc2-app-kit, objc2-av-foundation, objc2-avf-audio, objc2-cloud-kit, objc2-core-audio, objc2-core-audio-types, objc2-core-data, objc2-core-foundation, objc2-core-graphics, objc2-core-image, objc2-core-location, objc2-core-media, objc2-core-video, objc2-encode, objc2-exception-helper, objc2-foundation, objc2-io-surface, objc2-metal, objc2-osa-kit, objc2-quartz-core, objc2-store-kit, objc2-ui-kit, objc2-user-notifications, objc2-web-kit, pango, pango-sys, pipewire, pipewire-sys, secret-service, soup3, soup3-sys, tao, tao-macros, tray-icon, wayland-backend, wayland-client, wayland-protocols, wayland-protocols-wlr, wayland-scanner, wayland-server, wayland-sys, webkit2gtk, webkit2gtk-sys, webview2-com, webview2-com-macros, webview2-com-sys, winapi, winapi-i686-pc-windows-gnu, winapi-util, winapi-x86_64-pc-windows-gnu, windows, windows-collections, windows-core, windows-future, windows-implement, windows-interface, windows-link, windows-numerics, windows-registry, windows-result, windows-strings, windows-sys, windows-targets, windows-threading, windows-version, windows-win, windows_aarch64_gnullvm, windows_aarch64_msvc, windows_i686_gnu, windows_i686_gnullvm, windows_i686_msvc, windows_x86_64_gnu, windows_x86_64_gnullvm, windows_x86_64_msvc, wry, x11, x11-dl, x11rb, x11rb-protocol, xcb, zbus, zbus_macros, zbus_names

- 多版本并存：91 个 crate

## 5. src 文件行数

| 文件 | 行数 |
|---|---|
| src/ai.rs | 695 |
| src/analytics.rs | 55 |
| src/android_cloud_folder.rs | 355 |
| src/android_ocr.rs | 72 |
| src/apple_sync_credentials.rs | 150 |
| src/app_setup.rs | 63 |
| src/article_search/sparse_skim.rs | 155 |
| src/article_search.rs | 221 |
| src/backup.rs | 368 |
| src/backup_manager.rs | 904 |
| src/bm25_index.rs | 154 |
| src/browser.rs | 624 |
| src/cloud_folder_sync.rs | 626 |
| src/database_recovery.rs | 28 |
| src/deep_link.rs | 78 |
| src/device.rs | 57 |
| src/document_parser.rs | 145 |
| src/file_open.rs | 111 |
| src/fonts.rs | 41 |
| src/fuzzy_search.rs | 156 |
| src/initial_setup.rs | 273 |
| src/ios_ocr.rs | 200 |
| src/lib.rs | 362 |
| src/local_mcp.rs | 1396 |
| src/main.rs | 411 |
| src/mcp.rs | 529 |
| src/mcp_runtime.rs | 708 |
| src/microsoft_oauth.rs | 63 |
| src/mobile_system_bars.rs | 102 |
| src/notion_import.rs | 288 |
| src/ocr_packages.rs | 493 |
| src/plugins.rs | 7424 |
| src/plugin_terminal.rs | 254 |
| src/printing.rs | 144 |
| src/quick_record.rs | 94 |
| src/record_file.rs | 108 |
| src/record_transaction.rs | 65 |
| src/remote_skills.rs | 1547 |
| src/screenshot.rs | 1311 |
| src/screenshot_cleanup.rs | 256 |
| src/self_hosted_crypto.rs | 288 |
| src/self_hosted_files.rs | 920 |
| src/self_hosted_security.rs | 290 |
| src/skills.rs | 1776 |
| src/skill_runtime.rs | 1584 |
| src/statusbar.rs | 18 |
| src/storefront.rs | 30 |
| src/system_permissions.rs | 46 |
| src/system_trash.rs | 27 |
| src/tray.rs | 373 |
| src/vector_search.rs | 278 |
| src/web_clipper.rs | 1146 |
| src/window.rs | 274 |
| src/windows_installer.rs | 224 |
| build.rs | 147 |

## 6. tauri 耦合点（计数与前 5 个行号）

| 文件 | tauri:: | AppHandle | State< | Window | tauri_plugin_ |
|---|---|---|---|---|---|
| src/ai.rs | 9 (L12,292,301,310,430) | 11 (L12,116,122,199,296) | 9 (L295,304,314,338,433) | — | — |
| src/analytics.rs | 1 (L31) | — | — | — | — |
| src/android_cloud_folder.rs | 26 (L2,125,131,137,148) | 14 (L4,124,133,150,164) | 1 (L125) | — | — |
| src/android_ocr.rs | 1 (L3) | 3 (L5,43,48) | — | — | — |
| src/apple_sync_credentials.rs | 2 (L8,69) | 6 (L8,19,24,29,36) | — | — | — |
| src/app_setup.rs | 3 (L9,11,55) | — | — | 1 (L26) | — |
| src/article_search/sparse_skim.rs | — | — | — | — | — |
| src/article_search.rs | 4 (L5,123,125,152) | — | — | — | 1 (L6) |
| src/backup.rs | 1 (L5) | 4 (L5,37,117,158) | — | — | — |
| src/backup_manager.rs | 6 (L9,380,476,754,755) | 4 (L9,382,722,765) | — | — | 1 (L10) |
| src/bm25_index.rs | 2 (L4,14) | — | 1 (L16) | — | 1 (L5) |
| src/browser.rs | 20 (L2,168,228,230,231) | 15 (L3,169,215,237,246) | — | 6 (L3,145,292,297,303) | — |
| src/cloud_folder_sync.rs | 10 (L9,64,68,434,458) | 1 (L547) | — | — | — |
| src/database_recovery.rs | 2 (L4,8) | 2 (L4,9) | — | — | — |
| src/deep_link.rs | 3 (L4,19,21) | 4 (L4,29,38,47) | 1 (L21) | — | 1 (L5) |
| src/device.rs | 1 (L1) | — | — | — | — |
| src/document_parser.rs | 3 (L6,134,140) | 4 (L6,72,113,136) | — | — | 1 (L7) |
| src/file_open.rs | 3 (L4,9,10) | 6 (L4,17,22,33,49) | 1 (L10) | — | — |
| src/fonts.rs | 1 (L7) | — | — | — | — |
| src/fuzzy_search.rs | 1 (L6) | — | — | — | — |
| src/initial_setup.rs | 2 (L7,171) | 3 (L7,197,219) | — | — | 1 (L8) |
| src/ios_ocr.rs | 8 (L3,10,141,145,165) | 10 (L5,69,73,84,130) | — | — | — |
| src/lib.rs | 12 (L96,97,102,103,108) | — | — | 3 (L97,103,109) | 10 (L116,117,118,119,120) |
| src/local_mcp.rs | 16 (L21,883,980,1002,1007) | 10 (L21,73,110,178,852) | 14 (L759,1003,1011,1044,1058) | — | 1 (L22) |
| src/main.rs | 14 (L113,114,118,119,123) | 1 (L129) | — | 5 (L1,114,119,124,143) | 18 (L144,147,149,154,155) |
| src/mcp.rs | 6 (L6,206,212,367,390) | 1 (L212) | 4 (L213,370,395,441) | 6 (L132,137,147,154,231) | — |
| src/mcp_runtime.rs | 5 (L7,8,454,463,589) | 5 (L8,402,423,465,591) | 2 (L466,592) | 1 (L206) | — |
| src/microsoft_oauth.rs | 5 (L10,11,16,18,32) | 2 (L11,18) | — | — | — |
| src/mobile_system_bars.rs | 5 (L4,9,12,65,94) | 2 (L9,67) | — | — | — |
| src/notion_import.rs | 2 (L247,249) | — | — | — | — |
| src/ocr_packages.rs | 2 (L3,103) | 6 (L3,41,93,117,157) | — | 6 (L14,279,281,346,356) | — |
| src/plugins.rs | 29 (L24,5263,5276,5511,5525) | 53 (L24,1457,2238,2490,2945) | 17 (L5266,5279,5514,5528,5560) | — | 1 (L25) |
| src/plugin_terminal.rs | 5 (L6,131,205,222,240) | 4 (L6,53,66,133) | 4 (L134,207,224,242) | — | 1 (L7) |
| src/printing.rs | 3 (L1,3,18) | — | — | 4 (L3,15,73,74) | — |
| src/quick_record.rs | 3 (L1,48,65) | — | — | 13 (L1,8,9,10,19) | — |
| src/record_file.rs | 8 (L1,4,61,63,87) | 6 (L1,40,46,62,88) | 1 (L40) | — | — |
| src/record_transaction.rs | 2 (L3,26) | — | 1 (L28) | — | 1 (L4) |
| src/remote_skills.rs | 1 (L18) | 7 (L18,307,417,1047,1210) | 3 (L308,418,484) | — | — |
| src/screenshot.rs | 40 (L1,4,6,40,384) | 15 (L1,41,285,331,534) | — | 71 (L4,6,66,241,242) | — |
| src/screenshot_cleanup.rs | 3 (L9,53,74) | 10 (L9,25,48,111,115) | — | — | — |
| src/self_hosted_crypto.rs | 11 (L50,55,65,78,91) | — | — | — | — |
| src/self_hosted_files.rs | 14 (L10,23,32,37,47) | 9 (L10,76,194,249,289) | — | 1 (L393) | — |
| src/self_hosted_security.rs | 9 (L3,22,36,48,63) | 18 (L3,23,37,49,65) | — | 1 (L200) | — |
| src/skills.rs | 1 (L6) | 8 (L6,139,227,319,336) | — | — | — |
| src/skill_runtime.rs | 8 (L13,169,224,458,490) | 10 (L13,171,226,460,492) | 5 (L172,227,493,563,658) | 1 (L1139) | — |
| src/statusbar.rs | 2 (L1,7) | — | — | — | — |
| src/storefront.rs | 1 (L27) | — | — | — | — |
| src/system_permissions.rs | 2 (L12,43) | — | — | — | — |
| src/system_trash.rs | 2 (L4,16) | — | — | — | — |
| src/tray.rs | 7 (L1,4,56,76,108) | 10 (L8,56,78,104,184) | — | 2 (L204,208) | 1 (L2) |
| src/vector_search.rs | 5 (L5,40,87,187,271) | — | 3 (L42,89,189) | — | 1 (L6) |
| src/web_clipper.rs | 10 (L23,522,858,907,923) | 5 (L23,106,130,173,501) | 16 (L561,579,631,667,694) | — | 1 (L24) |
| src/window.rs | 7 (L1,7,38,39,121) | 9 (L1,38,121,135,194) | — | 8 (L1,7,68,133,134) | 1 (L2) |
| src/windows_installer.rs | — | — | — | 5 (L8,48,84,139,169) | — |
| build.rs | — | — | — | — | — |
