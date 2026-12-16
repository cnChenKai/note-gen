# 验证结果 (VERIFICATION-RESULTS)

基线：HarmonyOS 7.0 = API 26.0.0（MCP 复核一致，见文末）。本机 SDK 26.0.1，Rust 1.100.1。
每项写：结论（通过/不通过/部分）、证据、复现命令、依据。

---

## V-01 Rust 交叉编译到 aarch64-unknown-linux-ohos（Windows 主机） — 通过

- 环境：rustc 1.100.1（MSVC 主机），rustup 装在 `.toolchain/`（`--no-modify-path`，`RUSTUP_HOME`/`CARGO_HOME` 只在进程内设置）；`rustup target add aarch64-unknown-linux-ohos` 直接装上预编译 std。
- 链接器：SDK 自带 `native/llvm/bin/clang.exe`，用 `tools/ohos-cc/*.cmd` 包装（`-target aarch64-linux-ohos --sysroot=<SDK>/native/sysroot -D__MUSL__`），`ar` 用 SDK 的 `llvm-ar`。这是 rustc book 里 Linux shell 包装脚本的 Windows 等价写法。环境脚本 `tools/rust-ohos-env.ps1`。
- 证据：`core-probe/` 最小 `extern "C"` 库，cdylib + staticlib 都生成；`llvm-readelf -h libcore_probe.so` → ELF64 / DYN / AArch64。
- 复现：`. .\tools\rust-ohos-env.ps1; cd core-probe; cargo build --target aarch64-unknown-linux-ohos --release`
- 依据：rustc book「*-unknown-linux-ohos」<https://doc.rust-lang.org/rustc/platform-support/openharmony.html>（2026-12-16 用 web_fetch 读取原文）：aarch64/armv7/x86_64-unknown-linux-ohos 为 **Tier 2 (with Host Tools)**，loongarch64 为 Tier 3；"Rustup ships pre-compiled artifacts for this target"；链接器需用 OpenHarmony SDK 的 clang 包装（`-target aarch64-linux-ohos --sysroot=…/native/sysroot -D__MUSL__`），`ar` 指向 SDK 的 `llvm-ar`。此为非华为来源，标 `[外部]`。
- **复核后新增要求（来自 MCP，见 C2）**：华为「在NDK工程中使用预构建库」要求预构建 so 设置 SONAME。`core-probe` 的 cdylib 没有 SONAME（`llvm-readelf -d` 只有 `NEEDED libc.so`）。→ V-03 改用"Rust staticlib 链进 CMake 生成的 libentry.so"，或给 cdylib 加 `-C link-arg=-Wl,-soname,<名>.so`。

## V-02 核心 crate 依赖闭包能否编到 ohos — 通过（需 2 处配置改动）

- 方法：`core-v02/`，依赖与特性照抄 `upstream/src-tauri/Cargo.toml` 中与 tauri 无关的 31 个直接依赖（ring、sqlx+sqlite bundled、reqwest、reqwest-websocket、reqwest_dav、tokio full、zip、anydoc、RustCrypto 系、rustix fs 等）；`Cargo.lock` 从上游复制，版本与桌面一致。`src/lib.rs` 每个导出函数实际调用一个 crate（SHA-256、AEAD、Argon2、X25519+HKDF、UUIDv5、SQLite `select sqlite_version()`、reqwest rustls 客户端、zip 写、anydoc CSV→Markdown、模糊匹配、rayon、regex、yaml、规范化 JSON……），保证 C 代码与 Rust 代码都被链接进来。
- 结果：`cargo build --target aarch64-unknown-linux-ohos --release` 成功（3 分 38 秒，冷构建）。ring 0.17.14（C+汇编）、libsqlite3-sys 0.30.1 bundled（C）、libz-rs-sys、getrandom 0.3/0.4、rustix 1.0.8 都编过。
- 产物检查：`libcore_v02.so` 只依赖 `NEEDED libc.so`；138 个未定义符号中 135 个在 SDK `sysroot/usr/lib/aarch64-linux-ohos/libc.so` 里有定义，余下 3 个（`__at_fini`、`__register_frame_info`、`__deregister_frame_info`）是弱符号；`getrandom` 也是弱引用。运行时能否加载与调用属 V-03（真机）。
- **必须改的配置**（与上游不同）：
  1. `reqwest_dav = "=0.2.1"` 的默认特性是 `reqwest/default` → native-tls → openssl-sys，**在 ohos 上构建失败**（openssl-sys build script 退出码 101）。上游 Rust 代码里没有调用 reqwest_dav（`grep reqwest_dav upstream/src-tauri/src` 无结果），所以核心里**删除**它；若要保留，写 `default-features = false, features = ["rustls-tls"]`。这推翻了 `docs/audit/rust-crates.md` 里"reqwest_dav default-features=false"的判断。
  2. `reqwest` 必须 `default-features = false`，只开 `rustls-tls`（及 json/multipart/stream/socks/charset/http2）。上游没关默认特性，同样会引入 native-tls。根证书来源：reqwest 0.12 的 `rustls-tls` = `rustls-tls-webpki-roots`，即**内置 Mozilla 根证书**，不读系统信任库。
