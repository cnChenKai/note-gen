# 技术验证计划（VERIFICATION-PLAN）

版本：2026-12-16　配套：`docs/ARCHITECTURE.md`（条目号对应）　基线：HarmonyOS 7.0 = API 26.0.0

## 0. 用法

- 每项验证有：**编号、要验证的假设、方法、通过标准、环境、是否需要云真机、依赖、需要用户做什么**。
- 通过标准里"官方"表示取自华为官方文档（见 ARCHITECTURE §8.1）；"草案"表示本项目暂定，V-15 基线后修订。
- 结论只在"通过标准"满足后，才能把代码里的 `UNVERIFIED` 注释去掉（AGENTS.md）。
- 记录：结论汇总写 `docs/VERIFICATION-RESULTS.md`；需要大量日志/截图的项另开 `docs/audit/verify/V-xx.md`（命令、日志、截图/数据、结论、日期、设备型号与系统版本）。
- **暂缓规则（用户 2026-12-16）**：暂无实体平板，验证**以手机为主**。标「**暂缓**」的部分（平板、电脑/2in1 形态，实体键盘、悬浮键盘、手写笔）不阻塞其他项，不再向用户询问实体平板；平板的窗口宽度自适应只用云真机或窗口缩放做基础检查。用户手机能否接真机调试、型号与系统版本，到需要时再问。
- **复核**：2026-12-16 已用官方知识 MCP 复核本计划全部 `[文档:…]` 引用，更正见 `docs/VERIFICATION-RESULTS.md`「MCP 复核记录」。
- 云真机共性限制（官方）：免费 360 分钟/天，每次 ≤ 20 分钟（可延长到 40）；单机同账号最多同时 2 台；"一帧多屏" 2–4 台；不支持文件管理；**只收 release 签名的包**（云调试 FAQ，MCP 复核 C12；另一页限制说明写 debug/release 都可，按更严格的执行）；线上机型只有直屏手机、折叠屏、平板，**无 PC/2in1**（C13）。要先登录并上传已签名 HAP，**这些步骤需要用户操作**。

## 1. 总览（顺序与依赖）

| 阶段 | 项 | 目的 | 本地 | 云真机 | 先决条件 |
|---|---|---|---|---|---|
| A 构建链 | V-01 V-02 V-04 | Rust 能否编到 ohos、核心能否单测 | 是 | 否 | 用户批准安装 Rust |
| B 封装 | V-03 | Rust → N-API → HAP 能否在真机运行 | 构建 | **是（手机）** | A 通过；签名；用户登录 |
| C ArkWeb | V-05 V-06 V-07 V-08 | 离线加载、能力矩阵、桥安全、桥吞吐 | 构建 | **是（手机；平板/PC 暂缓）** | 已有原型可扩展，不依赖 A |
| D 数据 | V-09 V-10 V-11 | SQLite 一致、崩溃安全、与桌面互通 | 是（引擎在桌面先验） | 是（设备文件系统） | A（Rust 引擎）；V-11 需桌面样本 |
| E 体验 | V-12 V-13 V-14 V-15 V-16 V-17 | IME、窗口、内存、性能、后台、文件授权 | — | **是（手机）；实体键盘/手写笔/平板暂缓** | C |
| F 能力 | V-18 | OCR/语音/分享/通知/权限 | — | 是（手机） | C |
| G 对照与上架 | V-19 V-20 V-21 | Tauri OHOS 对照、云真机摸底、上架预演 | 部分 | 是 | — |

建议先做 **C 组（V-05、V-06、V-07）与 A 组并行**：C 组只需要已有原型 + 一台云真机，A 组只需要装 Rust。两组任一失败都会改变路线，所以越早越好。

---

## 2. A 组：构建链

