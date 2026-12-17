#!/usr/bin/env node
// gen-rust-crates.mjs — 由 docs/audit/rust-deps.json（audit-rust.mjs 产出）+ 下方手写判定表生成 docs/audit/rust-crates.md。
// 用法: node tools/audit/audit-rust.mjs && node tools/audit/gen-rust-crates.mjs
// 判定依据 = 审计时下载到 $KIROCREW_SCRATCH/crates 的 crate 源码（版本取自 Cargo.lock），写在 V 表的第 4 列；读不到的写"未验证"。
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const J = JSON.parse(fs.readFileSync(path.join(ROOT, 'docs/audit/rust-deps.json'), 'utf8'));

const A = '可直接交叉编译', B = '需补丁/改配置', C = '必须替换/重写', D = '暂时无法支持', E = '不需要（桌面专属，可删）';
// [判定, 用途, 依据]；键 = crate 名，或 "crate|分段关键字" 以区分同名多条
const V = {
  'tauri|common': [D, 'App 框架：invoke、窗口、事件，所有 src/*.rs 都依赖', 'tauri 2.11.6 Cargo.toml: `cfg(any(linux,dragonfly,freebsd,openbsd,netbsd))` 段依赖 gtk、webkit2gtk；tauri-runtime-wry 2.11.4 同样；wry 0.55.1 的 linux 段依赖 gtk/webkit2gtk-sys/soup3/javascriptcore-rs/x11-dl；tao 0.35.3 的 linux 段依赖 gtk/dbus/x11-dl/gdkwayland-sys。ohos 的 target_os 是 "linux"（rustc_target base/linux_ohos.rs 继承 base/linux.rs），这些段全部会打开，gtk-sys 在 ohos 上不可能链接。上述 4 个 crate 的源码里 grep "ohos" 零命中。→ 主线无法编；只能走 tauri `feat/open-harmony` 分支（另有人调查），该分支改用 `target_env="ohos"` 区分，NoteGen 的 `=2.11.6` 精确锁与 tauri-plugin-http `=2.3.0`、tauri-plugin-notification `=2.4.0`、tauri-plugin-process `=2.2.2`、tauri-plugin-autostart `=2.4.0` 的精确锁需要一并放开（未验证分支内容）'],
  'tauri|desktop': [D, '同上，桌面分段 `not(any(android,ios))` 再声明一次 features=[]', '该分段在 ohos 为真（evalCfg），与上条同一依赖，无额外含义；见上条'],
  'tauri-plugin-shell': [B, '启动外部进程/sidecar（lib.rs 注册；前端 shell 调用）', '2.3.0 Cargo.toml 仅 `cfg(ios)` 段依赖 tauri，无 linux 专属依赖；平台支持表 linux=full、android/ios=partial。仅依赖 tauri，故随 tauri 的 OHOS 方案；OHOS 应用沙箱能否 spawn 子进程：未验证（需官方文档/真机）'],
  'serde': [A, '序列化 derive，所有模块', '纯 Rust，无 build.rs 平台分支（未下载源码，依据：锁文件依赖仅 serde_derive；常识不作为依据）→ 未验证源码，风险极低'],
  'serde_json': [A, 'JSON，所有模块', '同上，未验证源码；features=float_roundtrip 纯 Rust'],
  'serde_json_canonicalizer': [A, '规范化 JSON，plugins.rs 签名校验', '未验证源码；锁文件依赖仅 serde/ryu 类纯 Rust（未逐项读）'],
  'serde_yaml': [A, 'skills.rs 解析 SKILL.md frontmatter', '未验证源码；0.9.34+deprecated，纯 Rust（unsafe-libyaml 的 C 转译 Rust，无 cc）→ 未验证'],
  'tauri-plugin-store': [B, '键值存储 store 文件：settings、secrets 回落文件、插件状态（backup_manager/initial_setup/plugins/window/tray 等 10 个文件使用）', '2.3.0 Cargo.toml 仅 `cfg(ios)` 段依赖 tauri，无 linux 专属依赖；平台支持表 android/ios=full。随 tauri 的 OHOS 方案；前端 JS 绑定需走 invoke，由 OHOS 的 tauri 运行时承载'],
  'tauri-plugin-fs': [B, '前端 fs 访问 + watch；article_search/document_parser 用其 scope 校验', '2.4.0；锁文件依赖含 notify 8.2.0（features=watch）→ inotify/kqueue/fsevent-sys。notify 源码未下载：inotify 在 ohos(musl) 上能否编译/运行 未验证。OHOS 应用沙箱路径与 scope：未验证'],
  'tauri-plugin-dialog': [C, '文件/目录选择、消息框', '2.3.0 Cargo.toml: `cfg(any(macos,windows,linux,...))` 段依赖 rfd+raw-window-handle；rfd 0.15.4 的 linux 段依赖 ashpd(xdg-portal/D-Bus)、glib-sys、gobject-sys、gtk-sys。ohos 的 target_os=linux 会误入该段，gtk-sys 无法链接。→ 用 ArkTS DocumentViewPicker 重写（需官方文档依据，未查）'],
  'tauri-plugin-http': [B, '前端 http fetch（reqwest 封装，unsafe-headers）', '2.3.0 Cargo.toml reqwest default-features=false，TLS 由 NoteGen 的 reqwest features 决定；无 linux 专属依赖；本包 `=2.3.0` 精确锁'],
  'tauri-plugin-os': [B, '系统信息（platform/arch）', '2.3.2 无平台专属 target 段（Cargo.toml 无 [target.*]）；平台识别返回值对 ohos 是否为 "linux"：未验证（需读其 src）'],
  'tauri-plugin-single-instance': [E, 'main.rs 单实例 + deep-link 参数转发（注意：写在无条件 [dependencies] 里，ohos 也会编）', '2.3.2 Cargo.toml: `cfg(linux)` 依赖 zbus（D-Bus），平台表 android/ios=none；ohos 无 session bus（未验证）。移动端不需要，应改为条件依赖并删除'],
  'urlencoding': [A, 'remote_skills.rs URL 编码', '纯 Rust（未验证源码）'],
  'percent-encoding': [A, 'notion_import/remote_skills', '纯 Rust（未验证源码）'],
  'fuzzy-matcher': [A, 'fuzzy_search.rs、article_search(sparse_skim)', '纯 Rust 实现 skim/clangd 算法（未验证源码）'],
  'rayon': [A, 'fuzzy_search.rs 并行检索', 'rayon 1.10.0 无 build.rs；src 里 target_os/target_family 仅 emscripten/wasm（grep 实读）；线程用 std::thread，无 ohos 特殊分支'],
  'tokio': [A, '异步运行时（features=full）：ai/mcp/local_mcp 等', 'tokio 1.46.1 依赖 mio 1.0.4、socket2 0.5.10、libc 0.2.174、signal-hook-registry；`io-uring` 在锁文件里但仅 tokio_unstable+tokio_uring cfg 下启用（未下载核对此 cfg，未验证）。mio linux 走 epoll（未逐行读）；socket2 0.5.10 src/sys/unix.rs L368 显式含 `target_env = "ohos"`；libc 0.2.174 src/unix/mod.rs 含 `target_env="ohos"`（实读）。ohos Rust 目标 tier 2 std 支持 → 可编'],
  'tokio-util': [A, 'ai.rs/remote_skills.rs CancellationToken、codec', '纯 Rust（未验证源码）'],
  'reqwest': [B, 'HTTP 客户端：ai/analytics/plugins/remote_skills/microsoft_oauth', 'reqwest 0.12.22 Cargo.toml: default=[default-tls,charset,http2...]，default-tls=hyper-tls+native-tls；NoteGen 写 features=[json,multipart,stream,rustls-tls,socks] 但**未 default-features=false**，所以 native-tls 也被编入。native-tls 0.2.14: `cfg(not(any(windows, target_vendor="apple")))` 依赖 openssl 0.10.73 / openssl-sys 0.9.109 → ohos 上走系统 OpenSSL 路径（find_normal.rs：需要 OPENSSL_DIR/pkg-config；openssl `vendored` 只在 Cargo.toml 的 android 段开）。ohos 要么设 OPENSSL_DIR（rustc 文档称 cargo 目标需要 ohos-openssl），要么给 openssl-sys 开 vendored（openssl-src 300.5.1 lib.rs L415-417 已映射 aarch64/x86_64/armv7-unknown-linux-ohos），要么 reqwest 改 default-features=false 只用 rustls(ring)。Cargo.lock 另有 reqwest 0.13.5（间接，来自 tauri 系）'],
  'reqwest-websocket': [A, 'ai.rs 语音转写 WebSocket', 'reqwest-websocket 0.4.4：src 无 target cfg、无 build.rs；reqwest default-features=false；依赖 async-tungstenite/tungstenite（纯 Rust）。TLS 继承 reqwest（见 reqwest 行）'],
  'futures-util': [A, 'ai/plugins/remote_skills/vector_search 流处理', '纯 Rust（未验证源码）'],
  'url': [A, 'URL 解析', '纯 Rust（未验证源码）'],
  'reqwest_dav|common': [A, 'WebDAV 同步客户端（**无条件 [dependencies] 与桌面段各声明一次**；src/*.rs 无 `reqwest_dav::` 直接引用，疑由前端/JS 之外无使用，需确认是否可删）', 'reqwest_dav 0.2.1：src 无 target cfg、无 build.rs；reqwest default-features=false；依赖 digest_auth/serde-xml-rs 纯 Rust。grep src/*.rs 无引用，可能是死依赖（未验证 JS 侧）'],
  'reqwest_dav|desktop': [A, '同上（重复声明）', '同上'],
  'tauri-plugin-opener': [C, '打开外部 URL/文件（lib.rs 注册）', '2.4.0 Cargo.toml: `cfg(linux,...)` 依赖 zbus、url，且锁文件含 `open` crate（xdg-open 子进程）；ohos 无 xdg-open/D-Bus（未验证）。→ 用 ArkTS Want/openLink 重写（官方文档未查）'],
  'tauri-plugin-clipboard-manager': [C, '剪贴板读写（lib.rs 注册）', '2.3.0 Cargo.toml: linux 段依赖 arboard 3.6.1；arboard 在 `all(unix,not(macos,android,emscripten))` 依赖 x11rb、wl-clipboard-rs（X11/Wayland）。ohos 无 X11/Wayland → 编得过(纯 Rust)但运行必失败。→ 用 ArkTS pasteboard 重写（官方文档未查）'],
  'uuid': [A, 'ID 生成 v4/v5', 'uuid 1.17.0 依赖 getrandom 0.3.3（src/backends.rs L41: `all(target_os="linux", target_env="")` 走 linux_raw；ohos 的 env 为 "ohos" 不命中，回落到 libc getrandom 后端——未逐行核对回落分支，未验证）'],
  'zip': [A, '备份/技能包/Notion 导入 zip 读写（deflate）', 'Cargo.lock 有 zip 4.6.1（NoteGen 直接依赖）与 8.6.0（anydoc/calamine）；二者依赖 flate2 1.1.2 → libz-rs-sys 0.5.5（zlib-rs，纯 Rust，非 C zlib）与 miniz_oxide、zopfli；无 cc/cmake。zip 源码未下载→未验证 src，但依赖闭包无原生库'],
  'sha2': [A, 'SHA-256（插件包校验、自托管加密）', 'RustCrypto 纯 Rust；aarch64 硬件加速由 cpufeatures 0.2.17 探测：src/aarch64.rs L24/35/51/67/83 为 `cfg(any(target_os="linux",target_os="android"))`（实读），ohos 命中 → 走 getauxval，可编'],
  'chacha20poly1305': [A, 'self_hosted_crypto.rs AEAD 加解密', '锁文件依赖 aead/chacha20/poly1305/cipher/zeroize 纯 Rust；cpufeatures 同上。源码未下载→未验证 cfg'],
  'x25519-dalek': [A, 'self_hosted_crypto.rs 设备密钥对/密钥封装', '依赖 curve25519-dalek（纯 Rust）、rand_core 0.6.4、zeroize；未验证 src'],
  'argon2': [A, 'self_hosted_crypto.rs Argon2id 派生', 'argon2 0.5.3：src 无 target_os/env cfg、无 build.rs（实读）；依赖 blake2/password-hash/base64ct/cpufeatures 纯 Rust'],
  'hkdf': [A, 'self_hosted_crypto.rs HKDF', '纯 Rust（RustCrypto，未验证源码）'],
  'rand_core': [A, 'self_hosted_crypto.rs 随机数（getrandom feature）', 'rand_core 0.6.4 → getrandom 0.2.16。getrandom 0.2.16 src/lib.rs 文档表 "Linux, Android: getrandom syscall…"，靠 target_os=linux 命中（未逐行核对 ohos）。Cargo.lock 同时存在 0.5.1/0.6.4/0.9.3/0.10.1 四个版本'],
  'sqlx': [A, 'SQLite 访问：bm25_index/vector_search/record_transaction/backup_manager/initial_setup/self_hosted_files', 'sqlx 0.8.6 Cargo.toml: `sqlite = [_sqlite, sqlx-sqlite/bundled, ...]` → libsqlite3-sys 0.30.1 `bundled`：build.rs 的 build_bundled 用 cc 编 sqlite3/sqlite3.c（含 FTS5/RTREE/JSON1 等 -D 标志，实读 build.rs L122-140）；仅 android 加 `-DSQLITE_TEMP_STORE=3`，ohos 无特殊处理 → 临时文件目录是否可写：未验证（需真机）；bundled 绑定为预生成（bundled_bindings），无需 bindgen/clang-sys。cc 1.2.29 src/target/parser.rs L217 识别 env "ohos"、generated.rs 含 aarch64/armv7/x86_64/loongarch64-unknown-linux-ohos（实读）。需 `CC_aarch64_unknown_linux_ohos` 指向 SDK clang 包装脚本'],
  'base64': [A, 'base64 编解码', '纯 Rust；锁文件含 0.21.7/0.22.1/0.23.1 三版本（未验证源码）'],
  'anydoc': [A, 'document_parser.rs 解析 pdf/docx/xlsx/csv 等', 'anydoc 0.1.8：无 build.rs、src 无 target cfg（实读）；依赖闭包（Cargo.lock）: calamine 0.36.1、cfb、csv、encoding_rs、flate2、log、pdf-inspector 0.1.8（无 build.rs，src 无 target cfg，实读）→ lopdf 0.42.0、ttf-parser、rayon、include_dir、zip 8.6.0、quick-xml。无 *-sys、无 cc/bindgen（锁文件对照）→ 纯 Rust。lopdf 用 getrandom 0.4.3（未核对 ohos）'],
  'unicode-normalization': [A, 'plugins/plugin_terminal/self_hosted_files 路径规范化', '纯 Rust（未验证源码）'],
  'ring': [A, 'plugins.rs 的 Ed25519 验签（`ring::signature::{UnparsedPublicKey, ED25519}`, L6）；也被 rustls 间接依赖', 'ring 0.17.14 build.rs: ASM_TARGETS 的 LINUX_ABI 列表含 "linux"（L244-257），aarch64+linux → perlasm_format "linux64"（L173-177）；ohos 的 CARGO_CFG_TARGET_OS="linux" 命中；env 仅在 L596 的 `linux && musl && !x86_64` 处用于 -nostdlibinc，ohos 不命中（env="ohos"）。发布包无 .git → 使用预生成汇编（L348 PREGENERATED），不需 perl/nasm。src/cpu/arm.rs L52 `any(android,linux)` → linux::detect(getauxval)。结论：可编，C/汇编由 cc→SDK clang 完成；未真编译'],
  'semver': [A, 'plugins.rs 版本比较', '纯 Rust（未验证源码）'],
  'regex': [A, 'plugins.rs/skill_runtime.rs', '纯 Rust（未验证源码）'],
  'tauri-plugin-notification': [C, '系统通知（lib.rs 注册）', '2.4.0 Cargo.toml: linux 段依赖 notify-rust 4.17.0；notify-rust 的 `all(unix,not(macos))` 段依赖 zbus/dbus 通知（D-Bus）。锁定 `=2.4.0` 精确版本。ohos 无 D-Bus 通知服务（未验证）→ 用 ArkTS notificationManager 重写（官方文档未查）'],
  'tauri-plugin-sql': [B, 'JS 侧 SQL 访问（features=sqlite），bm25/vector/record_transaction 用其 DbInstances 取连接池（`tauri_plugin_sql`）', '2.3.0：sqlite → sqlx/sqlite（同 sqlx 行，bundled）；平台表全 full；依赖 tauri，随 tauri OHOS 方案。Rust 侧通过 State<DbInstances> 耦合（见 rust-modules.md）'],
  'tauri-build': [A, 'build.rs 构建期（宿主机）', '运行于宿主 Windows，不随目标编译；2.6.3；是否识别 ohos 目标（生成 capabilities/权限）：未验证'],
  'tauri-utils': [A, 'build.rs 构建期', '同上，2.9.3，宿主构建期；未验证'],
  'rustix': [A, 'self_hosted_files.rs（fs feature；原子写/目录同步）', 'rustix 1.0.8 build.rs L5-110: linux_raw 后端按 `CARGO_CFG_TARGET_OS`/arch 判断（L14/L18），env 仅在 L165 对 musl+x86 特判；ohos(linux/aarch64) 走 linux_raw，直接发 syscall（不经 libc）；OHOS 应用 seccomp 是否放行：未验证。另有 0.38.44（notify/其他间接）。可通过 `--cfg rustix_use_libc` 强制 libc 后端（build.rs L36）'],
  'portable-pty': [E, 'plugin_terminal.rs 插件终端（PTY）', '0.9.0 依赖 nix 0.28.0、filedescriptor、libc（windows 段才有 winapi）→ 在 ohos 能编（nix 对 ohos 的 cfg 未核对，未验证），但 lib.rs 里 plugin_terminal 为 `not(android,ios)` 才编：ohos 会误开。OHOS 应用无 shell/pty 权限（未验证）。应加 `target_env="ohos"` 排除'],
  'axum': [A, 'local_mcp.rs / web_clipper.rs 本机 HTTP 服务（`axum::serve` 绑 127.0.0.1）', 'axum 0.8.9 src 无 target cfg、无 build.rs（实读）；纯 Rust + tokio/hyper。但用途（本机浏览器扩展/MCP 接入）移动端无意义；这两个模块只在 main.rs 里 `mod`，lib.rs 没有'],
  'tauri-plugin-deep-link': [E, 'deep_link.rs 插件安装链接', '2.4.1 Cargo.toml: `cfg(linux)` 依赖 rust-ini（写 .desktop）；ohos 的链接走 module.json5 skills/uris，应由 ArkTS 接管（官方文档未查）'],
  'tauri-plugin-global-shortcut': [E, 'main.rs 全局快捷键（截图/录入）', '2.3.0：global-hotkey（linux 下用 x11），平台表 android/ios=none；ohos 误开'],
  'tauri-plugin-updater': [E, 'main.rs 应用内更新', '2.9.0 `cfg(linux)` 依赖 dirs/flate2/tar（AppImage 更新）；应用市场分发无需。ohos 误开'],
  'tauri-plugin-window-state': [E, 'main.rs 记忆窗口位置', '2.3.0 平台表 android/ios=none；ohos 手机无意义（平板/PC 窗口化是否需要：未验证）'],
  'tauri-plugin-clipboard': [E, 'main.rs 桌面剪贴板监听/多格式（vendor 补丁版，`[patch.crates-io]` 指向 vendor/tauri-plugin-clipboard）', 'vendor 版 2.1.11：依赖 clipboard-rs 0.2.4、image 0.25.1、tauri、tauri-plugin；clipboard-rs 的 `all(unix,not(macos,android,ios,emscripten))` 段依赖 x11rb（X11）→ ohos 无 X11，运行失败（未验证 x11rb 编译）。移动端剪贴板由 clipboard-manager 替代'],
  'xcap': [E, 'screenshot.rs 桌面截图', 'xcap 0.6.0 `cfg(target_os="linux")` 依赖 xcb、pipewire(libspa-sys/pipewire-sys，需 libpipewire 与 bindgen)、libwayshot-xcap、zbus → ohos 上不可编。移动端不需要截图'],
  'tauri-plugin-process': [E, 'main.rs 退出/重启', '2.2.2 无 linux 专属依赖，平台表 android/ios=none；ohos 上退出由 ArkTS 处理'],
  'machine-uid': [B, 'device.rs get_device_id（桌面路径）', 'machine-uid 0.5.3 src/lib.rs L83-91: `cfg(target_os="linux")` 读 /var/lib/dbus/machine-id 或 /etc/machine-id → ohos 可编但文件是否存在：未验证（大概率无）。device.rs 的 `not(any(android,ios))` 会让 ohos 走此路径；应加 ohos 分支走 get_or_create_device_id（移动端实现）或 ArkTS 提供'],
  'font-kit': [A, 'fonts.rs list_system_fonts 字体选择器', 'font-kit 0.14.3 Cargo.toml L121/L127 对 `target_env="ohos"` 排除 dirs 与 yeslogic-fontconfig-sys；src/sources/fs.rs L180 为 ohos 默认字体目录 `/system/fonts`（实读，注释称 OpenHarmony 的原生 source）；freetype-sys 0.20.1 build.rs 对 target 含 "ohos" 跳过 pkg-config 直接用 cc 编内置 freetype2（实读）。可编；/system/fonts 在应用沙箱是否可读：未验证'],
  'tauri-plugin-autostart': [E, 'main.rs 开机自启', '2.4.0 精确锁；auto-launch 0.5.0 对 unix 写 ~/.config/autostart/*.desktop，平台表 android/ios=none。ohos 误开'],
  'trash': [E, 'system_trash.rs / plugins.rs / self_hosted_files.rs 移入回收站', 'trash 5.2.6 `all(unix,not(macos,ios,android))` 段 → freedesktop 回收站实现（chrono/libc/urlencoding，纯 Rust，可编）；ohos 无 freedesktop 回收站语义。system_trash.rs 已有 android/ios 空实现分支，ohos 需并入该分支'],
  'keyring|windows': [E, 'self_hosted_security.rs Windows 凭据管理器', 'target_os=windows 段，ohos 不打开（evalCfg）'],
  'winreg': [E, 'windows_installer.rs', 'windows 段，ohos 不打开'],
  'windows|plain': [E, 'ocr_packages/mcp/quick_record/screenshot Windows API', 'windows 段，ohos 不打开'],
  'webview2-com': [E, 'browser.rs/window.rs Windows WebView2', 'windows 段，ohos 不打开'],
  'windows|61': [E, 'browser.rs/window.rs（windows 0.61.3 别名 windows61）', 'windows 段，ohos 不打开'],
  'openssl': [B, '（android 段 vendored）；ohos 上该段**不**打开，但 reqwest→native-tls→openssl 在 ohos 仍间接编入', 'openssl 0.10.73 / openssl-sys 0.9.109：无 vendored 时 build/find_normal.rs 需 OPENSSL_DIR；openssl-src 300.5.1 的 lib.rs L415-417 已含 ohos 三目标映射（实读）→ 可给 ohos 也开 vendored（需宿主 perl+make，Windows 宿主构建 OpenSSL 的可行性：未验证）；根治办法见 reqwest 行'],
  'block2': [E, 'browser.rs macOS', 'macos 段，ohos 不打开'],
  'core-graphics': [E, 'system_permissions.rs macOS', 'macos 段，ohos 不打开'],
  'objc2-app-kit': [E, 'macOS', 'macos 段，ohos 不打开'],
  'objc2-web-kit': [E, 'macOS', 'macos 段，ohos 不打开'],
  'objc2': [E, 'Apple 平台', 'macos/ios 段，ohos 不打开（target_vendor="unknown"）'],
  'objc2-foundation': [E, 'Apple 平台', 'macos/ios 段，ohos 不打开'],
  'objc2-store-kit': [E, 'storefront.rs', 'macos/ios 段，ohos 不打开'],
  'keyring|linux': [C, 'self_hosted_security.rs 凭据存储（`cfg(any(windows,linux))`）', 'keyring 3.6.3 Cargo.toml: linux 段依赖 dbus-secret-service、secret-service、zbus、linux-keyutils（均 optional）；NoteGen 开 async-secret-service+tokio+crypto-rust；Cargo.lock 中 keyring 依赖 dbus-secret-service→dbus→libdbus-sys（需 libdbus + pkg-config，ohos 不可得）与 zbus 4.4.0。ohos 的 target_os=linux 命中 → 编译链接失败风险高 / 运行时无 Secret Service。→ 用 ArkTS Asset Store Kit 重写（官方文档未查）；self_hosted_security.rs L239/250-283 的 `any(windows,linux)` 分支必须加 `not(ohos)`'],
};

