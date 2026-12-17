# 任务 A：Rust 后端 → 鸿蒙（linux-ohos）可移植性审计

## 背景
项目：把开源软件 NoteGen（Tauri 2 + Next.js）做成 HarmonyOS 7（API 26.0.0）手机/平板/电脑应用。
上游源码在 `C:/Users/yxxck/Workspaces/NoteGen-Harmony/upstream/`（只读，**不要修改**，不要 git commit 它）。Rust 后端在 `upstream/src-tauri/`（`Cargo.toml`、`Cargo.lock`、`src/*.rs`、`vendor/tauri-plugin-clipboard`、`native-android`、`native-ocr`、`capabilities/`、`tauri.conf.json`）。
先读 `C:/Users/yxxck/Workspaces/NoteGen-Harmony/AGENTS.md`（文档优先硬约束）。

## 已核实事实（可直接引用，来源见括号）
- Rust 官方有 ohos 目标：`aarch64-unknown-linux-ohos`、`armv7-unknown-linux-ohos`、`x86_64-unknown-linux-ohos` 为 Tier 2（with host tools），`loongarch64-unknown-linux-ohos` 为 Tier 3（https://doc.rust-lang.org/rustc/platform-support/openharmony.html）。需要 OpenHarmony SDK 的 clang 包装脚本做链接器；文档写"targets support cargo, which require ohos-openssl"。
- 本机**没有安装 Rust/cargo**，所以不能编译。你的结论只能基于：Cargo.toml/Cargo.lock、crate 源码（可从 https://static.crates.io/crates/<name>/<name>-<version>.crate 下载 tar.gz 解开读 `build.rs`、`Cargo.toml`、`src` 里的 `cfg`）、rustc 目标定义（https://raw.githubusercontent.com/rust-lang/rust/master/compiler/rustc_target/src/spec/targets/aarch64_unknown_linux_ohos.rs 等，用来确认 `target_os`/`target_env`/`target_vendor` 的值）。
- 鸿蒙方案里 Tauri OHOS 分支存在但未合入主线：`tauri-apps/tauri` 分支 `feat/open-harmony`（最后提交 2026-07-30，领先 dev 40 提交、落后 440），demo 见 `richerfu/tauri-demo`；它用 `cfg(target_env = "ohos")` 区分，依赖 `napi-ohos`、`openharmony-ability`。NoteGen 把 tauri 锁在 `=2.11.6`。请不要重复调查这一块，另有人负责；你只需在审计里标出"若走 Tauri OHOS 分支，哪些 crate 受版本锁影响"。

## 要产出（只写这些文件）
1. `tools/audit/audit-rust.mjs`：可一键重跑的 Node 脚本（Node v22，只用标准库；不要 `npm install`），读 `upstream/src-tauri/Cargo.toml` 与 `Cargo.lock`，输出：
   - 所有直接依赖（含 `[target.'cfg(...)'.dependencies]` 分段、`[dependencies.xxx]`、`[patch]`、features）及其被哪些 `src/*.rs` 使用（grep `use xxx` / `xxx::`，注意 crate 名里 `-` 与 `_` 互换）；
   - 对每个 cfg 分段，求值它在 `target_os="linux", target_env="ohos"`（非 android/ios/macos/windows）下是否为真；**重点：`not(any(target_os="android", target_os="ios"))` 这类桌面分段在 ohos 上会被打开**，列出被误开的依赖；
   - Cargo.lock 中所有包数、`*-sys` 包、含 `cc`/`cmake`/`bindgen`/`pkg-config` 构建依赖的包、`ring`/`openssl*`/`aws-lc*`/`libsqlite3-sys`/`libz-sys` 等原生库；
   - 输出到 `docs/audit/rust-deps.json` 与 `docs/audit/rust-deps.md`。脚本头部写用法，不依赖网络（下载 crate 源码的分析另做，结论手写进报告并注明版本）。
2. `docs/audit/rust-crates.md`：**逐个直接依赖**（每个都要有一行，没有遗漏）的判定表，列：crate@锁定版本｜用途与使用位置（文件）｜是否被目标分段打开｜linux-ohos 判定｜依据。判定取值只能是：`可直接交叉编译`（纯 Rust 或仅需 SDK clang 编 C）、`需补丁/改配置`、`必须替换/重写`、`暂时无法支持`、`不需要（桌面专属，可删）`。依据必须写明读了什么：例如"ring 0.17.x build.rs 第 N 行按 target 名选汇编，包含 ... ohos 的分支/不含"；读不到就写"未验证"，**不要猜**。对高风险 crate 必须真的下载源码核对：`ring`、`sqlx`/`libsqlite3-sys`（含 bundled 的 sqlite C 编译与 `cc` crate 对 ohos 的识别）、`openssl`/`openssl-sys`（cfg 为 android 的那条）、`rustls`/`reqwest`/`tokio`/`mio`/`socket2`/`rustix`/`getrandom`、`keyring`、`xcap`、`font-kit`、`portable-pty`、`trash`、`machine-uid`、`tauri-plugin-*`（fs/http/dialog/notification/os/store/sql/shell/opener/clipboard-manager/process/updater/global-shortcut/window-state/deep-link/single-instance/autostart）、`anydoc`（它的依赖树在 Cargo.lock 里展开，看有无 C/C++/OS 绑定）、`vendor/tauri-plugin-clipboard`、`argon2`/`chacha20poly1305`/`x25519-dalek`/`hkdf`/`sha2`（确认纯 Rust）、`rayon`、`axum`、`reqwest_dav`、`reqwest-websocket`。
3. `docs/audit/rust-modules.md`：`upstream/src-tauri/src/*.rs` 每个文件一行以上：行数、做什么（读过代码后写，引用函数名/`#[tauri::command]` 名）、用到的平台相关依赖、涉及的 invoke 命令名、对本项目的去向：`业务核心（保留为跨平台 Rust 库）`/`需要适配（平台差异在哪）`/`用 ArkTS/TS 重写`/`桌面专属，不做`，并写依据。另附"建议拆成的 Rust crate 划分"一节：把与 tauri 无关的纯逻辑（加密、检索、备份、同步辅助等）与依赖 `tauri::` 的胶水分开，指出每个模块里 `tauri::` 耦合的具体位置（grep `tauri::`、`AppHandle`、`State<`、`Window`）。
4. 在 `docs/audit/rust-crates.md` 开头写 10 行以内的小结：多少 crate 可直接编、多少需改、多少要换、多少无法支持；以及"最大的 5 个编译风险"。

## 纪律
- 每个结论带文件路径（相对 `upstream/`）和你实际读到的要点；没读到就标 `未验证`。
- 涉及 HarmonyOS/NDK/N-API 平台行为的话，要有官方文档依据：用 `tools/doc-search.ps1`、`tools/doc-fetch.ps1`（PowerShell，用法见脚本头）找 developer.huawei.com 官方文档；它们输出 UTF-8 文件，**控制台是 GBK，直接 print 中文会乱码，请 `-Out` 到文件后用读文件工具查看**。不查就标 `未验证`。
- 只允许写 `docs/audit/` 与 `tools/audit/` 下属于你的文件。下载的 crate 源码放 `$KIROCREW_SCRATCH`（不入库）。不要 `git add`/`commit`。不要修改 upstream。
- 完成后用一段话汇报：写了哪些文件、最关键的 5 个发现、哪些地方标了未验证。