### V-01 Rust 交叉编译到 `aarch64-unknown-linux-ohos`（Windows 主机）
- **假设**：安装 Rust 并添加目标后，用 SDK 自带 clang 作链接器，可在 Windows 上产出 ohos 目标的静态库/动态库。（依据 [外部:rustc book openharmony 页]；华为文档无 Rust 条目。）
- **方法**：①（用户批准后）安装 rustup（用户目录），`rustup target add aarch64-unknown-linux-ohos`；②写 `.cargo/config.toml`，linker 指向 SDK `sdk\default\openharmony\native\llvm\bin\clang.exe` 的 `.cmd` 包装（`-target aarch64-linux-ohos --sysroot=…\native\sysroot -D__MUSL__`，参数取自 rustc book 的 shell 脚本）；③`cargo build --target aarch64-unknown-linux-ohos --release` 编一个导出 `extern "C"` 函数的 `cdylib` + `staticlib` hello world；④用 SDK 的 `llvm-readelf` 查 ELF 类型与架构。
- **通过标准**：产出 aarch64 ELF；`.cmd` 包装方案可复现，写成 `tools/rust-ohos-env.ps1`（仅进程内环境变量）。
- **环境**：本机；安装体积约 1–2 GB（含 target）；**不需要云真机**。
- **失败的含义/后手**：Windows 主机链路不通 → 试 WSL 内用 Linux 版 SDK（本机 SDK 为 Windows 版，需另下，>2 GB 先报告）；仍不通 → 路线 B 的 Rust 核心改为 TS/ArkTS 或评估 A。
- **需要用户**：批准安装 Rust（见 ARCHITECTURE §13-1）。

### V-02 核心 crate 的依赖闭包能否编过
- **假设**：去掉 tauri 与桌面插件后，`notegen-core`（crypto、search、backup、ai-client、db/kv）依赖闭包在 ohos 目标可编：ring 0.17.14、`sqlx`→libsqlite3-sys 0.30.1 bundled、`reqwest`（rustls）、tokio、zip、anydoc。（依据：`docs/audit/rust-crates.md` 的源码阅读，**无真编译**。）
- **方法**：新建 `core/` 工作区（只含上述 crate、`default-features=false`、reqwest 仅 rustls）；设 `CC_aarch64_unknown_linux_ohos` 等；`cargo build --target …`；逐个记录失败 crate 与原因；对 reqwest 记录根证书来源（webpki-roots 或 rustls-native-certs）。
- **通过标准**：全部编过；或失败项有明确替代（记入 `rust-crates.md` 的"实测"列）。
- **环境**：本机；**不需要云真机**。依赖 V-01。

### V-04 核心的宿主侧单元测试与黄金向量
- **假设**：纯逻辑 crate 能在 Windows 本机 `cargo test` 通过，并与桌面原实现输出一致。
- **方法**：对 `self_hosted_crypto`（加解密、packed 格式、sha256、Argon2id/包裹）、`self_hosted_files`（UUIDv5 对象 ID、`validate_relative_path`、大小写折叠）、`vector_search`（f64 小端编码、余弦）、`backup_manager`（manifest）写向量测试；向量用 Node 对照实现或上游 Rust 原函数在桌面生成（`data-and-sync.md §B6` 的 G4–G6）。
- **通过标准**：全部向量逐字节一致（含大小写折叠的 Unicode 边角：Rust `to_lowercase` vs JS）。
- **环境**：本机；不需要云真机。依赖 V-01。

---

## 3. B 组：封装

