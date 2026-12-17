# NoteGen → HarmonyOS 7 三端统一应用：架构评估报告

版本：2026-12-16　状态：评估稿（本阶段不做大规模实现）　基线：HarmonyOS 7.0 = API 26.0.0（见 `docs/PLAN.md` §4）
配套：`docs/VERIFICATION-PLAN.md`（技术验证计划）、`docs/audit/`（全部审计脚本与产出，可一键重跑）

## 0. 读法与证据约定

- **目标**：手机、平板、电脑（PC/2in1）三端统一的高质量鸿蒙应用；ArkWeb 承载 NoteGen 原版前端（路线 b′ 已确认），原生化逐步推进。
- **证据标签**（每个结论都带其一）：
  - `[文档:ID]`：华为官方文档，ID 是 `developer.huawei.com/consumer/cn/doc/<目录>/<ID>` 的末段；全文缓存在 `docs/audit/docs-cache/<ID>.txt`，文件头记录更新时间。读取脚本 `tools/doc-search.ps1`、`tools/doc-fetch.ps1`（走文档站自己的接口）。
  - `[上游:路径:行]`：`upstream/`（codexu/note-gen，提交 5247db2，应用 0.41.0）里读到的代码。
  - `[审计:文件§节]`：`docs/audit/` 下由脚本或子审计产出的明细。
  - `[SDK]`：本机 SDK 26.0.1 的 `.d.ts` 中接口存在（只证明签名存在，行为以文档为准）。
  - `[外部]`：GitHub、rustc book 等非华为来源，读取日期 2026-12-16。
  - **`未验证`**：没有当前版本官方文档依据，或需要真机；**不得当作事实使用**，对应验证项见 `docs/VERIFICATION-PLAN.md`（编号 V-xx）。
- 初稿时官方知识 MCP 未启动，一律走文档站接口读取。**2026-12-16 已用官方知识 MCP 复核全部 `[文档:…]` 引用**，一致项、更正项（C1–C11）与 MCP 未收录项见 `docs/VERIFICATION-RESULTS.md`「MCP 复核记录」；MCP 取得的整篇文档在 `docs/audit/mcp-docs/`。正文中被更正处标「〔MCP 复核 Cn〕」。

## 1. 结论一页纸

| 问题 | 结论 | 把握 |
|---|---|---|
| Rust 后端保留吗 | **保留业务逻辑，丢弃 Tauri 外壳和大部分 tauri 插件。** 抽出与 `tauri::` 无关的纯逻辑成 `notegen-core`（加密、检索、备份、同步辅助、数据库与键值的唯一写入口），交叉编译到 `aarch64-unknown-linux-ohos`，经 N-API 供 ArkTS 调用 | 中高（V-01、V-02 已在 Windows 主机实编通过：依赖闭包可编到 ohos，需关掉 reqwest/reqwest_dav 的默认 TLS；真机加载待 V-03） |
| Tauri OHOS 分支 vs 自建宿主 | **自建宿主（ArkTS + ArkWeb + N-API + Rust 核心）为主线**；Tauri OHOS 分支只做 2 天限时对照，不作依赖 | 中高（分支状态已核实，见条目 2） |
| 离线 | 前端 34 MB 静态产物打进 HAP，经 `onInterceptRequest`/`SchemeHandler` 本地提供；启动期 3 处联网（统计、配置中心、更新清单）要断开 | 中（自定义 origin 下 Worker/`crypto.subtle` 等 **未验证**，V-05/V-06） |
| 持久化 | 单一写入权威放在 Rust 核心：自带编译的 SQLite（与桌面同族）+ 原子写键值/文件；`localStorage` 只留 UI 偏好，2 处业务数据迁出 | 中 |
| 数据互通 | 不改 note.db 结构；鸿蒙端运行**同一份** TS 建库代码；加密/ID/路径规范化命令字节兼容，用桌面端生成的黄金样本验证 | 中高 |
| 分层 | Web 前端 / ArkTS 宿主适配 / Rust 核心 三层，两条窄接口（`invoke` 兼容层、C ABI） | 高 |
| 平板界面 | **按窗口宽度选界面，不按设备类型**：窄=手机界面，中=手机界面双栏变体，宽=桌面三栏 | 中（阈值需真机校准） |
| 首版范围 | 以上游移动入口 `lib.rs` 为边界，再减去 Skills 脚本/MCP stdio/插件市场等 | 高（来自上游代码） |

**最大 3 个风险**（全表见 §12）：
1. **Rust → 鸿蒙：编译已通，封装进 HAP 只有间接的官方依据**：华为把 Rust 列为"社区提供语言运行时"，没有 Rust 构建文档 [文档:programming-language1-0000002593254720]〔MCP 复核 C1〕；Windows 主机交叉编译已实测通过（V-01/V-02）。打进 HAP 走官方「在NDK工程中使用预构建库」，但该文档要求 so 由 NDK 工具链生成且设 SONAME [文档:build-with-ndk-prebuilts]〔MCP 复核 C2〕；Rust 代码经 NDK CMake 链接后能否在真机正常加载 `未验证`（V-03）。
2. **ArkWeb 在本地自定义 origin 下的真机行为未知**：module Worker、WASM、`crypto.subtle`、IME 组合态与选区、软键盘避让；且官方写明**每个 Web 组件约占 200 MB 内存**，多实例设计会超预算。
3. **数据互通与长期同步成本**：note.db 位置上游自己就不一致、无 schema 版本号、`store.json` 非原子写；前端 28 万行 + Rust 2.9 万行都要持续跟上游，补丁面必须压到最小。

## 2. 版本与环境基线（已核实）

- API 26.0.0（SemVer）；`compatibleSdkVersion`/`targetSdkVersion` 写 `"26.0.0"` [文档:ide-hvigor-build-profile-app]。HarmonyOS 7.0 默认 Chromium **M144**（可选 M132）[文档:web-component-overview]。
- 本机命令行工具带 SDK 26.0.1（官方称增量版、仅供尝鲜）[文档:overview-2601]；已能构建 .hap（`tools/build-hap.ps1`）。
- Rust 1.100.1 已装在工作区 `.toolchain/`（2026-12-16，用户批准；不改系统 PATH）。`browser` 工具需要用户在 Chrome 点"允许远程调试"，本报告改走文档站接口与官方知识 MCP，不依赖它。
- 云真机（云调试）：免费 360 分钟/天（仅"优惠机型"），免费时每次最长 20 分钟、可延长一次到 40 分钟；超出 1 元/分钟；单机调试同一账号最多同时占 2 台；"一帧多屏"一次 2–4 台，折叠屏/平板这类大屏每种最多 1 台 [文档:agc-help-clouddebug-price-0000002255019568、agc-help-clouddebug-applyequip-multidevice-0000002578270131、agc-help-clouddebug-restriction-0000002289516741]。

---

## 条目 1　是否保留原版 Rust 后端；哪些能直接交叉编译、哪些必须重写、哪些暂不支持

### 1.1 结论
**保留原版 Rust 的业务逻辑，不保留 Tauri 运行时与桌面插件。** 理由：
- 上游 Rust 共 53 个源文件、约 2.9 万行（不含 vendor）；**真正与 Tauri 绑定的只是命令宏、`AppHandle`/`State` 取路径与事件**（行号见 `docs/audit/rust-deps.md` §6）。加密、检索、备份、同步辅助是纯逻辑 [审计:rust-modules.md §7]。
- 其中有**必须与桌面版字节兼容**的部分（自托管同步的 XChaCha20-Poly1305 packed 格式、UUIDv5 对象 ID、NFC 路径规范化、f64 小端向量 BLOB；见条目 5）。用同一份 Rust 代码，比在 TS/ArkTS 里重写再逐字对齐风险小。
- 纯逻辑 crate 能在开发机上 `cargo test`（不需要设备），这是可测试性上的决定性优势。