- 复现：`. .\tools\rust-ohos-env.ps1; cd core-v02; cargo build --target aarch64-unknown-linux-ohos --release`；依赖检查 `cargo tree -i openssl-sys --target aarch64-unknown-linux-ohos`（应为"did not match any packages"）。
- 局限：探针只调用每个 crate 的一小部分，开了 LTO 后未用到的代码会被裁掉，所以下面的体积是**下限**；真实核心（把 `self_hosted_*`、`backup_manager`、`bm25_index` 等模块搬进来）会更大。
- 依据：rustc book（同 V-01）；crate 源码（`.toolchain/cargo/registry/src/…/reqwest_dav-0.2.1/Cargo.toml` `[features] default = ["reqwest/default"]`）。本项不涉及鸿蒙平台行为。

### V-02 体积（仅 arm64-v8a）

（构建矩阵进行中，结果见下一次提交。）

---

## MCP 复核记录（2026-12-16）

**渠道**：华为官方知识 MCP（服务器 `https://connect-api.cloud.huawei.com/api/developerknowledge/mcp`，工具 `searchDocuments`/`getDocumentsById`）。本会话工具箱里看不到 `huawei-dev-knowledge` 工具，改用同一服务器的 HTTP 接口（公开，无需凭据）：`tools/hdk-mcp.ps1`（单查）、`tools/hdk-batch.ps1`（批量检索）、`tools/hdk-getdocs.ps1`（取整篇）。检索原始 JSON 存 `docs/audit/mcp-cache/`，整篇文档存 `docs/audit/mcp-docs/<ID>.md`（文件头写 uri 与取得时间）。

**范围**：`docs/ARCHITECTURE.md`、`docs/VERIFICATION-PLAN.md` 中的 `[文档:…]` 引用（约 60 处、45 个文档），以及标"未验证"的鸿蒙平台结论；重点是 API 版本、ArkWeb 本地 origin、N-API/NDK、Rust→HAP 打包。

### 一致（引用与 MCP 文档相符）