### V-03 Rust → C++ N-API 薄壳 → HAP → 真机调用
- **假设**：HAP 可以带一个 native 模块（`libentry.so`），其中链接 Rust 静态库，ArkTS `import nativeModule from 'libentry.so'` 能异步调用并通过 threadsafe function 回到 JS 线程。（依据 [文档:use-napi-process]、[文档:napi-guidelines]（线程约束）；预构建库接入与 SONAME 要求 [文档:build-with-ndk-prebuilts]〔MCP 复核 C2〕。Rust 生成的目标代码经 NDK CMake 链接后能否在真机加载与调用，文档没写 → **未验证**。）
- **方法**：①在 `harmony/` 工程新增 native 模块（CMake 构建 [文档:build-with-ndk-cmake]），把 V-02 的 **staticlib**（`libcore_v02.a`，后续为 `libnotegen_core.a`）用 `add_library(... STATIC IMPORTED)` + `target_link_libraries(entry PUBLIC libace_napi.z.so …)` 链进 `libentry.so`（SONAME 由 CMake 设置）；`llvm-readelf -d` 检查 SONAME 与 NEEDED；②导出 `ping()`、`echoBytes(ArrayBuffer)`、`slowTask(ms)`（核心线程池 sleep 后用 `napi_threadsafe_function` 回调）；③`hvigorw assembleHap`，检查 HAP 内 `libs/arm64-v8a/` 是否含 `libentry.so`，记录 HAP 大小（`compressNativeLibs` 缺省 false，so 不压缩存储 [文档:module-configuration-file]〔C10〕）；④签名后经云调试安装到手机。
- **通过标准**：真机上 `ping` 返回；`echoBytes` 1 MB 往返无拷贝崩溃；`slowTask` 回调到 JS 线程；应用退到后台再回来不崩；`Cpp Crash` 0。
- **环境**：本机构建 + **云真机（手机，云调试）**。
- **需要用户**：①在华为开发者中心建应用、申请**发布证书与发布 Profile**（步骤见 `docs/SIGNING-STEPS.md`）；②登录云调试并占用设备；③批准超出免费额度的费用（若发生）。
- **依赖**：V-01、V-02。

---

## 4. C 组：ArkWeb

### V-05 离线加载真前端；零联网
- **假设**：用 `onInterceptRequest`（或 `SchemeHandler`）从 `rawfile` 提供 `upstream/out` 全部资源，首页与 `core/main`/`mobile/*` 页面能完整渲染；基础功能零外部请求。（依据 [文档:web-resource-interception-request-mgmt]、[文档:web-scheme-handler]、[文档:web-page-loading-with-web-components]。）
- **方法**：①`tools/sync-web.ps1` 把真前端放进 `rawfile/web`；②拦截函数对 `https://appassets.local/` 返回本地文件，**对其它 origin 的请求记日志并拒绝**；③垫片中 `track_analytics_event` 等返回空；④设备开飞行模式，清空应用数据，冷启动；⑤执行脚本化场景：新建笔记→输入→保存→重启→仍在→搜索→备份导出。⑥记录 `hilog` 中拒绝的外部请求列表。
- **通过标准**：场景全过；外部请求（非 appassets.local）在基础场景中为 0（AI/同步类功能除外）；首页无白屏（云测试"白屏"检测项为通过 [文档:agc-help-cloudtest-compatibilitytest-0000002289534101]）。
- **环境**：本机构建 + **云真机（手机）**；平板**暂缓**；飞行模式是否能在云设备上开启受"设置权限"限制（只开放部分设置，见 [文档:agc-help-clouddebug-restriction-0000002289516741]）——若不能，则以"拦截层拒绝一切外联并记日志"代替。
- **依赖**：无（可立即做）。

### V-06 ArkWeb 能力矩阵（自定义 origin 下）
- **假设**（全部**未验证**）：M144 内核下，`https://appassets.local` 页面能用：module Worker（`/markdown-lexer.js`）、经典 Worker（`/plugin-runtime.js`，875 KB，含内嵌 WASM）、`WebAssembly`、`crypto.subtle`、`isSecureContext`、`localStorage` 与重启后持久化、`IndexedDB`、`navigator.clipboard`（读需 `READ_PASTEBOARD` [文档:web-clipboard]）、`getUserMedia`+`MediaRecorder`（需 `MICROPHONE` [文档:web-rtc]）、Web Speech、`visualViewport`、CSS `@property`/`:has()`/`color-mix`/`@layer`/`dvh`。
- **方法**：用已有 `harmony/shim/diag.html`（扩展：真实创建 module Worker、跑 WASM、`subtle.digest`、`MediaRecorder.isTypeSupported`、重启后读 `localStorage`），在每种设备形态上运行，结果导出为 JSON。
- **通过标准**：每项为"可用"，或有已核实的回落（`markdown-lexer-async.ts` 失败回主线程；`speech/capabilities.ts` 能力检测回落）。`crypto.subtle` 不可用则整个 S3/应用锁/同步签名受影响，需改 origin（改用 `SchemeHandler` + 标准化 scheme）重测。
- **环境**：**云真机（手机）**；平板、PC **暂缓**。
- **依赖**：无。