### 1.2 目标 triple
Rust 官方对 OpenHarmony 的目标：`aarch64-unknown-linux-ohos`、`armv7-unknown-linux-ohos`、`x86_64-unknown-linux-ohos` 为 **Tier 2（含 host tools）**，`loongarch64-unknown-linux-ohos` 为 Tier 3；需要用 OpenHarmony SDK 的 clang 包装成链接器，文档写明 cargo 目标"需要 ohos-openssl" [外部:https://doc.rust-lang.org/rustc/platform-support/openharmony.html]。

| triple | 用途 | 决定 |
|---|---|---|
| `aarch64-unknown-linux-ohos` | 真机主力。云测试"设计约束"要求"应用需要支持 64 位 so 文件" [文档:agc-help-cloudtest-compatibilitytest-0000002289534101] | **必须** |
| `x86_64-unknown-linux-ohos` | 仅模拟器；用户已决定不用模拟器 | 不做 |
| `armv7-unknown-linux-ohos` | 32 位（CMake 文档里对应 `armeabi-v7a` [文档:build-with-ndk-cmake]） | 不做 |

关键事实：**ohos 的 `target_os` 是 `linux`、`target_env` 是 `ohos`** [审计:rust-crates.md 头部，依据 rustc_target 的 base/linux_ohos.rs]。所以上游 `Cargo.toml` 里所有写成 `cfg(not(any(target_os="android", target_os="ios")))` 或 `cfg(target_os="linux")` 的"桌面"依赖段，在 ohos 上**会被打开**：被误开的依赖有 16 个，包括 portable-pty、xcap、trash、machine-uid、updater、global-shortcut；`lib.rs`/`device.rs`/`self_hosted_files.rs`/`system_trash.rs` 里同类 `#[cfg]` 也走桌面分支 [审计:rust-crates.md 小结、rust-deps.md §2]。因此必须改造 Cargo 与 cfg（见 1.5）。

### 1.3 逐个依赖的判定（摘要；74 条依赖声明逐行依据见 `docs/audit/rust-crates.md`）

> **V-02 实编结果（2026-12-16）**：下表"可直接交叉编译"与"需补丁"两类里与 tauri 无关的 31 个直接依赖，已在 `core-v02/` 一起编到 `aarch64-unknown-linux-ohos` 并链接成 so（只依赖 `libc.so`）。源码阅读的一处判断被推翻：`reqwest_dav 0.2.1` 默认特性是 `reqwest/default`，会拉入 native-tls → openssl-sys 并**构建失败**；上游 Rust 未调用它，核心里删除或关默认特性。详见 `docs/VERIFICATION-RESULTS.md` V-02。

| 判定 | 数量 | 代表 crate 与依据（源码阅读；V-02 已实编覆盖前两类的非 tauri 依赖） |
|---|---|---|
| 可直接交叉编译 | 35 | 纯 Rust：serde 系、sha2/hkdf/argon2/chacha20poly1305/x25519-dalek、rayon、fuzzy-matcher、zip（flate2 → zlib-rs，无 C）、anydoc 整个依赖闭包（无 `*-sys`、无平台分支 build.rs）、reqwest-websocket、tokio（mio/socket2/libc 均含 ohos 分支）。需 SDK clang 编 C/汇编：**ring 0.17.14**（build.rs 把 `linux` 归入汇编目标，ohos 命中；用预生成汇编，不需 perl/nasm）、**sqlx → libsqlite3-sys 0.30.1 bundled**（cc 1.2.29 已识别 `*-unknown-linux-ohos`）、freetype-sys/font-kit 0.14.3 含 ohos 分支 |
| 需补丁/改配置 | 9 | reqwest：没关 `default-features`，native-tls → openssl-sys 也被编入，ohos 需 `OPENSSL_DIR` 或 vendored（openssl-src 300.5.1 已认 ohos，但构建需宿主 perl/make）→ **改成只用 rustls+ring**；tauri-plugin-store/fs/sql/http/os/shell（随 Tauri 方案）；machine-uid（读 `/etc/machine-id`）→ 走移动端设备 ID 分支，且不放临时目录 |
| 必须替换/重写 | 5 | keyring（linux 段 → dbus-secret-service → libdbus）；tauri-plugin-dialog（rfd → gtk/ashpd）；notification（notify-rust → D-Bus）；opener（zbus/xdg-open）；clipboard-manager（arboard → x11rb/wayland）。运行期都假设桌面服务存在，鸿蒙没有 |
| 暂时无法支持 | 2（同一依赖两段声明） | **tauri 2.11.6 主线**：其 linux 段强拉 gtk/webkit2gtk/dbus/x11-dl；tauri、tauri-runtime-wry、wry、tao 四个 crate 源码中 "ohos" 零命中 [审计:rust-crates.md tauri 行] |
| 不需要（桌面专属，可删） | 23 | xcap、trash、portable-pty、global-shortcut、updater、window-state、single-instance、deep-link、autostart、windows/winreg/webview2-com、objc2-* 等 |

### 1.4 按模块的去向（53 个源文件；全表见 `docs/audit/rust-modules.md`）

| 去向 | 模块（上游 `src-tauri/src/`） | 说明 |
|---|---|---|
| **保留为跨平台 Rust 核心**（摘掉 `#[tauri::command]` 与 `AppHandle`/`State`） | `self_hosted_crypto.rs`（288 行）、`self_hosted_files.rs`（920，原子写/日志/ID/路径）、`fuzzy_search.rs`、`article_search.rs`+`sparse_skim.rs`、`bm25_index.rs`、`vector_search.rs`（含 f64 BLOB 编解码与余弦）、`backup.rs`、`backup_manager.rs`（`.ngbackup`）、`database_recovery.rs`、`notion_import.rs`、`document_parser.rs`、`skills.rs`（包校验/解包）、`cloud_folder_sync.rs`（路径与原子写）、`ai.rs`（SSE 解码/请求构造/取消）、`remote_skills.rs` | 这些文件的 `tauri::` 引用只在命令宏与取路径处（行号见 rust-modules.md §7 表） |
| **需要适配** | `initial_setup.rs`（路径解析）、`record_transaction.rs`（绑 `tauri_plugin_sql::DbInstances`，改传 `SqlitePool`）、`self_hosted_security.rs`（`any(windows,linux)` 的 keyring 分支换 ArkTS 安全存储）、`device.rs`、`fonts.rs`、`system_trash.rs`、`plugins.rs`（7424 行，`AppHandle` 53 处、`State` 17 处，最重的拆分对象） | 保留逻辑、换掉平台边界 |
| **用 ArkTS/TS 重写** | 对话框、通知、打开链接、剪贴板（官方 Tauri 插件）；`mobile_system_bars.rs`/`statusbar.rs`；OCR 提供者（`ocr_packages.rs` 新增 ohos 提供者）；`printing.rs`；`system_permissions.rs`；`android_*`/`ios_*`/`apple_sync_credentials.rs`/`record_file.rs` 的鸿蒙等价物；内嵌浏览器 `browser.rs`（若做，用 ArkWeb 第二实例） | 平台 API 实现前必须先取官方文档依据（AGENTS.md） |
| **暂时无法支持/不做** | `screenshot*.rs`、`tray.rs`、`quick_record.rs`、`window.rs`、`app_setup.rs`、`local_mcp.rs`、`web_clipper.rs`、`plugin_terminal.rs`、`skill_runtime.rs`、`mcp.rs`/`mcp_runtime.rs`（子进程）、`windows_installer.rs`、`storefront.rs`、`analytics.rs`（指向上游服务器，不带入） | 上游移动入口 `lib.rs` 本身就不含其中大部分；鸿蒙只有"应用自带 Native 子进程，且随父进程退出" [文档:capi-nativechildprocess-development-guideline]，没有通用外部程序执行，所以 Skills 脚本（Python/Node）无法支持 |

### 1.5 必须做的 Rust 工程改造
1. **Cargo 门控改成 feature**，而不是堆 cfg：`desktop` 特性把 xcap/portable-pty/trash/updater/global-shortcut/machine-uid 等设为 `optional = true`；不要依赖 `not(any(android,ios))` 排除（它对 ohos 为真）[审计:rust-modules.md §7 末尾]。
2. **拆 crate**：`notegen-crypto`、`notegen-search`、`notegen-backup`、`notegen-sync`、`notegen-ai-client`、`notegen-plugin-host`、`notegen-mcp-proto`；`notegen-tauri-glue`（桌面）与 `notegen-ohos-glue`（鸿蒙 C ABI）是两个薄胶水 [审计:rust-modules.md §7 表]。
3. **TLS 只留 rustls + ring**：`reqwest` 与 `reqwest_dav` 都要 `default-features = false`（V-02 实测，否则 openssl-sys 构建失败）。根证书：reqwest 0.12 的 `rustls-tls` 即 `rustls-tls-webpki-roots`，用**内置 Mozilla 根证书**，不读系统信任库（V-02，crate 特性表）。用户自建 WebDAV/S3 的自签证书因此不会被信任，需要时另加"用户导入证书"。
4. **线程与句柄预算**：云测试稳定性标准要求线程数 < 512、打开文件句柄 < 1024 [文档:agc-help-cloudtest-stabilitytest-0000002254933876]，tokio/rayon 线程池必须设上限。
5. **Windows 主机交叉编译**：rustc book 示例是 Linux 上的 shell 包装脚本；Windows 下用 `.cmd` 包装 SDK 的 `clang.exe` 并设 `CC_aarch64_unknown_linux_ohos`/`CARGO_TARGET_AARCH64_UNKNOWN_LINUX_OHOS_LINKER` **已实测可行（V-01）**，脚本 `tools/rust-ohos-env.ps1`、`tools/ohos-cc/`。华为 NDK 文档讲的是 C/C++ 的 CMake 路径 [文档:ndk-development-overview、build-with-ndk-cmake]，没有 Rust 构建条目〔MCP 复核 C1〕。
6. **打进 HAP 的方式**〔MCP 复核 C2〕：官方「在NDK工程中使用预构建库」要求 so 由 NDK 编译工具链生成、依赖也一并导入、且**设置 SONAME** [文档:build-with-ndk-prebuilts]。因此 Rust 出 **staticlib**，由模块 `CMakeLists.txt`（NDK 工具链）与 N-API 薄壳一起链成 `libentry.so`，SONAME 由 CMake 自动设；不直接把 Rust cdylib 当预构建 so 放进 `libs/`（V-01 的 cdylib 没有 SONAME）。rustc 生成的目标代码经 NDK 链接后是否满足"须由 NDK 工具链编译生成"，文档没写到这一层 → `未验证`，V-03 真机确认。
7. **HAP 内 so 存储**〔MCP 复核 C10〕：`compressNativeLibs` 打包 HAP 时缺省 false（不压缩），HarmonyOS 7.0+ 免解压直接加载；应用市场对上架包再压缩 [文档:module-configuration-file、bpta-decrease-pakage-size]。所以 HAP 增量 ≈ so 原始大小，下载增量 ≈ so 压缩后大小（实测见 V-02）。

---

## 条目 2　采用 Tauri OHOS 分支，还是自建 ArkTS + ArkWeb + N-API 宿主

### 2.1 Tauri OHOS 分支的真实状态（2026-12-16 用 `gh` 读取；原始输出 `docs/audit/_tauri-ohos.txt`、`_tauri-ohos2.txt`）

| 项 | 事实 |
|---|---|
| 是否存在 | 存在。`tauri-apps/tauri` 分支 `feat/open-harmony`，最后提交 2026-07-30（"fix merge conflicts"，作者 Tony），相对 `dev`：领先 40 提交、**落后 440 提交** |
| wry | `tauri-apps/wry` 的 PR #1607（作者 richerfu）于 2026-06-08 **合入分支 `feat/open-harmony`，不是主线**；新增 `src/ohos/mod.rs`（279 行）等 8 个文件 |
| tao | `tauri-apps/tao` 有分支 `feat/open-harmony`；面向 dev 的 PR #1114 在 2025-08-11 **被关闭未合并** |
| 官方态度 | 维护者 FabianLars 在 issue #16694（2026-12-01）回复："No ETA at all，我们首先要恢复这个分支上的工作（也没有 ETA）……请准备好等一段时间" |
| 活跃度 | 2026-09 至 12 月仍有面向 dev 的 ohos PR 开着：#16804（2026-12-14）、#16217、#16185、#16161、#16151、#16206、#16171；另一路全量 OHOS 支持 #16764（kk580kk）2026-12-09 **被关闭未合并** |
| 示例工程 | `richerfu/tauri-demo`（50 星，最后推送 2026-11-22）；`Islatri/tauri-ohos-test`（MIT，最后推送 2026-07-28；API 测试板覆盖 runtime/app/path/fs/event/webview/window） |
| 依赖链 | 需 `cargo install tauri-cli --git … --branch feat/open-harmony` 与 `cargo install ohrs`；运行时依赖 `harmony-contrib/openharmony-ability`（**固定到提交 295a276a**，因该仓库主线已移除 `webview` feature）、`napi-ohos`；构建说明以 macOS 为例（`OHOS_HOME=…/darwin`），**Windows 主机支持未验证** |
| API 版本 | 示例模板 `build-profile.json5` 写 `"compatibleSdkVersion": "5.0.0(12)"`（HarmonyOS 5.0 / API 12 写法）；`module.json5` 的 deviceTypes 含 phone、tablet、2in1、tv、car。**没有发现对 API 26.0.0 / HarmonyOS 7 的验证记录** |
| 与 NoteGen 的版本关系 | NoteGen 锁 `tauri =2.11.6`，另有 4 个 tauri 插件 `=` 精确锁；分支基于 2026-07 的 dev（tao 0.36、wry 0.56）。**版本不一致，整棵依赖树要重新对齐** |

### 2.2 两条路对比

| 维度 | A. Tauri OHOS 分支 | B. 自建宿主（ArkTS + ArkWeb + N-API + Rust 核心） |
|---|---|---|
| 技术风险 | 高：依赖未合并的 4 个 fork（tauri/wry/tao/openharmony-ability）+ 社区 napi 与 `ohrs` 工具；固定在某个提交；API 12 模板；落后 440 提交；Windows 主机未验证；**ArkWeb 的细粒度能力（JS 代理的 URL 白名单、`onInterceptRequest`、`onLoadIntercept`、窗口/软键盘事件）能否经 wry 暴露给我们，未验证** | 中：ArkWeb、N-API 有官方文档（条目 3、6、9 引用）；风险集中在 Rust→ohos 的构建封装（V-01~V-03）和自己要写的桥 |
| 能省的工作 | `plugin:fs/store/sql/http/path/os` 命令实现可借（但 dialog/notification/opener/clipboard/keyring 仍要替换，见条目 1）；`invoke` IPC 不用自己写 | 要自己写 `__TAURI_INTERNALS__` 兼容层（原型 `harmony/shim/tauri-shim.js` 已有，**其 ArkTS 细节尚有未核实项**）和约 150 个命令的路由 |
| 维护成本 | 跟 Tauri 主线分叉：每次升级要对齐 tauri/wry/tao 三个分支；维护者一旦停更，我们成了分支维护者 | 只依赖 HarmonyOS 官方 API（SemVer 26.x）+ 自己的核心 crate；跟 NoteGen 上游的成本是"前端补丁 + Rust 核心增量同步" |
| 渐进 ArkUI 原生化 | 模板有 ArkTS `EntryAbility`，但页面/窗口由 Rust 运行时驱动，ArkUI 与 Rust 之间的通道要自己搭 | 宿主本来就是 ArkTS，ArkUI 页面与 ArkWeb 平级 |
| 三端 | 模板声明 phone/tablet/2in1，**实机未验证** | 同样要验证；窗口/分屏/自由窗口 API 有官方文档 [文档:window-mode-overview、freeform-window-overview] |
| 上架 | 取决于产物，同 B | 审核 3.5 条要求有实质原生功能（见条目 7 与 `docs/PLAN.md` §6.2） |
| 失败退路 | 回到 B，已投入作废 | 无需退路 |

### 2.3 决策
- **主线选 B。** 判据：A 的长期风险（无 ETA、分叉、版本漂移）直接落到我们头上；A 能省的 `plugin:*`（fs/store/sql/http）工作量不大，而且正是我们要让 Rust 核心统一写入权威的地方（条目 4）。
- **A 作 2 天限时对照（V-19）**：只回答"用上游分支 + NoteGen 前端能否在 API 26.0.0 真机跑起来、三端形态如何"，作 B 的参照与应急后手；**不进主工程依赖**。
- 触发改选 A 的条件：V-01~V-03 全部失败（Rust 无法封装进 HAP）且 V-19 成功。

---

## 条目 3　前端资源随 HAP 本地打包，基础笔记功能完全离线

### 3.1 方案
- 前端产物 = `pnpm build` 的 Next 静态导出：816 个文件、34.3 MB（页面如 `core/main.html`，另有 60 个 RSC 载荷 `*.txt`，无动态路由、无 API 路由）[审计:feature-modules.md §1.4]。放入 `resources/rawfile/web/`；**单个 HAP 在手机/平板/PC 上 ≤ 4 GB** [文档:agc-help-release-app-prepare]，不构成约束。
- 加载：Next 导出用根路径 `/_next/...`，与 `resource://rawfile/...` 的页面基址不兼容。官方给出两条路径：`onInterceptRequest` 返回自定义响应 [文档:web-resource-interception-request-mgmt]；`SchemeHandler`（可拿 POST 数据；**自定义 scheme 必须在 Web 内核初始化前注册**，否则失败）[文档:web-scheme-handler]。自定义响应里的 JS 可加 `ResponseDataID` 响应头让内核生成 CodeCache（响应数据长度需 ≥ 1024 字节）[文档:web-resource-interception-request-mgmt]。
- 推荐：`https://appassets.local/`（站点不联网，仅作 origin）+ `onInterceptRequest` 起步；需要读 POST 数据时切 `SchemeHandler`。`setWebSchemeHandler('https', handler)` 也能拦截 https [文档:web-scheme-handler]〔MCP 复核 C11〕，所以不必为此另起自定义 scheme（自定义 scheme 才需 `customizeSchemes` 在内核初始化前注册）。在该 origin 下能否运行 module Worker/WASM/`crypto.subtle`/`getUserMedia`：**官方文档未写，未验证（V-05/V-06）**。

### 3.2 上游的联网点（`tools/audit/scan-out-hosts.mjs` 扫导出产物 + 读源码；明细 `docs/audit/out-hosts.md`）
扫到 81 个外部主机名，绝大多数是文案、文档链接或默认示例值（出现 ≠ 请求）。会影响"基础笔记离线可用"的，读源码确认如下：

| 联网点 | 位置 | 处理 |
|---|---|---|
| 启动统计 | `src/lib/event-report.ts:101-129` → `invoke('track_analytics_event')` → Rust `analytics.rs` 指向 `analytics.notegen.top`（硬编码 key，L5-6） | **删除**：垫片对该命令返回成功空值；上游统计端点不应带进新品牌应用（隐私政策一致性） |
| 配置中心 | `src/lib/config-center/client.ts:11-12` 拉取 `download.notegen.top/config/v1/*` | 离线要静默跳过；调用方失败是否阻塞启动**未读，待核** → 由 V-05 的"零联网"断言覆盖 |
| 更新清单 | `src/stores/update.ts:8`（`MOBILE_UPDATE_MANIFEST_URL`） | 改为"跳转应用市场"，禁用自检 |
| 设置页图标 | `src/app/core/setting/config.tsx:225-245`、`ai/default-models.tsx:34-35` 使用 `s2.loli.net` 图床 URL | 离线时图标缺失但不影响功能；把 PNG 放进 `public/` 并改路径（补丁） |
| `fonts.googleapis.com` / `use.typekit.net` | 只在 Next 内部字体优化判断字符串里（`_next/static/chunks/f894588f13a0daa8.js` 实读），源码没有 `next/font` | 无需处理 |

### 3.3 验收（V-05）
飞行模式 + 清空数据后冷启动 → 首页渲染 → 新建笔记、编辑、保存、重启后仍在、搜索、备份导出全部成功；`onInterceptRequest` 里把**所有非本地 origin 的请求记日志**，断言为 0。AI 对话等需要网络的功能不在此断言内，但"失败要优雅"也要测。

---

## 条目 4　核心数据可靠持久化，不能只靠 localStorage / IndexedDB

### 4.1 数据分级与存放

| 数据 | 存放 | 写入权威 | 原子性要求 |
|---|---|---|---|
| 笔记 Markdown 与附件 | 应用沙箱 `filesDir` 下工作区（默认 `<appData>/article`，上游 `workspace.ts:44-47`） | Rust 核心（`fs` 命令） | 临时文件 → `fsync` → `rename` 覆盖 |
| `note.db`、`bm25.db` | 同一目录（**config 与 data 目录必须指向同处**，见 4.3） | Rust 核心内嵌 SQLite | SQLite 事务 + WAL（见 4.4） |
| `store.json` 等键值文件（20 个文件、293 个键） | 同目录 | Rust 核心 | 上游 plugin-store 是"截断重写、无 fsync、无临时文件"（`store.rs`，[审计:data-and-sync.md §0-5]），我们改**原子写**，文件格式不变 |
| 同步凭据、令牌、AI Key | 系统安全存储：Asset Store Kit（官方定位为密码、Token 等短敏感数据，AES256-GCM，在可信执行环境里加解密 [文档:asset-store-kit-overview]〔MCP 复核 C8〕） | ArkTS | — |
| `localStorage`（语言、侧栏等 UI 偏好） | ArkWeb Local Storage：保存在应用目录 [文档:web-cookie-and-data-storage-mgmt 第 117 行]，需 `domStorageAccess(true)` | Web | 可丢失，不得放业务数据 |

### 4.2 `localStorage`/`indexedDB` 现状
审计：无 `indexedDB`，60 处浏览器存储用法；只有两处是业务数据：`quick-record-draft`（未保存草稿与去重状态）、`canvas-custom-components`（用户自建画布组件）[审计:data-and-sync.md §B4]。处理：补丁改存宿主键值；垫片层兜底——这两个键在 `pagehide`/`visibilitychange` 时镜像到宿主，防止 WebView 数据被清理。平板/PC 不持久化 session cookie [文档:web-cookie-and-data-storage-mgmt 第 57 行]，不能依赖 cookie。

### 4.3 必须先解决的上游自相矛盾：数据库位置
`tauri-plugin-sql` 把 `sqlite:note.db` 解析到 `app_config_dir()`；而 Rust 的 `self_hosted_*` 与备份代码写死 `app_data_dir()/note.db`（`self_hosted_files.rs:103-105,220-222,…`、`backup_manager.rs:390,425`）。Windows/macOS 上两目录相同所以没暴露 [审计:data-and-sync.md §0-2]。**鸿蒙端让 AppConfig 与 AppData 指向同一目录**（映射表在宿主一处定义），启动自检：发现两处各有一份库就拒绝启动并提示。

### 4.4 SQLite 引擎选择

| 方案 | 优点 | 风险 |
|---|---|---|
| **S1：Rust 核心内嵌 bundled SQLite**（libsqlite3-sys 0.30.1，与桌面同族） | 同引擎同版本同编译选项，JSON1、触发器、`INSTEAD OF`、`VACUUM INTO`、WAL 与桌面一致；可在开发机单测；Rust 侧 `record_transaction`/`bm25_index`/`vector_search` 本来就用它 | 依赖 V-01/V-02 先能交叉编译；文件系统上 WAL/`fsync` 语义要设备验证（V-10） |
| S2：系统 `@ohos.data.relationalStore` | 官方 API；系统默认 WAL + FULL 落盘 [文档:data-persistence-by-rdb-store 第 21 行]；有 `getRdbStore` 升降级版本机制 | 文档只确认支持"事务、索引、视图、触发器、外键、参数化查询"（第 17 行），**JSON1 函数与 `INSTEAD OF` 触发器未写 → 未验证**；而上游 SQL 大量依赖这两项（`json_each` 116 处、`json_extract` 106 处 [审计:data-and-sync.md §B1.3]）；SQLite 版本不可控；Rust 命令也要走它，跨语言往返多 |

**结论：S1 为主，S2 只作 V-09 对照与退路。** 无论哪个，**建库/迁移继续由上游 TS 代码执行**（`src/db/index.ts:142-189` 启动序列），原生侧不另写 DDL——上游没有 schema 版本号，迁移 = 每次启动重放"幂等 DDL + try/catch ALTER + 重建触发器"，触发器文本本身就是迁移的一部分 [审计:data-and-sync.md §B1.4]。

### 4.5 崩溃安全规则（核心契约，V-10 验证）
1. 整文件替换一律 `tmp → fsync → rename`；目录 `fsync` 的语义待设备验证。
2. 数据库只经核心的连接池；`PRAGMA foreign_keys=ON`（sqlx 默认；`self_hosted_*` 表的级联删除依赖它）。
3. 同步日志沿用上游 `self_hosted_files.rs` 的 journal/恢复（`:75-190,651-735`），启动时执行 recover。
4. 备份/还原沿用 `.ngbackup`（`backup_manager.rs`）；还原先校验文件头 `SQLite format 3\0` 与 `quick_check`。
5. 业务数据不放 `tempDir`/`cacheDir`（会被系统清理 [文档:app-sandbox-directory 第 80、86 行]）；推荐 EL2 目录（第 41 行）；路径一律从 `Context` 取，禁止手拼四级目录之前的路径（第 29 行）。
6. `store.json` 与 `.ngbackup` 含明文 token/apiKey（`backup_manager.rs:207-262`）。鸿蒙端默认把密钥移入系统安全存储，备份按上游 `excludeSensitiveConfig` 规则脱敏，作为**相对上游的安全增强**（兼容性影响待 V-11 评估）。

---

## 条目 5　保留 Markdown 格式、数据库兼容性、同步协议，与官方桌面版互通

### 5.1 位置索引（源码路径；字段与行号明细见 `docs/audit/data-and-sync.md`）

| 对象 | 位置 | 要点 |
|---|---|---|
| 数据库 schema | `src/db/*.ts`（20 个文件；`index.ts:30-96` 建 `marks`/`record_tag_metadata`，`tags.ts:40`，`chats.ts:75`，`conversations.ts:51`，`canvases.ts:121`，`memories.ts:181`，`vector.ts:46`，`knowledge.ts:65`，`wiki.ts:17-32`，`self-hosted-sync.ts:8-239`）；`src/lib/bm25-disk.ts:13-52`（bm25.db） | 抽取结果 `docs/audit/schema.sql`（145 条语句）、`schema-summary.md`（54 张表）；脚本 `tools/audit/extract-schema.mjs` |
| 数据库打开 | `src/db/index.ts:24`（`sqlite:note.db`）、`src/lib/bm25-disk.ts:10`（`sqlite:bm25.db`）；Rust：`lib.rs:126`、`record_transaction.rs:46`、`bm25_index.rs:25` | 位置不一致问题见条目 4.3 |
| 工作区与文件布局 | `src/lib/workspace.ts:44-103`（默认 `AppData/article`，可设任意绝对路径）、`store.json.workspacePath`；`.data/*`、`.notegen/sync-v1/`、附件目录 | 目录树是**推导自代码，未实机对照**（`data-and-sync.md §B2.2`）；`.ngbackup` 格式 §B2.6 |
| 键值 | `Store.load('store.json')` 出现在 190 个文件；另有 `app-lock.json`、`self-hosted-sync-ui.json` 等 | 键清单 `docs/audit/store-keys.md`（293 键；归属为启发式，有少量误报） |
| 文件型同步（GitHub/Gitee/GitLab/Gitea/S3/WebDAV/云盘） | `src/lib/sync/`（`sync-manager.ts`、`auto-sync.ts:313-`、`github.ts:237,253,359`、`s3.ts:62-257`、`webdav.ts:434-490`、`cloud-folder.ts:67-70`）；`.data/*` 格式：`auto-data-sync-queue.ts:1923-1940`（`meta.json schemaVersion:3`）、`conversation-sync.ts:32-122`、`canvas-sync.ts:14-48`、`rag-sync.ts:19-22,166-209` | 同步元数据全在本地 store（`syncedFileShas`，键 `JSON.stringify([workspaceKey, provider, repo, path])`，`sync-context.ts:38-46`） |
| 自托管同步 | `src/lib/self-hosted-sync/`（`protocol.ts` 版本 1、`client.ts:215-526` 端点、`crypto.ts:14` AAD、`blob.ts:57-194`、`outbox.ts:480-660`、`runtime.ts:697-749` WebSocket）；Rust `self_hosted_crypto.rs`（XChaCha20-Poly1305、Base64URL 无填充、`packed = nonce‖ciphertext‖tag`）、`self_hosted_files.rs:24-64`（UUIDv5 对象 ID、NFC 路径、大小写折叠） | **服务端与完整 OpenAPI 不在仓库**（`generated/openapi.ts` 为占位），协议只能由 `protocol.ts`/`client.ts` 反推 |
| Yjs | `package.json` 固定 `yjs 13.6.31`；根类型名 `markdown / markdown-v2 / markdown-v3 / markdown-v3-meta / nodes / edges / metadata`（`switch-document.ts:32-50`） | 信封 `{format:'yjs-v1', update: Base64URL}` |

### 5.2 互通策略（按"谁保证字节一致"分层）
1. **同步协议本身（HTTP 请求、冲突、增量）在前端 TS 里**，鸿蒙端原样运行，只需宿主提供 HTTP；协议兼容"由构造保证"。
2. **会产生字节的 Rust 命令**（`self_hosted_encrypt/decrypt*`、`…sha256`、`…import_object_id`、`…structured_object_id`、`…portable_path`、`…atomic_write` 等）使用**同一份 Rust 源码**，用桌面生成的向量做 `cargo test`，在开发机和设备上各跑一遍（V-04/V-11）。
3. **数据库**：同一份 TS 建库代码 + 同族 SQLite（条目 4.4）；还原桌面备份到鸿蒙、反向导出，用黄金样本比对 `sqlite_master`、行数据、触发器文本（V-09/V-11）。
4. **路径规范化**：Rust `to_lowercase`（完整 Unicode）与 JS `toLowerCase` 边角不同（`self_hosted_files.rs:24-31`），列入测试向量。
5. **已知互通风险**（逐条来自审计）：note.db 位置不一致；无 schema 版本号（桌面库还原到旧版鸿蒙时行为未知）；向量 BLOB 与旧 JSON 文本并存（按行判断存储类，`vector_search.rs:9-15`）；`syncedFileShas` 的 `workspaceKey` 因工作区路径不同而不同（从桌面备份还原 `store.json` 会让所有文件被判为"远端更新"）；服务端 `passphrase/recovery/device` 三种密钥信封线格式客户端未体现，**未验证**；managed 模式下工作区密钥以明文上传服务端（`profile.ts:213-232`）——上游设计，非我们引入。
6. **黄金样本**：`data-and-sync.md §B6` 的 G1–G8（数据库、`.data/*`、`.ngbackup`、自托管加解密向量、对象 ID、路径规范化……）；需要用户在桌面版上做一次导出来生成（V-11）。

---

## 条目 6　三层解耦与接口边界（为 ArkUI 渐进原生化留空间）

### 6.1 分层图

```
┌──────────────────────────────────────────────────────────────────────────┐
│ L3 展示层                                                                 │
│   L3a ArkWeb：NoteGen 原版前端（Next 静态导出）+ ≤N 处补丁 + JS 垫片      │
│   L3b ArkUI ：原生壳与逐步原生化的页面（导航/文件树/记录流/设置入口…）    │
└───────▲──────────────────────────────────────────▲───────────────────────┘
        │ ① Web 契约                                │ ② UI 契约
        │   window.__TAURI_INTERNALS__.invoke       │   HostPorts（ArkTS 接口）
        │   + 事件；白名单；来源校验                 │   同一个 CommandRouter 的另一类调用方
┌───────┴──────────────────────────────────────────┴───────────────────────┐
│ L2 宿主适配层（ArkTS）                                                    │
│   CommandRouter（白名单·参数校验·审计）                                   │
│   平台服务：Picker/分享/通知/剪贴板/权限/窗口与软键盘/安全存储/网络/打印/OCR/语音 │
│   NativeBridge（N-API 调用封装、事件回调泵）                              │
└───────▲──────────────────────────────────────────────────────────────────┘
        │ ③ 核心契约：C ABI（JSON + 二进制），N-API 薄壳（C++）
┌───────┴──────────────────────────────────────────────────────────────────┐
│ L1 业务核心（Rust，notegen-core，无 tauri 依赖）                          │
│   db（SQLite 唯一写入口）·kv（原子写 store）·fs（日志/原子写/路径规范）   │
│   search（模糊/BM25/向量）·crypto·backup·ai-client·sync-helpers           │
│   HostServices trait：路径、安全存储、时钟、日志（由 L2 注入）            │
└──────────────────────────────────────────────────────────────────────────┘
```

### 6.2 接口边界

**① Web 契约（L3a ↔ L2）**
- 形式：页面里存在 `window.__TAURI_INTERNALS__ = { invoke, transformCallback, unregisterCallback, convertFileSrc, metadata }` 与 `window.__TAURI_OS_PLUGIN_INTERNALS__`。依据：`node_modules/@tauri-apps/api/core.js` 第 201–202 行 `invoke` 仅转发到该对象，各插件的 JS 只是 `invoke('plugin:xxx|…')` [审计:feature-modules.md §1.1]。373 个用到 Tauri 的前端文件因此**不需要改**。
- 命令名沿用上游（`plugin:fs|read_file`、`ai_chat_completion_stream`…）；**新增能力放 `ohos:` 命名空间**，不污染上游命名。
- 传输：JS→原生用 `javaScriptProxy`（同步方法可返回 Promise；参数/返回值支持 string/number/boolean、Dictionary/Array（≤10 层、每层 ≤1 万项），**不含 ArrayBuffer**；`permission` 白名单见条目 9）[文档:web-in-page-app-function-invoking、arkts-apis-webview-webviewcontroller]；二进制与流式用 `createWebMessagePorts`，消息类型仅 string 与 ArrayBuffer（对象需 JSON 字符串化）[文档:web-app-page-data-channel]。
- **`asyncMethodList` 不能用于 `invoke`**〔MCP 复核 C3〕：文档写明异步方法"无法返回值，且任务执行的顺序无法保证" [文档:arkts-apis-webview-webviewcontroller]。原型 `harmony/entry/src/main/ets/pages/Index.ets` 把 `call` 放进 `asyncMethodList`、而垫片期待它返回 Promise，与文档不符；定稿把 `call` 放进 `methodList`，返回 Promise。异步方法只适合"发出即忘"的通知类调用。
- 事件 host→web：`runJavaScript` 调 `window.__OHOS__.emit(event, payload)`，或经 MessagePort。

**② UI 契约（L3b ↔ L2）**：ArkUI 页面直接调用 `HostPorts`（TypeScript 接口，ArkTS 实现），与 Web 走**同一个 CommandRouter**，白名单、校验、审计只有一份。数据形状见条目 7.2。

**③ 核心契约（L2 ↔ L1）**
```
ng_init(const char* paths_json, host_vtable*)                       // 路径/安全存储/日志回调
ng_invoke(const char* cmd, const uint8_t* args_json, size_t,
          const uint8_t* bin, size_t, ng_callback cb, void* ud)     // 异步，回调带 {json, bin}
ng_cancel(uint64_t request_id)
ng_set_event_callback(ng_event_cb cb, void* ud)                     // 核心→宿主事件（流式 chunk、db-changed…）
```
- N-API 侧只做"字符串/ArrayBuffer ↔ C ABI"搬运，不含业务。依据：官方 Node-API 约束——引擎实例与 `napi_env` 绑定线程，**对象不能跨线程**；往 JS 线程投递应使用 `napi_threadsafe_function` 系列，不推荐 `uv_queue_work` [文档:use-napi-process 第 173–177 行、napi-guidelines 第 70–86、114 行]。因此核心要自带线程池，结果经 threadsafe function 回到 JS 线程。
- 选 C++ 薄壳 + Rust `extern "C"`，而不是社区 `napi-ohos` crate：减少第三方供应链；官方 NDK 文档讲的就是 C/C++ 注册模块 [文档:use-napi-process、ndk-development-overview]。`napi-ohos` 成熟度 `未验证`。

### 6.3 规则（防止层间渗漏）
1. L1 不得 `use tauri`，不得读环境变量/当前目录；平台依赖一律经 `HostServices` 注入。
2. L2 之外的代码不得直接调用 HarmonyOS API。
3. L3b 不得绕过 CommandRouter 访问文件或数据库。
4. 状态单一来源：SQLite 与工作区文件；Web 与 ArkUI 都是订阅者。核心在写语句成功后发 `db-changed {db, tables}` 粗粒度事件（上游 TS 经 plugin-sql 直接写库，变更感知只能由核心解析 SQL 文本得出表名）。shortcut：先做表级通知，需要行级再升级。

---

## 条目 7　仅保留 Tiptap 编辑器、画布等复杂组件在 ArkWeb，其余逐步 ArkUI 的可行性

### 7.1 结论：可行，收益集中在少数几处；编辑区与画布**永不原生化**
依据（读代码）：
- **Tiptap**：`tiptap-editor.tsx` 单文件 8507 行，自写扩展（数学、mermaid、wiki 元数据、提示块、标题折叠、斜杠命令、块拖拽、Yjs 协作光标）全部依赖 `contenteditable` 与 ProseMirror 的选区/事务；移动端 `use-mobile-caret.ts` 用 `visualViewport` 与 `getSelection` 在输入法组合态里测光标 [审计:feature-modules.md M01]。重写等于重写一个编辑器。
- **CodeMirror 6 源码模式、画布**（`canvas-editor.tsx` 3110 行：`@xyflow/react`、`elkjs`、Pointer Events 笔迹 + `perfect-freehand`、`html-to-image` 导出）同理 [M03、M14]。
- **手机界面本来就是桌面组件的薄壳**：69 个移动端文件里 38 个直接 import `@/app/core/…`，`app/mobile/chat/page.tsx` 全文 18 行 [审计:feature-modules.md §1.3]。把 Web 侧某组件原生化，一份工作同时服务三端。

### 7.2 可原生化清单与收益排序（依据见 `docs/audit/feature-modules.md` §5）

| 序 | 模块 | 原生化形态 | 为什么值得 | 数据接口（形状草案） |
|---|---|---|---|---|
| 1 | 导航壳：底部 Dock、页面栈、返回手势（`mobile/layout.tsx`、`app-footbar.tsx`；后者用 `touchstart/touchend` 自写左右滑，阈值 72px） | ArkUI `Navigation` 分栏模式（单栏/分栏/自适应）[文档:arkts-navigation-split-mode] | 系统返回键/手势要原生处理；平板分栏是官方一等能力 | 路由事件 |
| 2 | 文件树 / 手机文件浏览（`file-manager.tsx` 1247 行、`custom-header.tsx` 下钻列表） | ArkUI `List` + 懒加载 | 纯列表，长列表性能、系统手势、长按菜单；手机端本就是下钻式 | `listDir(path,cursor)`、`FileNode{path,name,isDir,mtime,size}`、`fs-changed` |
| 3 | 记录流列表、标签树（`mobile-record-stream.tsx` 933 行） | ArkUI `List` | 触摸列表 + 手势密集 | `listMarks(filter,cursor)`、`MarkSummary{id,type,preview,tags,createdAt}` |
| 4 | 设置导航与分组列表 | ArkUI | 只是列表 + 跳转；表单内容先留 ArkWeb | 路由 |
| 5 | 搜索入口与结果列表 | ArkUI（后续） | 结果列表可原生；检索在核心 | `search(q,scope,cursor)` |

### 7.3 约束与风险（含官方文档依据）
- **Web 内存**：官方写"每个 Web 组件大约 200MB……建议避免一次性创建大量" [文档:web-offline-mode 第 13 行]。所以**全应用只留一个常驻 Web 实例**；"内嵌浏览器"若做是第二实例，要单独预算；PC 自由窗口每窗口一个 Web，需限制数量。
- **Web 实例复用**：离线 Web 组件可预创建并在 `NodeContainer` 间挂载/移除，用于预渲染提速 [文档:web-offline-mode]；是否适合"导航壳切页保活"`未验证`（V-14）。
- **输入法与焦点交接**：ArkUI `TextInput` 与 Web 内 `contenteditable` 之间的焦点切换、软键盘避让冲突。ArkWeb 软键盘避让有 Resize 与 Offset 两类模式，嵌套滚动场景官方建议不要用 `RESIZE_VISUAL/RESIZE_CONTENT` [文档:web-docking-softkeyboard 第 96–97、208 行]；上游手机端依赖宿主事件 `notegen:android-ime`/`notegen:ios-floating-keyboard`（`mobile-viewport.tsx`）。→ V-12。
- **返回栈集成**：Web 内部路由（`next/navigation`）与 ArkUI `Navigation` 栈要统一；系统返回键如何转发给页面 `未验证`（V-13）。
- **同层渲染**（把原生组件嵌进 Web）：有官方文档，`enableNativeEmbedMode(true)` 开启，默认关闭 [文档:web-same-layer]〔MCP 复核 C9〕；仅作备选，首版不用。
- **两套状态一致性**：只允许 ArkUI 经 CommandRouter 读写，Web 订阅 `db-changed`/`fs-changed`；否则双写与脏读（条目 6 规则 3、4）。

### 7.4 推进阶段（每阶段独立可发布）

| 阶段 | 内容 | 退出条件 |
|---|---|---|
| S0 | 全部 ArkWeb，原生只做壳（单窗口、单 Web） | V-05、V-06、V-12 通过 |
| S1 | `Navigation` 原生壳 + 系统栏/安全区/软键盘宿主化 | 三端导航与返回键验收（条目 8） |
| S2 | 文件树、记录流原生列表（数据来自核心） | 列表滚动与内存指标优于 S0 基线 |
| S3 | 设置导航原生；搜索结果原生 | — |
| S∞ | 编辑区、画布永不原生化 | — |

---

## 条目 8　手机、平板、电脑的性能与交互验收方案

逐项的"假设-方法-标准-环境-是否云真机"见 `docs/VERIFICATION-PLAN.md`。此处给出指标体系。

### 8.1 官方可直接引用的标准（云测试"性能/稳定性/UX"，页面更新 2026-10~11）

| 指标 | 官方标准 | 依据 |
|---|---|---|
| 冷启动响应时延（点击离手 → 界面变化） | ≤ 250 ms（触屏、键鼠） | [文档:agc-help-cloudtest-performancetest-0000002289647209] |
| 冷启动加载完成时延（首页铺满 → 占位符加载完成） | 应用 ≤ 6300 ms | 同上 |
| 应用内点击响应 / 完成 | ≤ 250 ms / ≤ 3200 ms | 同上 |
| 滑动响应时延 | 抛滑 ≤ 180 ms；拖滑 ≤ 150 ms | 同上 |
| 最大连续丢帧数（冷启动/滑动/转场） | ≤ 4 | 同上 |
| 卡顿率 | 冷启动 ≤ 135 ms/s；滑动 ≤ 35 ms/s；转场 ≤ 135 ms/s | 同上 |
| 前台内存峰值 / 后台内存峰值（建议） | ≤ 1500 MB / ≤ 800 MB | 同上 |
| 后台 CPU 峰值 | < 10% | 同上 |
| 稳定性：1 小时内 Cpp Crash / JS Crash / Freeze / 内存泄漏 | 均 < 1 次 | [文档:agc-help-cloudtest-stabilitytest-0000002254933876] |
| 线程数 / 子进程数 / 文件句柄数 | < 512 / < 512 / < 1024 | 同上 |
| 可点击热区；长按；双击 | ≥ 40vp×40vp；400–650 ms；间隔 70–400 ms | [文档:agc-help-cloudtest-uxtest-0000002289534109] |
| 大屏体验 | 横竖屏切换流畅不卡顿；平板文字/图标放大不超过 1.5 倍；折叠屏"输入一致""任务连续" | UX 测试页、兼容性测试页 |

### 8.2 本项目自定指标（**草案阈值，待 V-15 基线后修订**；标"草案"者不是官方标准）

| 维度 | 指标定义 | 手机 | 平板 | 电脑（自由窗口） | 测量方法 |
|---|---|---|---|---|---|
| 冷启动到可输入 | 点击图标 → 编辑器获得焦点且可输入（含 Web 首帧） | 草案 ≤ 2.0 s | ≤ 2.0 s | ≤ 2.5 s | 宿主：`HiAppEvent` 启动耗时事件 [文档:hiappevent-watcher-app-launch-event]；Web：页内 `performance.now()` 打点为主。`onFirstContentfulPaint`/`onLargestContentfulPaint` 官方写"仅支持在线非PDF网页，不支持本地网页" [文档:web-event-sequence]〔MCP 复核 C6〕，对拦截提供的页面是否触发 `未验证`，只作参考 |
| 稳定内存 | 打开 1 篇 10 万字笔记 + 文件树 1 万项，前台 5 分钟后的内存 | 草案 ≤ 600 MB | ≤ 800 MB | ≤ 1000 MB | DevEco Profiler（含 ArkWeb 分析 [文档:ide-profiler-arkweb]）；云测试性能页的前台/后台峰值（官方上限见 8.1） |
| 输入法 | 拼音连续输入 200 字：无丢字/重复、候选窗位置正确、光标不跳；英文、粘贴、撤销；外接键盘常用快捷键 | 全通过 | 全通过（含悬浮键盘） | 全通过（外接键盘为主） | 手工清单 + 页内记录 `compositionstart/update/end`、`beforeinput` 事件序列 |
| 输入时延 | 按键 → DOM 更新（Event Timing，`PerformanceObserver('event')`） | p95 ≤ 100 ms（草案；官方应用内点击响应上限 250 ms） | 同 | 同 | 页内采集，导出日志 |
| 滚动 | 文件树 5000 项、长笔记滚动 | 连续丢帧 ≤ 4；卡顿率 ≤ 35 ms/s（官方） | 同 | 同 | Profiler 帧数据；云测试性能（仅手机） |
| 窗口缩放 | 宽度在 320/600/840/1440 vp（栅格断点 [文档:arkts-layout-development-grid-layout]）两侧来回拖动 | 旋转、分屏 | 自由窗口、分屏、横竖屏 | 自由窗口缩放 | 页面不重载、未保存内容不丢、布局档位切换正确；窗口尺寸事件日志 |
| 后台恢复 | 退后台 30 s / 5 min / 30 min 再回前台 | 编辑内容、光标、滚动位置保留；`onRenderExited` 触发率 0 | 同 | 同 | 脚本化切后台 + 日志 |
| 长文档编辑 | 1 万 / 10 万 / 100 万字 Markdown 的打开时间、输入时延、保存耗时 | 打开 ≤ 3 s / 5 s / 降级提示（草案） | 同 | 同 | 页内打点 |

### 8.3 云真机能覆盖哪些设备形态（官方文档能确认的）
- **云测试**（自动化，非交互）：兼容性覆盖"手机、折叠屏和热门平板"；稳定性：手机/折叠屏/平板；性能：**手机**；功耗：手机/折叠屏；UX：手机/折叠屏/平板（含"大屏体验"）；隐私：手机 [文档:agc-help-cloudtest-introduction-0000002255036400]。**文档未提 PC/2in1。** 免费赠送 600 分钟/天（仅优惠机型）[文档:agc-help-cloudtest-price-0000002254933346]。
- **云调试**（交互式远程真机）：筛选维度含"品牌、系统版本、设备形态、分辨率、上市时间、API Level、是否优惠机型、是否热门机型、是否 HarmonyOS 5 及以上"，设备形态的具体取值在控制台里 [文档:agc-help-clouddebug-applyequip-0000002254916518]；使用限制：截屏仅 HarmonyOS 5.0.0+，**"鼠标右键仅支持折叠电脑设备"**，**文件管理功能暂不支持**，支持已签名 debug/release 包，不支持 In-house [文档:agc-help-clouddebug-restriction-0000002289516741]。
- **电脑形态是否有云真机**：官方文档里只出现"折叠电脑设备"字样，没有明确的 PC/2in1 清单；官方论坛帖称中国大陆区"手机（含折叠）、平板、PC/2in1、电视"可用于真机调试，但那是论坛而非文档，**不作依据**。**需用户登录控制台确认可选设备形态**（V-20）。
- 云真机**覆盖不了**：IME 的完整体验（云调试允许切换输入法，但远程输入的真实度未验证）、手写笔、外接键盘硬件、多指手势、真实功耗；这些要实体设备（是否采购/借用见 §13）。

---

## 条目 9　原生桥接最小权限、接口白名单、来源校验、权限声明

### 9.1 威胁模型
信任边界：**只有应用自带、签名内、本地提供的页面**可以调用桥。攻击面：(a) 页面被导航到外部站点；(b) 页面内第三方内容（Markdown 渲染的外链图片、插件沙箱 `iframe`、mermaid `securityLevel:'loose'`、AI 返回的 HTML）；(c) 注入脚本调用桥；(d) 命令参数越权（路径穿越、SQL 越权、任意 URL）。

### 9.2 来源校验（多层，缺一不可）
1. **只服务本地 origin**：Web 只加载 `https://appassets.local/...`；`onInterceptRequest` 对该 origin 返回本地资源；其它 origin 的子资源按策略放行（图片）或拒绝并记日志 [文档:web-resource-interception-request-mgmt]。
2. **导航拦截**：用 `onLoadIntercept` 阻止跳到非本地 origin——它在加载 url 前**同步**触发，返回 `true` 阻止；回调里不得直接 `loadUrl`/`refresh`，要 `setTimeout` 延后 [文档:arkts-basic-components-web-events、web-event-sequence]〔MCP 复核 C7〕。是否对 iframe 内导航也触发，文档未写 → `未验证`（V-07）。外链一律交给宿主 `ohos:openExternal`，只允许 `https:`/`mailto:`。
3. **JS 代理的 URL 权限白名单**：`javaScriptProxy` 的 `permission` 支持对象级与方法级 URL 白名单：scheme、host **精确匹配**（不能为空，host 不支持通配符），**port 精确匹配（空=不检查）**，path 前缀匹配；方法最终白名单 = 对象级 ∩ 方法级 [文档:web-in-page-app-function-invoking、arkts-apis-webview-webviewcontroller]〔MCP 复核 C5〕。只放行 `https://appassets.local`，方法级再收紧。
   - **代理对象会注入所有 frame，包括所有 iframe** [文档:arkts-basic-components-web-attributes]〔MCP 复核 C4〕。原稿"桥对象不注入子框架"的退路不存在。插件沙箱 iframe（`srcdoc`/`blob:`）能否通过 `permission`，取决于它匹配的是 iframe 自己的 URL 还是顶层 URL——文档未写 → `未验证`（V-07 必测）。在得到结论前，CommandRouter 自己再做一层：插件相关命令只接受来自顶层页面转发的调用，不信任直接调用。
4. **文件与媒体访问**：`fileAccess(false)`；不使用 `file://` 页面；本地图片经 `convertFileSrc` 生成的 `https://appassets.local/__asset__/<编码路径>`，由拦截函数校验"路径在沙箱根或用户已授权目录内、不含 `..`、拒绝 `.notegen-sync-credentials`"（与上游 `tauri.conf.json` 的 assetProtocol 拒绝规则一致）。
5. **调试开关**：`setWebDebuggingAccess` 仅 debug 构建开启（用法需先按文档核对）。
6. **审计日志**：CommandRouter 对每次调用记录"命令、来源 URL、参数摘要（脱敏）、结果码"写 `hilog`；V-07 要求负例全被拒绝且有日志。

### 9.3 白名单分层
**A 类：官方 Tauri 插件命令**（前端经 `plugin:*|*` 调用；用法统计见 `docs/audit/frontend-deps.md §2`）

| 命名空间 | 放行的操作 | 约束 |
|---|---|---|
| `plugin:path` | `join/normalize/resolve/dirname/basename/extname/is_absolute`（纯字符串，Web 侧实现）；`resolve_directory` 到宿主 | `resolve_directory` 仅返回沙箱派生目录 |
| `plugin:fs` | `exists/read_file/read_text_file/write_file/write_text_file/mkdir/read_dir/remove/rename/copy_file/stat/lstat/size/truncate`（`watch` 与 `open/read/seek` 句柄类首版不做） | 路径必须落在工作区根、AppData、用户已持久授权目录；拒绝 `..` 与符号链接逃逸；写操作走原子写；`remove` 限工作区与附件目录 |
| `plugin:store` | `load/get_store/get/set/has/delete/clear/reset/keys/values/entries/length/reload/save` | 文件名必须是已知清单（`store-keys.md`）；含密钥的键在宿主层转存安全存储 |
| `plugin:sql` | `load/execute/select/close` | 仅 `sqlite:note.db`、`sqlite:bm25.db`；拒绝 `ATTACH`、`load_extension`、`PRAGMA writable_schema`；`PRAGMA` 只放上游实际用到的（`table_info`、`quick_check`、`foreign_keys`、`auto_vacuum`、`incremental_vacuum`） |
| `plugin:http` | `fetch*`（AI、同步、图床） | 仅 `https:`；`http:` 只对用户显式配置的主机（局域网/本机，如 `localhost:11434`）；不隐式放行回环/私网；`unsafe-headers` 仅对 AI/同步目标域启用 |
| `plugin:dialog` | `open/save/message/ask/confirm` | 走系统 Picker；返回的 URI 为临时授权，持久化需用户同意（`persistPermission` + `ohos.permission.FILE_ACCESS_PERSIST` [文档:file-persistpermission]） |
| `plugin:opener` | `open_url`（scheme 白名单）、`open_path`（仅工作区内文件） | `reveal_item_in_dir` 不做 |
| `plugin:clipboard-manager` / `tauri-plugin-clipboard-api` | 写：`writeText/writeImage/writeHtml`；读：`readText/readImageBase64/hasText` | 读需 `ohos.permission.READ_PASTEBOARD` [文档:web-clipboard]，仅前台、用户手势后 |
| `plugin:notification` | `isPermissionGranted/requestPermission`、发送 | — |
| `plugin:os` | `platform/arch/version/locale/hostname`（hostname 返回通用值） | `platform` 返回 `ohos` |
| `plugin:event/app/window/webview/resources` | 垫片内本地实现或空实现 | 不透传原生 |

**B 类：NoteGen 自有命令**（156 个静态可见 + 约 28 个 `plugin_*` 动态命令）：已分类并生成 `docs/audit/command-whitelist.md`/`.json`（脚本 `tools/audit/gen-whitelist.mjs`）。阶段统计：**NO（桌面专属，不放行）64，P1（首版）26，P2 24，P3 42**。P1 主要是 `ai_*`（8）、检索与向量（7）、备份与事务（6）、系统类（`list_system_fonts`、`move_paths_to_trash`、`print_webview`、`set_mobile_system_bars`）。**默认拒绝**：表里没有的命令一律报错并记日志，这也是跟进上游新增命令的"对账"机制。

**C 类：新增 `ohos:*`**：`ohos:openExternal`、`ohos:pickWorkspaceDirectory`、`ohos:window.getInfo`/`onResize`、`ohos:keyboard.inset`、`ohos:secure.get/set/delete`、`ohos:share`、`ohos:ocr`、`ohos:speech.*`。每个在实现前按 AGENTS.md 取官方文档依据。

### 9.4 `module.json5` 权限声明草案（只列文档中已读到的权限名；声明方式见 [文档:declare-permissions]）

| 权限 | 何时需要 | 依据 |
|---|---|---|
| `ohos.permission.INTERNET` | AI、同步、图床、网络请求 | [文档:web-component-overview] |
| `ohos.permission.MICROPHONE`（用户授权） | 录音记录、语音输入 | [文档:web-rtc、speechrecognizer-guide] |
| `ohos.permission.READ_PASTEBOARD` | 读取剪贴板（网页异步剪贴板读） | [文档:web-clipboard] |
| `ohos.permission.PRINT` | PDF 导出（`window.print()`） | [文档:web-print] |
| `ohos.permission.FILE_ACCESS_PERSIST` | 持久授权用户选的工作区目录 | [文档:file-persistpermission] |
| `ohos.permission.CAMERA` | 仅当加"拍照记录"时 | [文档:web-rtc] |
| `ohos.permission.KEEP_BACKGROUND_RUNNING` | **默认不申请**；仅当做后台同步长时任务 | [文档:continuous-task] |

隐私政策必须覆盖上述每项权限（审核指南 7.1：应用内与开发者中心都要有可打开的隐私政策链接，内容与实际处理一致 [文档:50104]）。

---

## 条目 10　按功能模块的「复用 / 适配 / 重写」清单（不按文件数量判断）

方法：对每个模块读它**依赖什么**（Tauri 命令/插件、浏览器能力、Next 特性、SQL 方言、输入法/选区交互），再判定。读了哪些文件、读到什么，逐模块写在 `docs/audit/feature-modules.md`（29 个模块）；下表是汇总。

| 模块 | 源码路径 | 判定 | 实际分析依据（读了什么） | 成本驱动因素 |
|---|---|---|---|---|
| M01 Tiptap 编辑 | `src/app/core/main/editor/markdown/tiptap-editor.tsx` 等 | **复用**（+适配键盘事件） | 读了全部 import 与 Tauri 使用点：只有 openUrl、dialog.open+readFile、appDataDir；其余是 DOM/ProseMirror | **IME/选区在 ArkWeb 的真机行为**（V-12），不是代码量 |
| M02 Markdown 往返/导出 | `schema-markdown.ts`、`markdown-lexer-async.ts`、`markdown-export.ts` | 复用；导出**适配** | 读了 Worker 路径 `/markdown-lexer.js`、失败回落主线程；PDF 走新建 Tauri 窗口 + `print_webview` | module Worker 在自定义 origin 下是否可用（V-06）；PDF 改 `window.print()`（需 PRINT 权限） |
| M03 CodeMirror 源码模式 | `source-markdown-editor.tsx` | 复用 | 读了 import：纯 DOM、无 Tauri | 触屏选择手柄真机验证 |
| M04 图片/表格/公式/mermaid/代码高亮 | `image-node-view.ts`、`math-extension.tsx`、`mermaid-extension.tsx`、`code-block-*` | 复用；图片适配 | 读了 mermaid 懒加载 + 串行队列、代码块 `~~~` 修复、`image-src.ts` | 图片 `convertFileSrc` 咽喉点 |
| M05 图片编辑器 | `editor/image/*` | 暂定复用（本体**未读，待核**） | 只读了文件清单与 `image-picker.ts` | — |
| M06 文件树/标签页/工作区 | `core/main/file/`、`stores/article.ts`（4493 行）、`lib/workspace.ts` | **适配**；手机下钻列表为**原生化候选** | 读了 headless-tree、虚拟列表、HTML5 拖拽、`watch` 唯一使用点、`workspace.ts` 的任意绝对路径 | **用户任意目录授权与文件监听**（V-17）；`fs` 全套命令 |
| M07 记录与标签 | `core/main/mark/`、`db/marks.ts`、`mobile/record/` | 数据层**适配**；UI 复用；记录流为原生化候选 | 读了 `marks.ts` 的 JSON1 SQL、`control-image/file/link` 的平台分支、`mobile/layout.tsx` 的隐藏常驻控件、`app-footbar.tsx` | SQLite 方言（V-09）；Android 专属选文件入口需鸿蒙等价物 |
| M08 截图/钉图 | `app/screenshot*`、`screenshot.rs` | **砍掉** | 读了 `lib.rs` 与 `main.rs` 注册差异：移动入口无 | — |
| M09 录音/语音输入/朗读 | `stores/recording.ts`、`lib/speech/*`、`lib/audio.ts` | 复用（待真机）+ 适配 | 读了 `getUserMedia`+`MediaRecorder`、能力检测与云端回落 | MediaRecorder/Web Speech 是否存在**未验证**；系统 STT/TTS 为可选宿主能力 |
| M10 搜索（模糊/BM25/向量） | `lib/bm25-disk.ts`、`vector_search.rs`、`rag.ts` | **适配**（7 个 Rust 命令改核心实现） | 读了 `INSTEAD OF` 触发器的乐观并发写入、向量 f64 BLOB、`search_article_fuzzy` 返回结构 | 视图 + `INSTEAD OF` 触发器与引擎一致性（条目 4.4） |
| M11 AI 对话/Agent | `lib/ai/tauri-client.ts`（唯一网络层）、`chat-*.tsx` | **适配**网络层；UI 复用 | 读了 `Channel` 流式、代理模式、取消；`mobile/chat/page.tsx` 18 行 | 网络层 1 个文件 + 9 个命令；`chat-input.tsx`（1981 行）**未读，待核** |
| M12 写作辅助 | `ai-completion.tsx`、`useAiCompletion.ts` | 复用 | 读了 import 与事件名；内部未读 | 随 M11 |
| M13 知识库/RAG/Wiki | `lib/rag.ts`、`lib/wiki/*`、`db/wiki.ts` | 适配（随 M10/M11）；Wiki 图谱可延后 | 读了 `wiki/runtime.ts` 头部、`wiki_pages` 表达式部分索引 | `json_extract` 表达式索引 |
| M14 画布 | `core/main/canvas/canvas-editor.tsx`（3110 行）、`lib/canvas/*` | **复用**；绝不原生化 | 读了 xyflow/elkjs/html-to-image/Pointer Events 压感 | 手写笔压感与延迟**未验证**（Pen Kit 未读） |
| M15 设置 | `core/setting/`（139 文件）、`mobile/setting/`（33 文件） | 表单复用；**导航壳为原生化候选**；桌面项砍掉 | 读了 `core/layout.tsx` 的设置对话框拦截、`mobile/setting/pages/*` 复用桌面表单 | 桌面特有项（自启动、托盘、快捷键、更新器）移除 |
| M16 同步 | `lib/sync/`（2.8 万行）、`lib/self-hosted-sync/` | TS 逻辑**复用**；宿主命令**适配/重写**（30+ 个） | 读了 `s3.ts` SigV4（`crypto.subtle`）、`webdav.ts`、各平台 `invoke` 清单 | `crypto.subtle` 可用性（V-06）；云盘文件夹授权（V-17）；后台同步受长时任务限制 |
| M17 备份/导入导出 | `lib/backup/`、`backup.rs`、`notion_import.rs`、`document_parser.rs` | 备份**适配**；Notion/docx/pdf 导入**可延后** | 读了 `.ngbackup` 清单、`SCANNED_PDF` 错误码 | 核心 crate 内实现 |
| M18 插件/Skills/MCP | `lib/plugins/`、`plugins.rs`（7424 行）、`lib/mcp/` | 运行时适配、**首版可延后**；Skills 脚本/MCP stdio **砍掉** | 读了 QuickJS Worker（875 KB）、沙箱 `iframe`、`lib.rs` 对移动入口的 cfg 排除 | Worker/WASM/blob/MessageChannel 在 ArkWeb 的行为（V-06） |
| M19 OCR | `lib/ocr.ts`、`ocr_packages.rs` | **适配**：新增鸿蒙提供者 | 读了 provider 接口与 30 秒超时 | 系统文字识别文档已缓存（`core-vision-text-recognition`），语言/离线能力未读全 |
| M20 链接抓取/剪藏/内嵌浏览器 | `lib/web-capture/`、`browser.rs` | 手机链接记录**适配**；扩展服务/内嵌浏览器**砍掉/可延后** | 读了 `web_clipper.rs`（axum 本机服务）、`browser-panel.tsx` 叠加子 WebView | 第二个 Web 实例约 +200 MB（文档） |
| M21 剪贴板/通知/外链 | `clipboard-listener.tsx`、`plugin-opener`（28 文件） | **适配**（小面积） | 读了统计：写 3 个 API、读 4 个 API、`tauri://focus` 事件 | `READ_PASTEBOARD` 权限与前台限制 |
| M22 桌面专属窗口 | `quick-record`、`screenshot*`、`print`、`editor-window`、托盘 | 砍掉；`print` 适配；`editor-window` PC 可延后；自绘标题栏**重写** | 读了 `title-bar.tsx` 与 `core/layout.tsx` 的 `calc(100vh-36px)` | 自由窗口自带标题栏 [文档:application-adaptation-freeform-window] |
| M23 响应式与移动界面 | `app/mobile/`、`hooks/use-mobile.tsx`、`lib/check.ts` | **适配**：路由与 `MobileModeProvider` 改为按宽度 | 读了 `isMobileDevice()` 一次判定并缓存、`MOBILE_BREAKPOINT=768`、桌面三栏最小宽度 320+400+280 | 平板双栏变体需新写页面布局 |
| M24 国际化 | `i18n/`、`messages/` | 复用 | 读了 `app-language` 存 `localStorage`、运行时合并回落 | 初始语言由宿主传系统语言 |
| M25 主题/深色 | `theme-provider.tsx`、`font-settings.ts` | 复用 + 适配 | 读了 `next-themes`、`list_system_fonts` | 系统栏颜色宿主执行 |
| M26 状态与持久化 | `stores/`（39 文件）、`db/` | zustand 复用；`plugin-store`/`plugin-sql` **适配** | 读了 `Store.load` 190 处、`db/index.ts` 启动序列 | **全局风险点：SQLite 兼容** |
| M27 记忆/定时对话/活动 | `lib/memory/`、`lib/chat-schedule/` | 复用；定时对话后台触发**未验证** | 读了挂载位置与事件名；内部未读 | 后台任务限制 |
| M28 图床 | `lib/imageHosting/` | 适配（随 HTTP） | 读了扫描统计；上传实现未读 | — |
| M29 初始设置/应用锁 | `components/initial-setup/`、`lib/app-lock.ts` | 复用 | 读了 `app-lock.ts` 存储格式 | `crypto.subtle`；可选生物识别 |

**成本的真实驱动**（比行数重要）：
1. 约 156 + 28 个自有命令 + 约 70 个官方插件命令要在宿主实现或明确拒绝（P1 26、P2 24、P3 42）。
2. SQLite 引擎一致性（JSON1、触发器、视图、WAL）。
3. ArkWeb 真机行为：IME、选区、软键盘、Worker/WASM、内存。
4. 三端布局：路由按宽度选择 + 平板双栏变体 + 自由窗口下去掉自绘标题栏。
5. 上游同步：前端补丁面（§10）。

---

## 10. 前端补丁面与上游同步（支撑条目 2、10 的维护成本判断）
目前只有 1 处补丁：`src/lib/check.ts` 把 `'ohos'` 视为移动端（`patches/0001-ohos-platform.patch`，已推到 fork 分支 `harmony/port`）。预期补丁清单（越少越好）：①停用统计/配置中心/更新检查；②设置页图标本地化；③`quick-record-draft`、`canvas-custom-components` 迁出 `localStorage`；④路由选择改按宽度；⑤去掉自绘标题栏；⑥平板双栏变体。每次上游发布：`git fetch` → rebase 补丁分支 → 重跑 `tools/audit/*`（命令清单对账）→ V-05 离线冒烟。

## 11. 三端界面与首版范围（评估要求"平板界面和首版范围由架构报告建议"）

**平板界面：按窗口宽度，不按设备类型**（详见 `docs/audit/feature-modules.md` §3）。官方文档说明部分平板可开启"自由多窗/电脑模式"，开启后窗口默认为自由窗口并可缩放，且不可能适配"从零到无穷"的所有宽度 [文档:freeform-window-overview 第 13、20–26 行、application-adaptation-freeform-window]。

| 窗口宽度（**推导值，待真机校准**；栅格断点 xs<320、sm 320–600、md 600–840、lg ≥840 vp [文档:arkts-layout-development-grid-layout]） | 界面 |
|---|---|
| < 约 600–700 | 手机界面（单栏 + Dock + 下钻） |
| 约 700–1000 | 手机界面的**双栏变体**（列表 + 详情；官方 `Navigation` 分栏模式 [文档:arkts-navigation-split-mode]） |
| ≥ 约 1000 | 桌面三栏（上游桌面最小宽度 320+400+280 px，`core/main/page.tsx`） |

上游要改的点：`isMobileDevice()` 一次判定并缓存（`lib/check.ts`），`app/page.tsx` 据此路由，不随窗口变化重选；`mobile/layout.tsx` 把 `MobileModeProvider` 写死为移动。

**首版范围**：以上游**移动入口 `lib.rs`** 为边界（已排除截图、托盘、本机浏览器、剪藏服务、本机 MCP、全局快捷键、更新器、Skills 脚本、终端、插件市场安装 [审计:feature-modules.md §1.2]），再按 `feature-modules.md §4`：
- **必须**：桥接垫片与本地资源加载、工作区文件树 + Tiptap + 源码模式、记录 + 标签、SQLite 兼容、模糊 + 全文搜索、AI 对话（OpenAI 兼容流式）+ 模型设置、手机界面壳 + 宽度驱动选择、本地备份/还原、深色与中英文。
- **应该**：WebDAV/S3/Git 同步、录音与 OCR、写作辅助、向量/RAG、画布基础、图床、应用锁。
- **可延后**：自托管同步（加密）、云盘文件夹、OneDrive、Agent 全工具、Wiki、插件运行时、Notion/docx/pdf 导入、系统 STT/TTS 与分享、平板双栏、独立编辑窗口、内嵌浏览器。
- **不做**：截图、托盘、全局快捷键、自启动、更新器、深链安装、终端、本机 MCP、浏览器扩展剪藏、Skills 脚本、MCP stdio、插件市场安装。

## 12. 风险登记（按影响排序）

| # | 风险 | 影响 | 缓解 / 验证 |
|---|---|---|---|
| R1 | Rust→ohos：交叉编译与依赖闭包已实测通过（V-01/V-02）；剩下的是封装进 HAP 后在真机加载与调用（官方预构建库文档要求 NDK 工具链生成 + SONAME，Rust 目标代码是否满足未写明） | 路线 B 的核心假设 | V-03 真机先做；失败则评估 A，或把核心退回 TS/ArkTS（性能与兼容代价大） |
| R2 | ArkWeb 在本地自定义 origin 下的行为（Worker/WASM/`crypto.subtle`/媒体）与 IME；单 Web 约 200 MB | 编辑体验与内存 | V-05/V-06/V-12/V-14；单 Web 实例；真机验证 |
| R3 | 数据互通：位置不一致、无 schema 版本、非原子写、向量 BLOB/JSON 并存、`syncedFileShas` 键 | 数据损坏/同步错乱 | 条目 4/5 规则；黄金样本 V-09/V-11 |
| R4 | 上游同步成本：前端 28 万行、Rust 2.9 万行；Rust 拆 crate 后与上游分叉 | 长期维护 | 补丁面清单（§10）、audit 脚本对账、尽量保持文件布局可 diff |
| R5 | 审核指南 3.5 条（"简单打包的网站页面"）、GPL 与应用市场协议是否冲突 | 上架被拒 | 原生壳承担真实能力、渐进原生化；商店协议冲突提审时确认（`docs/PUBLISH.md` 待写） |
| R6 | 云真机覆盖面与成本：PC 形态是否可用未确认；免费额度每次 20 分钟 | 三端验收不完整 | V-20 先摸底；必要时请用户提供实体设备 |
| R7 | 官方文档未覆盖的平台行为被误当事实（违反 AGENTS.md） | 返工 | 所有 `未验证` 在代码里标 `UNVERIFIED`，验证后才去掉 |

## 13. 需要用户决策或操作的事
1. **允许在本机安装 Rust 工具链**（rustup，用户目录，约 1–2 GB，含 `aarch64-unknown-linux-ohos` 目标）并下载 crate 依赖（走 127.0.0.1:10808 代理）：V-01、V-02、V-04 必需。不装则路线 B 的核心假设无法验证。
2. **云真机**：到 V-03 时需用户登录华为开发者联盟 → "质量和运维 > 云调试/云测试"；免费额度云调试 360 分钟/天（仅优惠机型），超额 1 元/分钟，超出免费前先征求同意；并请用户确认控制台里**可选的设备形态**（尤其 PC/2in1 是否存在）。
3. **是否批准 Tauri OHOS 分支 2 天限时对照（V-19）**：不批准则只走路线 B。
4. **桌面版黄金样本**：用户在官方 NoteGen 桌面版上做一次"导出备份 + 触发各类同步"生成样本（V-11 给出操作清单）。
5. **平板界面与首版范围**：以 §11 为默认；若要改（例如首版就要自托管同步或平板双栏），请告知。
6. ~~官方知识 MCP~~：已于 2026-12-16 复核完毕（`docs/VERIFICATION-RESULTS.md`「MCP 复核记录」）。
7. **实体设备**：用户答复（2026-12-16）：暂无实体平板，先以手机为主；平板、电脑形态与实体键盘/手写笔相关验证**暂缓**，平板窗口宽度自适应用云真机或窗口缩放做基础检查。