const segOf = (r) => {
  if (!r.cond) return r.kind === 'build-dependencies' ? 'build' : 'common';
  if (/windows/.test(r.cond)) return 'windows';
  if (/"android"\)$/.test(r.cond) && !/any|not/.test(r.cond)) return 'android';
  if (/not\(any\(target_os = "android", target_os = "ios"\)\)/.test(r.cond)) return 'desktop';
  if (/target_os = "linux"\)$/.test(r.cond) && !/any/.test(r.cond)) return 'linux';
  return 'other';
};
const lookup = (r) => {
  const s = segOf(r);
  const keys = [`${r.crate}|${s}`, r.crate === 'windows' ? (r.alias === 'windows61' ? 'windows|61' : 'windows|plain') : null, r.crate];
  for (const k of keys) if (k && V[k]) return V[k];
  return null;
};

const rows = J.directDeps, missing = [];
const out = [];
const cnt = { [A]: 0, [B]: 0, [C]: 0, [D]: 0, [E]: 0 };
for (const r of rows) {
  const v = lookup(r);
  if (!v) { missing.push(`${r.crate} (${r.cond ?? r.kind})`); continue; }
  cnt[v[0]]++;
  const on = r.enabledOn.ohos === true ? '**是**' : r.enabledOn.ohos === false ? '否' : '?';
  const loc = r.usedIn.length ? r.usedIn.map((f) => f.replace('src/', '')).join(', ') : (r.kind === 'dependencies' ? '无直接引用' : r.kind);
  const seg = r.cond ? '`' + r.cond.replace(/\|/g, '\\|').slice(0, 60) + '`' : '无条件';
  out.push(`| ${r.crate}@${r.locked ?? '?'} | ${v[1].replace(/\|/g, '\\|')}；使用: ${loc.length > 160 ? loc.slice(0, 160) + '…' : loc} | ${seg} → ${on} | ${v[0]} | ${v[2].replace(/\|/g, '\\|')} |`);
}
if (missing.length) { console.error('缺判定:', missing); process.exit(1); }