| 结论 | MCP 文档 |
|---|---|
| HarmonyOS 7.0 配套 API 26.0.0；截至 2026-12-01，7.0.0/API 26.0.0 设备占 89.20% | harmonyos-releases/upgrade-adaptation、sdk-version-percentage |
| `compatibleSdkVersion`/`targetSdkVersion` 从 26.0.0 起统一为字符串 `"26.0.0"` | ide-hvigor-build-profile-app |
| 26.0.1 为"按需使用、尝鲜" | harmonyos-releases/overview-allversion |
| HarmonyOS 7.0 默认内核 M144，可选 M132 | web-component-overview、arkts-apis-webview-e |
| 自定义 scheme 须在 Web 内核初始化前注册，否则失败 | web-scheme-handler |
| 拦截响应加 `ResponseDataID` 生成 CodeCache，数据 ≥ 1024 才生成 | web-resource-interception-request-mgmt（补充：值为不超过 13 位的纯数字，JS 变了必须改） |
| 每个 Web 组件约 200 MB | web-offline-mode |
| Local Storage 持久化在应用目录，需 `domStorageAccess`；PC/2in1 与平板不持久化 session cookie | web-cookie-and-data-storage-mgmt |
| Node-API 只能在 ArkTS 线程用，env 绑定线程，对象不能跨线程；往 JS 线程抛任务不推荐 `uv_queue_work`，用 `napi_threadsafe_function` | use-napi-process「多线程限制」、napi-guidelines「异步任务」 |
| MessagePort 消息类型只有 `string` 与 `ArrayBuffer` | arkts-apis-webview-t（`type WebMessage = ArrayBuffer \| string`） |
| `javaScriptProxy` 方法可返回 Promise | arkts-apis-webview-webviewcontroller registerJavaScriptProxy 参数表 |
| RDB 默认 WAL + FULL；文档列出"事务、索引、视图、触发器、外键、参数化查询和预编译SQL语句"，**未提 JSON1 与 `INSTEAD OF`**，仍未验证（V-09） | data-persistence-by-rdb-store |
| `cacheDir` 可能被系统自动清理；`tempDir` 应用退出后即清理；推荐 EL2 | app-sandbox-directory |
| 软键盘避让 RESIZE_VISUAL / RESIZE_CONTENT / OVERLAYS_CONTENT；嵌套滚动不建议用前两种 | web-docking-softkeyboard |
| 权限名 INTERNET、READ_PASTEBOARD、CAMERA、MICROPHONE、PRINT、FILE_ACCESS_PERSIST | web-component-overview、web-clipboard、web-rtc、web-print、file-persistpermission |
| Native 子进程随父进程退出 | capi-nativechildprocess-development-guideline |
| 栅格断点 xs [0,320)、sm [320,600)、md [600,840)、lg [840,+∞) vp | arkts-layout-development-grid-layout |
| PC/2in1 默认自由窗口；部分平板可开"自由多窗/电脑模式"（补充：部分手机也支持） | freeform-window-overview |
| 语音识别短语音 ≤ 60 s、长语音 ≤ 8 h；TTS ≤ 10000 字符 | speechrecognizer-guide、texttospeech-guide |
| NDK CMake：`OHOS_ARCH=arm64-v8a` 出 64 位库 | build-with-ndk-cmake |
| 云调试每账号每天 360 分钟优惠时长（优惠机型）；每次申请 1 部，同账号最多同时占 2 部；云测试 HarmonyOS 5+ 机型每天 600 分钟免费 | AppGallery-connect-Guides/agc-clouddebug-faq-0000001058073610、agc-cloudtest-introduction-0000001083002880 |

### 更正（文档与原结论不一致，已回写 ARCHITECTURE / VERIFICATION-PLAN）