### V-07 桥安全：来源校验与 URL 白名单
- **假设**：①`javaScriptProxy` 的 `permission` 能阻止非 `appassets.local` 页面调用桥；②插件沙箱 `iframe`（`sandbox="allow-scripts"`、`srcdoc`/`blob:`）**不能**调用桥，或能被我们阻止——官方写明代理对象会注入所有 frame 包括 iframe [文档:arkts-basic-components-web-attributes]〔MCP 复核 C4〕，所以要测的是 `permission` 对 iframe 按哪个 URL 匹配；③`onLoadIntercept`（导航前同步触发，返回 true 阻止 [文档:arkts-basic-components-web-events]〔C7〕）可阻止主框架导航到外站，并记录它对 iframe 导航是否触发；④越权命令被 CommandRouter 拒绝并记日志。（依据 [文档:web-in-page-app-function-invoking]；iframe 的 `permission` 匹配对象与 `onLoadIntercept` 的 iframe 行为**未验证**。）
- **方法**：测试页集合——(a) 本地合法页；(b) 通过 `onInterceptRequest` 伪造的另一 origin（如 `https://evil.local/`）页；(c) 合法页内嵌 `iframe srcdoc`/`blob:`/跨 origin；(d) 合法页内 `location = 'https://example.com'`；(e) 合法页调用白名单外命令、`../` 路径、`ATTACH DATABASE`、`http://` 非配置主机。
- **通过标准**：(b)(c)(d)(e) 全部被拒绝，并在 `hilog` 有审计行；(a) 正常。
- **环境**：**云真机（手机）**；日志导出（云调试支持查看和导出系统/应用日志 [文档:agc-help-clouddebug-introduction-0000002254916514]）。
- **依赖**：无。

### V-08 桥吞吐与延迟
- **假设**：`javaScriptProxy`（Promise）适合小消息，`MessagePort` 适合二进制与流；AI 流式 100 chunk/s 与 10 MB 文件读写不卡 UI。
- **方法**：基准页分别用两种通道发 64 B / 4 KB / 1 MB / 10 MB，各 200 次，记录 p50/p95 往返；模拟 SSE：核心每 10 ms 推 1 个 200 B chunk，持续 60 s，统计丢包与主线程长任务（`PerformanceObserver('longtask')`）。
- **通过标准**（草案）：1 MB 往返 p95 ≤ 50 ms；流式无丢包，长任务 > 50 ms 的次数 ≤ 每分钟 3 次。
- **环境**：**云真机（手机）**；平板**暂缓**。依赖 V-03（核心）或先用 ArkTS 空实现测通道本身。

---

## 5. D 组：数据