const total = rows.length;
const head = `# Rust 依赖 → linux-ohos 可移植性判定（逐个直接依赖）

> 生成: \`node tools/audit/audit-rust.mjs && node tools/audit/gen-rust-crates.mjs\`；判定文字在 \`tools/audit/gen-rust-crates.mjs\` 的 V 表里。基线: upstream/src-tauri，Rust ≥1.88，目标 \`aarch64-unknown-linux-ohos\`（target_os="linux", target_env="ohos", target_family="unix", vendor="unknown"，依据 rustc_target base/linux_ohos.rs + base/linux.rs；该目标 has_thread_local=false、tls_model=Emulated）。本机无 cargo，**没有任何一次真实编译**；结论来自 crate 源码/清单阅读（版本 = Cargo.lock）。

## 小结（Cargo.toml 共 ${total} 条直接依赖声明，含同名多段；Cargo.lock 共 ${J.lock.totalPackages} 个包）
- 可直接交叉编译 ${cnt[A]} 条（纯 Rust，或仅需 SDK clang 通过 cc 编 C：ring、sqlite、freetype）。
- 需补丁/改配置 ${cnt[B]} 条（reqwest/openssl TLS 配置、依赖 tauri 的纯逻辑插件、machine-uid 分支）。
- 必须替换/重写 ${cnt[C]} 条（keyring、dialog、notification、opener、clipboard-manager，均因 D-Bus/GTK/X11 假设）。
- 暂时无法支持 ${cnt[D]} 条（tauri 主线 2.11.6，同一依赖两段声明）。
- 不需要（桌面专属，可删）${cnt[E]} 条（含 Windows/macOS/iOS 专属段共 ${rows.filter((r) => r.enabledOn.ohos === false).length} 条在 ohos 上本就不打开）。
- ${J.wrongOpenOnOhos.length} 个依赖靠 \`not(any(android,ios))\` / \`target_os="linux"\` 在 ohos 上被**误打开**（见 rust-deps.md §2）。

**最大 5 个编译风险**
1. tauri 2.11.6 / tauri-runtime-wry / wry / tao 在 target_os="linux" 下强拉 gtk、webkit2gtk、dbus、x11-dl（四个 crate 源码 grep "ohos" 零命中）；只能靠 OHOS 分支，且 NoteGen 对 tauri 及 4 个插件的 \`=\` 精确锁会冲突。
2. tauri-plugin-dialog→rfd(gtk-sys/ashpd)、notification→notify-rust(D-Bus)、opener→zbus、clipboard-manager→arboard(x11rb/wayland)：linux 段全部误开，须逐个替换。
3. keyring（linux 段）：dbus-secret-service→libdbus-sys 需系统 libdbus；self_hosted_security.rs 的 \`any(windows,linux)\` 分支会在 ohos 启用，运行时无 Secret Service。
4. TLS：reqwest 未关 default-features，native-tls→openssl-sys 在 ohos 需要 OPENSSL_DIR 或 vendored（openssl-src 已认 ohos，但需宿主 perl/make）；建议只留 rustls+ring。
5. 全部 \`not(any(android,ios))\` 的 cfg（lib.rs/main.rs/device.rs/self_hosted_files.rs/system_trash.rs 等，见 rust-modules.md）在 ohos 上取桌面分支：skill_runtime/plugin_terminal/portable-pty/machine-uid/trash/xcap 误开；需把条件改成 \`not(any(android,ios,target_env="ohos"))\` 或引入新的 \`ohos\` cfg。

交叉编译前置（官方文档依据：https://doc.rust-lang.org/rustc/platform-support/openharmony.html）：用 SDK 的 clang 包装脚本作链接器，并设 \`CC_aarch64_unknown_linux_ohos\`/\`CARGO_TARGET_AARCH64_UNKNOWN_LINUX_OHOS_LINKER\`；cc 1.2.29 已识别该目标（src/target/parser.rs L217、generated.rs）。

## Tauri OHOS 分支对版本锁的影响（仅标注，不调查分支本身）
- \`tauri =2.11.6\`、\`tauri-plugin-http =2.3.0\`、\`tauri-plugin-notification =2.4.0\`、\`tauri-plugin-process =2.2.2\`、\`tauri-plugin-autostart =2.4.0\`、\`reqwest_dav =0.2.1\`、\`xcap =0.6.0\`、\`trash =5.2.6\`、\`keyring =3.6.3\`、\`webview2-com =0.38.0\`、\`windows61 =0.61.3\`、\`winreg =0.55.0\`、\`serde_json =1\` 是精确锁。
- OHOS 分支（领先 dev 40 提交、落后 440）若换了 tauri 版本，则 tauri-plugin-* 的 \`tauri = "2.x"\` 约束、\`[patch.crates-io] tauri-plugin-clipboard\`、以及所有 \`tauri_plugin_*::init()\` 注册点（lib.rs/main.rs）都需同步；使用 \`[patch.crates-io]\`/\`git =\` 指向分支需把 tauri 与 tauri-runtime-wry/wry/tao 一并 patch（四者互相锁定）。具体可行性：未验证。

## 判定表
| crate@锁定版本 | 用途与使用位置（文件，相对 upstream/src-tauri/src） | 分段 → 是否在 ohos 打开 | linux-ohos 判定 | 依据（读了什么） |
|---|---|---|---|---|
`;
const tail = `
## 附：间接依赖里值得注意的原生/平台包（Cargo.lock，详见 rust-deps.md §4）
- \`*-sys\` 共 ${J.lock.sysPackages.length} 个，其中需要宿主系统库的: webkit2gtk-sys、gtk-sys、gdk-sys、glib-sys、gio-sys、pango-sys、cairo-sys-rs、atk-sys、soup3-sys、javascriptcore-rs-sys、libappindicator-sys、libdbus-sys、wayland-sys、pipewire-sys、libspa-sys、drm-sys、gbm-sys、openssl-sys、libsqlite3-sys、freetype-sys、yeslogic-fontconfig-sys。其中 libsqlite3-sys/freetype-sys/openssl-sys(vendored) 可自带 C 源码；其余均来自 tauri 的 linux 段或 xcap/keyring，ohos 上不可得。
- \`libz-rs-sys\`（zlib-rs，Rust 实现）、\`js-sys\`/\`web-sys\`（wasm）、\`core-foundation-sys\`/\`windows-sys\`/\`objc-sys\`（他平台）不是 C 依赖。
- \`ring\` 0.17.14（经 rustls 0.23.29/rustls-webpki/quinn-proto）与 NoteGen 直接依赖同一份；未发现 aws-lc-sys/aws-lc-rs（Cargo.lock 查无）。
- getrandom 有 0.1.16/0.2.16/0.3.3/0.4.3 四版本；ohos(env="ohos") 在 0.3.3 src/backends.rs L41 的 \`all(target_os="linux", target_env="")\` 不命中（该分支用于 raw-syscall 后端），应回落到 libc 后端（未逐行核对，**未验证**）。
- libc 0.2.174（src/unix/mod.rs L131/L480/L1396 含 ohos）满足 ohos 目标。
`;
fs.writeFileSync(path.join(ROOT, 'docs/audit/rust-crates.md'), head + out.join('\n') + '\n' + tail);
console.log('ok', cnt, 'rows', out.length);