| # | 原结论 | MCP 文档所写 | 影响 |
|---|---|---|---|
| C1 | "华为文档里没有 Rust 条目" | 鸿蒙编程语言总览列出 Rust："社区提供语言运行时"（OpenHarmonyPCDeveloper 社区）〔guidebook/programming-language1-0000002593254720〕。仍没有华为自己的 Rust 构建指南 | R1 措辞改为"Rust 为社区支持，华为无 Rust 构建文档" |
| C2 | "Rust → HAP 的封装链没有任何华为官方文档覆盖" | **有**：「在NDK工程中使用预构建库」用 CMake `add_library(x SHARED IMPORTED)` + `IMPORTED_LOCATION …/libs/${OHOS_ARCH}/x.so`；模块 `libs` 目录里的预构建库会被打包。**约束**：so 须由 HarmonyOS NDK 编译工具链生成，其依赖也要；**预构建 so 必须设 SONAME**，否则加载器可能找不到〔build-with-ndk-prebuilts、harmonyos-faqs/ndk-development-faq-0003、compiling-and-building-faq-0010〕 | V-03 方法改为：Rust 出 **staticlib**，由 CMake（NDK 工具链）链进 `libentry.so`，SONAME 由 CMake 自动设置。rustc 生成的目标代码是否满足"须由 NDK 工具链生成"，文档没写到这一层 → `UNVERIFIED`，真机验证 |
| C3 | "原型用的 `asyncMethodList` 写法文档示例里没有" | `asyncMethodList`（API 12+）有文档：**异步方法无法返回值，执行顺序不保证**；同一方法同时在同步与异步列表时按异步调用〔arkts-apis-webview-webviewcontroller registerJavaScriptProxy〕 | **原型有错**：`harmony/entry/src/main/ets/pages/Index.ets` 把 `call` 放进 `asyncMethodList`，而 `harmony/shim/tauri-shim.js` 期待 `call()` 返回 `Promise<string>`，按文档拿不到返回值。定稿要把 `call` 放进 `methodList`（同步方法，返回 Promise） |
| C4 | "子框架能否调用代理文档未写；退路是桥对象不注入子框架" | `javaScriptProxy`："注册到网页的**所有框架中，包括所有 iframe**"；`registerJavaScriptProxy`：应用会把对象"暴露给所有的页面 frames"〔arkts-basic-components-web-attributes、arkts-apis-webview-webviewcontroller〕 | 这条退路不存在。防线只能是 `permission` URL 白名单 + CommandRouter 校验来源；`permission` 匹配的是 iframe 自己的 URL 还是顶层 URL，文档仍未写 → V-07 必测 |
| C5 | "`permission`：scheme/host 精确匹配，port/path 前缀匹配" | **port 精确匹配（空=不检查）**，path 前缀匹配；host 不支持通配符；方法级白名单 = 对象级 ∩ 方法级〔同上〕 | ARCHITECTURE §6.2、§9.2 改正 |
| C6 | 冷启动指标用 `onFirstContentfulPaint`/`onLargestContentfulPaint`（"语义文档待读"） | FCP/FMP/LCP 回调"**仅支持在线非PDF网页，不支持本地网页**"〔web-event-sequence〕 | 本地拦截的 `https://appassets.local` 算不算"本地网页"文档没写 → `UNVERIFIED`；V-15 以页内 `performance` 打点 + HiAppEvent 为主，这两个回调只作参考 |
| C7 | `onLoadIntercept`"语义文档待读 → 未验证" | 加载 url 前**同步**触发，回调返回前导航挂起，返回 `true` 阻止；回调里禁止直接调用 `loadUrl`/`refresh` 等，需 `setTimeout` 延后〔arkts-basic-components-web-events、web-event-sequence〕 | 语义已有依据；是否对 iframe 导航触发仍 `UNVERIFIED`（V-07） |
| C8 | 安全存储"Asset Store Kit / HUKS，官方文档待核" | Asset Store Kit 用于密码、Token 等短敏感数据，AES256-GCM，在可信执行环境里加解密〔asset-store-kit-overview〕 | 已核，同步凭据与 AI Key 用 Asset Store Kit |
| C9 | 同层渲染"未读正文，未验证" | 有文档：`enableNativeEmbedMode(true)` 开启，默认关闭〔web-same-layer〕 | 仍是备选，不进首版 |
| C10 | （新）HAP 内 so 是否压缩 | `module.json5` 的 `compressNativeLibs` 打包 HAP 时缺省 **false**（不压缩）；HarmonyOS 7.0+ 支持"免解压"，从包内直接映射加载；应用市场会对上架包再压缩，下载大小两种配置基本持平〔module-configuration-file、best-practices/bpta-decrease-pakage-size〕 | 体积估算：HAP 增量 ≈ so 原始大小；下载增量 ≈ so 压缩后大小（见 V-02 体积） |
| C11 | （新）SchemeHandler 只用于自定义 scheme | `setWebSchemeHandler('https', handler)` 也能拦截 https 请求〔web-scheme-handler〕 | `https://appassets.local` 可改用 SchemeHandler（能读 POST 体），不必另起自定义 scheme；行为待 V-05 真机确认 |

### MCP 未收录、保留原引用的页
`agc-help-clouddebug-price-*`、`agc-help-clouddebug-restriction-*`、`agc-help-clouddebug-applyequip-*`、`agc-help-cloudtest-*`（性能/稳定性/UX/兼容性标准）、`agc-help-release-app-prepare`、`50104`（审核指南）：MCP 检索只返回 AGC 的 FAQ/简介页，未返回这些页。它们仍以 `docs/audit/docs-cache/`（官方文档站接口读取）为依据，未经 MCP 二次核对。

### 仍未验证（文档没写，需真机）
module Worker / WASM / `crypto.subtle` / `isSecureContext` 在 `https://appassets.local`（拦截提供）下的行为（V-06）；`permission` 对 iframe 的匹配对象（V-07）；Rust 目标代码链进 NDK so 后的运行（V-03）；RDB 的 JSON1/`INSTEAD OF`（V-09）；onFirstContentfulPaint 对拦截页是否触发（V-15）。