### V-09 SQLite 引擎一致性（S1 vs S2）
- **假设**：上游 `initAllDatabases()` 在 Rust 内嵌 SQLite 上产出的 `sqlite_master` 与桌面一致；系统 `relationalStore` 对 JSON1、触发器（含 `INSTEAD OF`）、`VACUUM INTO`、窗口函数、表达式部分索引的支持**未验证**。（依据 [文档:data-persistence-by-rdb-store] 仅确认事务/索引/视图/触发器/外键/参数化查询、系统默认 WAL+FULL。）
- **方法**：①开发机：用 Node 或 Rust 跑 `docs/audit/schema.sql` 全量 + 特性探针（`json_each/json_extract/json_set/json_valid`、`ON CONFLICT DO UPDATE`、`RETURNING`、`row_number() over`、`WITHOUT ROWID`、`INSTEAD OF` 视图触发器、`VACUUM INTO`、`PRAGMA foreign_keys`、`lower()` 对非 ASCII）；②设备：同样的探针经 S1（Rust）与 S2（`relationalStore.executeSql`）各跑一遍，输出 `select sqlite_version()` 与 `PRAGMA compile_options`；③再跑上游真实建库序列（用前端调试页触发）。
- **通过标准**：S1 全部通过且 `sqlite_master`（表、索引、触发器文本）与桌面一致；S2 记录每项通过/失败（决定它能否作退路）。
- **环境**：开发机（S1 先验）+ **云真机（手机）**。依赖 V-02。

### V-10 崩溃安全与原子写
- **假设**：`tmp → fsync → rename`、SQLite WAL 在鸿蒙文件系统上保证断电/杀进程不损坏。
- **方法**：核心内置"故障注入"开关：在 `store` 保存、笔记保存、数据库事务的每个阶段 `abort()`；循环 1000 次后重启校验：`store.json` 可解析且为旧或新版本之一、笔记完整、`PRAGMA quick_check` = ok、无残留临时文件被误读。另测：写入中途应用被系统强杀（后台、内存压力）。
- **通过标准**：1000 次 0 损坏；恢复流程（journal recover）全部通过；稳定性 1 小时 Cpp/JS Crash 0（官方）。
- **环境**：**云真机（手机）**；真正的"断电"无法在云真机做，记为已知缺口。依赖 V-03。

### V-11 与桌面版互通（黄金样本）
- **假设**：条目 5 的"必须字节兼容清单"（`data-and-sync.md §B3.3` 12 项）全部成立。
- **方法**：①**用户在桌面版**导出样本：一个含中英文/表情/长路径/大小写冲突路径的工作区；`.ngbackup`；一份 `.data/*`（用 WebDAV 后端同步一次得到）；自托管同步的向量（用测试服务器或离线构造）；②鸿蒙端：导入 `.ngbackup`；打开 `note.db` 跑建库序列；读取 `.data/*` 验证解析；跑 V-04 向量；③反向：鸿蒙创建内容 → 导出备份 → 桌面版还原 → 比对；④WebDAV 双向同步冒烟（桌面 ↔ 鸿蒙），需要一个双方都可达的 WebDAV 服务（用户提供或用公网服务）。
- **通过标准**：G1–G8 全部通过；双向同步后两端文件树与记录一致；`syncedFileShas` 键差异不触发误判（或有处理）。
- **环境**：本机 + **云真机（手机）**；需要用户的桌面 NoteGen 与 WebDAV 服务。
- **依赖**：V-04、V-09。

---

## 6. E 组：体验

### V-12 输入法、选区与软键盘（Tiptap / CodeMirror / 画布文字）
- **假设**（**未验证**）：拼音组合输入、候选窗、光标位置、撤销、粘贴、软键盘避让（Resize/Offset 模式 [文档:web-docking-softkeyboard]）、悬浮键盘（平板）、外接键盘快捷键均正常；`use-mobile-caret.ts`、`mobile-viewport.tsx` 依赖的宿主事件 `notegen:android-ime` 等需要由宿主提供。
- **方法**：脚本化清单（拼音输入 200 字、长按选词、拖拽选区手柄、拖动光标、IME 候选条、中英混输、粘贴富文本、撤销/重做、全选、Ctrl 系快捷键）；页内记录 `compositionstart/update/end`、`beforeinput`、`selectionchange` 序列与 `visualViewport` 尺寸；对 3 种避让模式各跑一遍。
- **通过标准**：无丢字/重复/光标跳变；输入时延 p95 ≤ 100 ms（草案）；光标始终在可视区。
- **环境**：**云真机（手机）**，云调试允许"切换输入法"[文档:agc-help-clouddebug-restriction-0000002289516741]，但远程输入真实度需对比；用户手机可接真机调试时优先用它。平板、外接键盘、悬浮键盘、手写笔**暂缓**。

### V-13 窗口、断点、分屏与返回键
- **假设**：窗口尺寸变化（旋转、分屏、自由窗口缩放）能传到页面并触发"手机/双栏/三栏"切换而不重载；系统返回键能转发给页面/`Navigation` 栈。（官方：自由窗口可缩放、需用断点适配 [文档:freeform-window-overview、application-adaptation-freeform-window、window-mode-overview]；栅格断点 [文档:arkts-layout-development-grid-layout]。）
- **方法**：宿主监听窗口尺寸事件（API 以文档为准，先读 `window-lifecycle`/窗口尺寸章节）并向页面 `emit`；页面按宽度选界面；在平板上做竖屏/横屏/左右分屏/自由窗口（开启"自由多窗/电脑模式"）拖拽宽度跨过 600/840 vp；折叠屏展开/折叠。
- **通过标准**：切换不重载页面；未保存内容与光标保留；折叠屏"输入一致""任务连续"（官方检测项）通过；返回键行为符合预期。
- **环境**：手机旋转/分屏 + **窗口缩放的基础检查**（云真机上的平板或折叠屏若在免费额度内可选，否则用手机分屏/自由窗口宽度变化代替）；平板自由窗口、电脑模式、PC 形态**暂缓**。

### V-14 内存与 Web 实例
- **假设**：单个 Web 组件稳定内存可接受；官方称每个约 200 MB [文档:web-offline-mode 第 13 行]；导航壳切换页面时复用同一个 Web 实例。
- **方法**：DevEco Profiler（含 ArkWeb 分析 [文档:ide-profiler-arkweb]）连接云设备（若云调试不支持 Profiler 连接，则用应用内内存采样日志 + 云测试性能报告的内存项）；场景：空应用 / 首页 / 10 万字笔记 / 1 万文件树 / 同时打开画布；对比 1 与 2 个 Web 实例；后台 5 分钟峰值。
- **通过标准**：前台峰值 ≤ 1500 MB、后台 ≤ 800 MB（官方建议）；稳定态草案见 ARCHITECTURE §8.2；无随时间增长（稳定性"内存泄漏"检测项通过）。
- **环境**：**云真机（手机）**；平板/PC **暂缓**。

### V-15 性能基线（冷启动、首帧、滚动、输入、长文档）
- **假设**：见 ARCHITECTURE §8.1（官方）与 §8.2（草案）。
- **方法**：①冷启动：`HiAppEvent` 启动耗时事件 [文档:hiappevent-watcher-app-launch-event] + 页内 FCP/LCP 与"可输入"打点；②滚动：5000 项文件树、长笔记；③输入时延：Event Timing；④长文档：1 万/10 万/100 万字；⑤**提交云测试"自定义测试 → 性能"**（手机；官方指标：冷启动响应 ≤ 250 ms、加载完成 ≤ 6300 ms、点击 ≤ 250 ms、滑动 ≤ 180/150 ms、最大连续丢帧 ≤ 4、卡顿率、内存、后台 CPU < 10%），保存报告。
- **通过标准**：官方各项通过；草案项记录数值，作为后续回归基线（写入 `docs/audit/verify/V-15.md`）。
- **环境**：**云真机（手机，云测试 + 云调试）**；平板/折叠屏手动项**暂缓**。云测试赠送 600 分钟/天（仅优惠机型）[文档:agc-help-cloudtest-price-0000002254933346]。

### V-16 后台与恢复
- **假设**：退后台 30 s/5 min/30 min 再回来，编辑内容与滚动位置保留；Web 渲染进程被回收时能恢复（`onRenderExited`，[SDK] 接口存在，语义**待读**）；数据库与键值不损坏。
- **方法**：脚本化切后台/回前台；在后台内存压力下（云测试稳定性长时遍历）观察 `Freeze/Crash`；生命周期事件对照 [文档:uiability-lifecycle、window-lifecycle]；`onRenderExited` 触发后自动重建并恢复草稿。
- **通过标准**：全部恢复；后台 CPU < 10%（官方）。
- **环境**：**云真机**。依赖 V-05。

### V-17 用户目录授权与文件访问
- **假设**：用户经 Picker 选择的工作区目录可持久授权（`persistPermission`，需 `ohos.permission.FILE_ACCESS_PERSIST`，卸载即清除）[文档:file-persistpermission]，并能被 Rust 核心读写；文件变更监听可行或可用扫描替代。**核心经 URI 访问文件的方式（路径/文件描述符）未验证**。
- **方法**：Picker 选目录 → 持久化 → 重启激活 → 递归读写 1 万文件；Rust 侧用 fd/路径访问；监听或轮询变化；大小写与 NFC 文件名行为。
- **通过标准**：重启后仍可访问；读写成功；10 万次 stat 时间可接受。
- **环境**：云调试"**不支持文件管理**"[文档:agc-help-clouddebug-restriction-0000002289516741]，Picker 可见文件有限 → 用户手机可接真机调试时用它做目录授权；否则云真机只验证应用沙箱内路径，目录授权部分记为"待真机"。

---

## 7. F 组：系统能力

### V-18 OCR、语音、分享、通知、权限
- **假设**：Core Vision 文字识别 [文档:core-vision-text-recognition]、Core Speech Kit 语音识别（短语音 ≤ 60 秒、长语音 ≤ 8 小时 [文档:speechrecognizer-guide]）与文本转语音（≤ 10000 字符 [文档:texttospeech-guide]）、Share Kit、Notification Kit 可经 CommandRouter 暴露给前端；`getUserMedia`/`MediaRecorder` 与系统语音二选一或并存。
- **方法**：每项先读完整官方文档并记录语言、离线能力、设备限制；做最小 demo；经 `ohos:*` 命名空间暴露；权限弹窗与拒绝路径测试。
- **通过标准**：每项的功能、拒绝授权、无网络、后台各路径行为可预期；权限声明与隐私政策一致。
- **环境**：**云真机（手机）**；麦克风类在云设备上可能不可用（需确认），不可用则标"需实体设备"。

---

## 8. G 组：对照、摸底、上架预演

### V-19 Tauri OHOS 分支 2 天限时对照（可选，需用户批准）
- **假设**：上游分支 + NoteGen 前端能在 API 26.0.0 真机跑起来；三端形态可用。
- **方法**：`cargo install tauri-cli --git https://github.com/tauri-apps/tauri --branch feat/open-harmony`（及 `ohrs`）；以 `richerfu/tauri-demo` 为模板，把 `compatibleSdkVersion` 改 `"26.0.0"`，放入 NoteGen 前端（`frontendDist`）；记录构建报错、能否装机、IPC 是否通、ArkWeb 能力（JS 代理白名单/请求拦截）能否访问。限时 2 天。
- **通过标准**：回答 4 个问题：能否构建（Windows 主机）？能否在 26.0.0 真机运行？三端形态如何？ArkWeb 细粒度能力能否暴露？**不要求通过**；只作为路线 B 失败时的后手判据。
- **环境**：本机（需 V-01 的 Rust）+ 云真机（手机）。**需要用户批准**。

### V-20 云真机摸底
- **假设**：云调试/云测试能覆盖手机、折叠屏、平板；PC/2in1 **未验证**。
- **方法（需用户操作）**：登录华为开发者联盟 → 应用管理 → 选择项目 → "质量和运维 > 云调试"；在"筛选条件"里把"设备形态"的全部取值截图；记录每种形态的优惠机型数量、系统版本（是否有 HarmonyOS 7.0/API 26.0.0）、分辨率；查看云测试的设备清单。
- **通过标准**：得到"形态 × 系统版本 × 是否优惠 × 空闲度"表，写入 `docs/audit/verify/V-20.md`；明确 PC/2in1 有无。
- **环境**：浏览器登录（**用户操作**；我只能在用户接管后读取页面，不会输入凭据）。

### V-21 上架预演（云测试"上架测试"）
- **假设**：最小可运行 HAP 能通过云测试的兼容性/稳定性/性能/功耗/UX/隐私测试的基线；审核 3.5 条的风险通过原生能力清单缓解。
- **方法**：对 V-05/V-03 产出的签名 release 包，提交"上架测试"（默认勾选兼容性、稳定性、性能、功耗、UX、隐私 [文档:agc-help-cloudtest-introduction-0000002255036400、agc-help-cloudtest-releasetest-0000002289646673]）；预置条件里不需要登录账号；阅读报告并归档。
- **通过标准**：各专项无"不通过"项（官方标准见 ARCHITECTURE §8.1）；隐私测试覆盖隐私政策与权限；UX"大屏体验"（平板）**暂缓**到有平板时。
- **环境**：**云测试（手机；折叠屏/平板暂缓）**；**需要用户的账号、签名与费用确认**；产出写入 `docs/PUBLISH.md`。

---

## 9. 汇总：哪些验证需要云真机

| 项 | 云真机 | 设备形态 | 为什么 |
|---|---|---|---|
| V-01 V-02 V-04 | 否 | — | 构建/单测 |
| V-03 | **是** | 手机 | 真机装载 native 模块 |
| V-05 V-06 V-07 V-08 | **是** | 手机（平板/PC 暂缓） | ArkWeb 行为与桥 |
| V-09 | 是 | 手机 | 设备 SQLite/文件系统 |
| V-10 | 是 | 手机 | 崩溃/强杀；断电做不了 |
| V-11 | 是 | 手机 | 互通（另需桌面样本） |
| V-12 | 是（部分） | 手机 | IME；平板、悬浮键盘/外接键盘/手写笔暂缓 |
| V-13 | 是（基础） | 手机分屏/窗口缩放；平板暂缓 | 窗口/分屏 |
| V-14 V-15 V-16 | 是 | 手机（云测试性能仅手机）；平板暂缓 | 指标 |
| V-17 | 部分 | 手机 | 云调试无文件管理；目录授权待用户手机真机 |
| V-18 | 是（部分） | 手机 | 麦克风等外设可能不可用 |
| V-19 | 是 | 手机 | 对照 |
| V-20 | 登录控制台 | 全部 | 摸底 |
| V-21 | **是（云测试）** | 手机（折叠屏/平板暂缓） | 上架预演 |

## 10. 费用与配额（官方）
- 云调试：优惠机型每天 360 分钟免费（所有项目与设备累加），单次免费 ≤ 20 分钟，可延长一次到 40 分钟；超出 1 元/分钟，套餐 600 分钟/年 480 元、6000 分钟/年 3600 元；调试高峰 13–23 点，建议 8–12 点 [文档:agc-help-clouddebug-price-0000002255019568、agc-help-clouddebug-applyequip-0000002254916518]。
- 云测试：赠送 600 分钟/天（仅优惠机型）；套餐同价 [文档:agc-help-cloudtest-price-0000002254933346]。
- **任何付费或超出免费额度的使用，先征得用户同意。**

## 11. 需要用户参与的步骤（汇总）
1. 批准安装 Rust 工具链（V-01 起）。
2. 创建/确认 AppGallery Connect 应用、调试签名；登录云调试/云测试；占用设备（V-03 起）。
3. 在桌面 NoteGen 上生成黄金样本，并提供一个可达的 WebDAV 服务（V-11）。
4. 在控制台截图设备形态清单（V-20）。
5. ~~V-19~~ 已批准（限时 2 天）；实体平板/键盘/手写笔：用户答复暂无，相关项**暂缓**，不再询问。
6. ~~官方知识 MCP 复核~~：2026-12-16 完成。
