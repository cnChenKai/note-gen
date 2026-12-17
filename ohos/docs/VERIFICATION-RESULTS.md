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

探针 `core-v02` 的 `libcore_v02.so`，6 种配置（`core-v02/Cargo.toml` 的 `[profile.*]`，脚本 `core-v02/size-matrix.ps1`）。"strip 后"用 SDK `llvm-strip --strip-all`；"压缩后"为单文件 deflate（Optimal），近似应用市场下载增量。

| 配置 | opt | LTO | cgu | panic | 原始 | strip 后 | 压缩后 |
|---|---|---|---|---|---:|---:|---:|
| release（cargo 默认） | 3 | 关 | 16 | unwind | 17.35 MB | 12.61 MB | 5.87 MB |
| upstream（=上游 `[profile.release]`，strip=symbols） | s | thin | 1 | unwind | 10.14 MB | 10.14 MB | 4.73 MB |
| min-s（strip=true） | s | fat | 1 | unwind | 10.14 MB | 10.14 MB | 4.73 MB |
| min-z | z | fat | 1 | unwind | 9.86 MB | 9.85 MB | 4.88 MB |
| min-s-abort | s | fat | 1 | **abort** | 9.16 MB | 9.16 MB | **4.31 MB** |
| min-z-abort | z | fat | 1 | **abort** | 8.91 MB | 8.91 MB | 4.44 MB |

读法：
- `lto="fat"` 与 `thin` 在 `codegen-units=1` 时几乎无差（10.14 vs 10.14 MB）。
- `opt-level="z"` 原始小 3%，但**压缩后反而大 3%**（4.88 vs 4.73 MB）。下载看压缩后，`s` 更合适。
- `panic="abort"` 省约 1 MB（-10%）。代价：FFI 边界上 Rust panic 不能再被 `catch_unwind` 接住转成 JS 错误，会直接让应用进程崩溃（计入云测试 Cpp Crash）。**暂不启用**；V-03 探针里的 `ng_panic_test` 先在真机确认 unwind 能用，再定。
- hvigor 打包时默认会 strip native 库（`nativeLib.debugSymbol.strip` 缺省 true [文档:ide-hmos-hvigor-cpp]），所以 HAP 里看的是"strip 后"列。
- **HAP 增量估计（下限）**：≈ 10.1 MB（`compressNativeLibs` 缺省 false，so 不压缩存储）；**下载增量**：≈ 4.7 MB（应用市场再压缩）[文档:module-configuration-file、bpta-decrease-pakage-size]。

最大的依赖（`cargo bloat --crates`，release 配置，.text 共 8.3 MiB；cargo-bloat 自称"估算"）：

| crate | .text | 占比 |
|---|---:|---:|
| pdf_inspector | 1.6 MiB | 19.3% |
| [Unknown]（主要是 C：SQLite、ring 汇编等） | 1.4 MiB | 16.8% |
| lopdf | 830 KiB | 9.8% |
| anydoc | 779 KiB | 9.2% |
| std | 668 KiB | 7.9% |
| rustls | 407 KiB | 4.8% |
| regex_automata + regex_syntax | 495 KiB | 5.8% |
| sqlx_sqlite | 262 KiB | 3.1% |
| reqwest | 187 KiB | 2.2% |
| tokio | 150 KiB | 1.8% |
| ring | 149 KiB | 1.8% |
| calamine | 122 KiB | 1.4% |

**文档导入（anydoc + pdf_inspector + lopdf + calamine）约占 .text 的 40%**。首版范围里 Notion/docx/pdf 导入是"可延后"（ARCHITECTURE §11），建议核心把 `anydoc` 放在 `doc-import` feature 后面，首版不编入，可省约 3.3 MiB .text。

对比：上游前端构建产物 `upstream/out`（Next 静态导出）**35.93 MB 原始，816 个文件，zip 压缩后 10.53 MB**。Rust 核心（下限）约为前端的 28%（原始）/ 45%（压缩后）。

复现：`pwsh -File core-v02\size-matrix.ps1`（6 个配置约 26 分钟）；`cargo bloat` 需要把 `[lib] crate-type` 临时改成只有 `cdylib`（cargo-bloat 0.12.1 不接受多 crate-type），命令 `cargo bloat --target aarch64-unknown-linux-ohos --release --lib --crates -n 20`。

---

## V-11 准备：电脑版样本（2026-12-16，代用户经 Computer Use 导出）

- 电脑版：**NoteGen v0.40.1**（设置 → 关于；备份 `manifest.json` 的 `appVersion` 也是 0.40.1）。注意上游克隆是 0.41.0，两者有版本差。
- 样本位置（只在本机，`samples/` 已被 git 忽略，不提交）：
  - `samples/desktop/NoteGen备份/NoteGen-backup-1797399942482.ngbackup`（281,369 字节，"含工作区"）
  - `samples/desktop/NoteGen测试/`（测试工作区原件）
  - `samples/desktop/original-settings.md`（改动前从界面读到的原设置）
- 备份内容：`manifest.json`（`format: notegen-backup`、`version: 1`、`workspaceIncluded: true`、`workspaceWasCustom: true`）、`plugin-user-data.json`、`app-data/note.db`（507,904 字节）、`app-data/store.json`（127 个键，3.7 MB，其中 `githubReleasesCache` 占 2.9 MB）、`workspace/` 10 个文件。**不含 bm25.db**。
- 工作区文件（`tools/v11-inspect.py` 摘要，`.toolchain/v11-summary.json`）：

| 文件 | 谁生成 | 要点 |
|---|---|---|
| `Untitled.md` | NoteGen（新建笔记 + 输入；源码模式写表格/公式/图片链接） | 238 字节，含 `✈️`（U+2708 U+FE0F 保留） |
| `Untitled (1).md` | NoteGen（第二次新建，0 字节） | 重名时的命名规则样本 |
| `旅行✈️.md` | 脚本 | 文件名含 emoji（FE0F 保留） |
| `A/Readme.md`、`B/README.md` | 脚本 | 仅大小写不同（不同目录） |
| `café-nfc.md`、`café-nfd.md` | 脚本 | 同名不同 Unicode 规范化（NFC / NFD），NoteGen 文件树两个都显示 |
| `bom-crlf.md` | 脚本 | UTF-8 BOM + CRLF |
| `子目录/嵌套/深层笔记.md` | 脚本 | 中文多级目录 + 相对链接 |
| `assets/test-image.png` | 脚本 | 被 `Untitled.md` 引用的图片 |

- note.db：45 张表、66 个索引、32 个触发器；`user_version = 0`（**无 schema 版本号**，与审计一致）；备份里的副本 `journal_mode = delete`。非空表：`marks` 1、`tags` 1（用户原有的那 1 条记录和标签）、`activity_events` 2、`wiki_meta` 12 等。与上游 0.41.0 源码抽出的 `docs/audit/schema.sql` 比：共同 44 张；源码多 8 张（`bodies/chunks/postings/sources` 属 bm25.db，`chat_schedules`、`wiki_pending_uploads`、`wiki_sync_identity`、`workspaces` 为 0.41 新增）。→ 互通测试要覆盖"旧版库 → 新版建库代码重放"的迁移。
- **没做的步骤**（会写进用户真实数据库，按边界跳过）：新建记录、标签、画布、AI 对话。所以本样本的 note.db 只有用户原有的 1 条记录；记录/标签/画布/对话的黄金样本需另行在独立环境生成（例如 V-11 后续用一个干净的 NoteGen 数据目录）。
- **副作用与恢复**（全部已核对界面）：
  - 工作区：改到测试目录 → 已"重置为默认路径"，并从"历史路径"删掉测试目录；界面显示"本地工作区: 默认工作区"，下拉里只剩"选择工作区目录"（与改动前一致）。
  - 备份目录：设到 `NoteGen备份` → 已"清除"，界面回到"尚未选择备份目录 / 还没有成功备份 / 自动备份 关闭 / 保留 10 份"（与改动前一致）。
  - **一次误操作**：第一次在文件夹对话框里按回车，误把 `C:\Users\yxxck\Documents` 选成了工作区（约 1 分钟）。随即重置为默认并删掉这条历史。检查 Documents 根目录修改时间仍为 12-03，15 分钟内没有 NoteGen 新建的文件。
  - 留下的小痕迹：首页"活跃度"里 12-16 多了 1 次写作活动（`activity_events` +1）；AI 对话面板的"关联文件"显示 `Untitled (1).md`（只是界面状态）。用户原有记录、标签、同步（本地存储）、AI 模型、账号都没动。
- 安全：`store.json` 与 `.ngbackup` 可能含明文 token/apiKey（上游设计，见 ARCHITECTURE §4.5-6）。样本不入库；V-11 用完建议删除 `samples/desktop/`。

---

## V-03 Rust → N-API → HAP → 真机 — 通过（云真机 Mate 90，HarmonyOS 7.0.0.130，API 26）

- **真机结果（2026-12-16 云调试第 1 次，截图 `docs/audit/device/run-01/01~07`）**：release 签名包装上即自动启动，屏幕逐项：
  - `PASS ping=42`；`PASS selfTest 57ms`（ring SHA-256、sha2、AEAD、Argon2、X25519+HKDF、UUID、SQLite、reqwest 构造、zip、anydoc 全部在设备上跑通）；`PASS panic caught by catch_unwind=1`；`PASS echoBytes 1MB avg 1.35ms`（SHA-256 与主机一致）。
  - `slowTask`：Rust 自建线程里跑 300 ms，回调经 `napi_threadsafe_function` 回到 JS 线程（`onJsThread=true … rust cb ran off JS thread`）。
  - `sqliteProbe`（V-09 设备侧）：有输出，编译选项与主机一致（`COMPILER=clang-15.0.4`、`DEFAULT_SYNCHRONOUS=2` 等）；DDL 重放 133 条、跳过 12 条插值语句，失败项与主机相同（duplicate column、memories 两个索引）。
  - 切后台再从多任务回来：界面与结果原样保留，未崩。
  - 多任务卡片上的应用名显示 **"轻萃"**（中文系统）。
- 结论：路线 B 的"Rust 核心 + N-API 薄壳"在 HarmonyOS 7 真机上成立；`panic=abort` 不需要（`catch_unwind` 可用），维持 V-02 的建议。
- 未做：hilog 文本导出（云调试 HiLog 页按关键字过滤不到 ArkTS `console.info` 行，且日志流落后设备时间约 10 分钟；本次以屏幕截图为证，下次换 `hilog` 域/标签过滤再试）。

- 工程：`probes/v03-napi/`（独立探针工程，不动 `harmony/` 原型）。
  - Rust：`probes/v03-napi/rust/`，crate `ng-v03`，**staticlib**，依赖 `core-v02`（完整 V-02 依赖集），导出 C ABI：`ng_ping`、`ng_selftest`（逐个调用 SQLite/ring/AEAD/Argon2/X25519/UUID/reqwest/zip/anydoc…，返回 JSON）、`ng_echo`（字节反转 + SHA-256）、`ng_slow_task`（**Rust 自建线程**里回调）、`ng_panic_test`（`catch_unwind` 能否接住 panic）。头文件 `entry/src/main/cpp/ng_core.h`。
  - C++ N-API 薄壳：`entry/src/main/cpp/napi_init.cpp`，导出 `ping/selfTest/panicTest/echoBytes(ArrayBuffer)/slowTask(ms, cb)`；`slowTask` 用 `napi_threadsafe_function` 把 Rust 线程的回调送回 ArkTS 线程，回调里报告是否在 JS 线程上。
  - CMake：`add_library(ngcore STATIC IMPORTED)` 导入 Rust 静态库，与薄壳链成 `libentry.so`；链接 `libace_napi.z.so ngcore unwind`（`unwind` 来自 `rustc --print native-static-libs` = `-lunwind -lc`）；加 `-Wl,--gc-sections -Wl,--exclude-libs,ALL`。
  - ArkTS：`entry/src/main/ets/pages/Index.ets` 启动即跑全部检查，逐行显示 PASS/FAIL。
- 本机结果（`tools/build-v03.ps1`，debug 与 `-Mode release` 都 `BUILD SUCCESSFUL`）：
  - HAP（release，未签名）10,968,396 字节；`libs/arm64-v8a/libentry.so` 9,688,424 字节（不压缩存储，已被 hvigor strip）+ `libc++_shared.so` 1,262,504 字节。
  - `libentry.so`：`SONAME libentry.so`（CMake 自动设置，满足官方预构建库 SONAME 要求）；`NEEDED` 只有 `libace_napi.z.so`、`libc++_shared.so`、`libc.so`；对外只导出模块注册函数（Rust 符号经 `--exclude-libs,ALL` 隐藏）。
  - 不加 `--exclude-libs,ALL` 时 `libentry.so` 为 12.9 MB（Rust 的 `#[no_mangle]` 符号全被导出，GC 删不掉）。**核心正式版要这样链接**。
  - ArkTS 编译通过 → `import nativeModule from 'libentry.so'` + `types/libentry/index.d.ts` 的写法被 hvigor 接受。
- 未完成（需要真机）：加载、`ping`、`selfTest`、1 MB `echoBytes`、`slowTask` 回到 JS 线程、`panicTest`、前后台切换不崩。**阻塞在签名**：见 `docs/SIGNING-STEPS.md`。
- 复现：`.\tools\build-v03.ps1 -Mode release`；签名 `.\tools\sign-hap.ps1 -InFile probes\v03-napi\entry\build\default\outputs\default\entry-default-unsigned.hap`。
- 依据：use-napi-process、use-napi-thread-safety、use-napi-about-arraybuffer、napi-guidelines、build-with-ndk-ide、build-with-ndk-prebuilts、ide-hmos-hvigor-cpp、js-apis-load-native-module、module-configuration-file（均经官方知识 MCP，`docs/audit/mcp-docs/`）。

---

## V-09 SQLite 引擎一致性 — S1 主机侧通过；设备侧已打进 V-03 探针，等签名

- 探针：`probes/v09-sqlite/`（rusqlite 0.32 → **libsqlite3-sys 0.30.1 bundled**，与 sqlx 0.8.6 链接的是同一份 SQLite C 源码）。主机运行：`cargo run --release -- ..\..\docs\audit\schema.sql <临时目录> <电脑版 note.db 副本>`，输出 `.toolchain/v09-host.json`。
- 引擎：**SQLite 3.46.0**；编译选项含 `ENABLE_FTS5`、`ENABLE_RTREE`、`DEFAULT_FOREIGN_KEYS`（外键默认开）、`DEFAULT_SYNCHRONOUS=2`（FULL）、`TEMP_STORE=1`、`THREADSAFE=1`。
- 功能探测全部通过：`json_each/json_extract/json_set/json_valid/jsonb`、`ON CONFLICT DO UPDATE`、`RETURNING`、窗口函数、`WITHOUT ROWID`、视图 + `INSTEAD OF` 触发器、外键级联删除、FTS5、R-Tree、`VACUUM INTO`、文件库切 WAL。
- `lower()` 只转 ASCII：`lower('ÄÖÜ ÉCOLE Straße')` = `ÄÖÜ École straße`。Rust `to_lowercase` 与 JS `toLowerCase` 是完整 Unicode。→ 依赖大小写折叠的比较不要在 SQL 里做（已在 V-04 测试向量清单里）。
- 上游 DDL 重放（`docs/audit/schema.sql`，133 条静态语句，另 12 条含 `${}` 插值跳过）：
  - 空库：109 条成功；24 条"失败"中 22 条是 `duplicate column name`（上游本来就用 try/catch 包着的 `ALTER TABLE ADD COLUMN`），2 条是 `memories` 的索引引用了只在插值语句里加的列。静态重放不等于上游真实建库（真实建库由前端 TS 在启动时执行，含插值语句），这里只证明引擎接受这些 SQL。
  - **电脑版 v0.40.1 样本库**（副本）：`quick_check = ok`、`foreign_key_check` 0 行；用 0.41.0 的 DDL 重放后新增 3 张表（`chat_schedules`、`wiki_pending_uploads`、`wiki_sync_identity`）+ 1 个索引 + 2 个触发器，`marks` 行数不变（1 → 1）；**第二次重放不再改变任何对象（幂等）**，失败项全是预期的 `duplicate column`。
- 设备侧：`ng_sqlite_probe(filesDir)` 已加进 V-03 探针（同一份 Rust 代码在设备上跑功能探测 + DDL 重放，`Index.ets` 显示 JSON），一次云调试同时覆盖 V-03 与 V-09 S1。S2（系统 `relationalStore`）对照仍待做，需真机。
- 依据：SQLite 行为来自 SQLite 自身与实测，非鸿蒙平台行为；设备上 `filesDir` 取法依据 app-sandbox-directory、js-apis-file-statvfs 示例（MCP）。

---

## V-04 核心宿主侧单元测试与黄金向量 — 通过（15/15；发现 1 处 Unicode 版本差）

- 工程：`core-v04/`。复现：`cd core-v04; cargo test --release -- --nocapture`（Windows 本机，Rust 1.100.1）；`cargo test --release --target aarch64-unknown-linux-ohos --no-run` 也能编出 ohos 测试可执行文件（设备上跑需 hdc shell，未做）。
- 上游代码怎么进来的（不是重写）：
  - `self_hosted_crypto.rs` **原文件直接编译**（`#[path]` 指向 `upstream/src-tauri/src/`）；`#[tauri::command]` 由 `core-v04/tauri-shim/`（一个什么都不做的同名过程宏）吃掉。上游改了自动跟上。
  - `self_hosted_files.rs`、`vector_search.rs`、`backup_manager.rs`、`backup.rs` 还连着 `AppHandle`/sqlx/store 插件，整文件编不了；把**纯函数原样复制**到 `src/portable_path.rs`、`src/vector_codec.rs`、`src/backup_read.rs`，再用 `upstream_text_unchanged` 测试逐段比对上游原文（16 段），上游一改测试就红。
- 黄金向量来自**独立实现**，不是用被测代码自己生成：
  - `tests/gen_vectors.py`（Python）：hashlib SHA-256、PyNaCl（libsodium）XChaCha20-Poly1305、argon2-cffi Argon2id、cryptography X25519+HKDF 包裹、`uuid.uuid5`、`unicodedata` NFC、`str.lower`。
  - `tests/gen_js.mjs`（Node 22.23.2，Unicode 17.0，ICU 78.2）：前端那一侧 JS 自己算的值。
- 结果：

| 测试 | 对照 | 结果 |
|---|---|---|
| sha256 | hashlib | 一致 |
| 解密 / packed 解密 / 改 1 字节 AAD 必须失败 | libsodium | 一致 |
| 加密往返、hash 字段长度、nonce 随机 | 自身 | 通过 |
| Argon2id 派生 | argon2-cffi | 一致 |
| 工作区密钥解包；自己包的能解 | cryptography | 一致 |
| 导入对象 ID、结构化对象 ID（UUIDv5） | Python uuid5 | 一致 |
| 路径规范化（NFC、`\`→`/`）；拒绝不可移植路径 | Python | 一致；大小写折叠 Rust vs Python 0 差异 |
| outbox.ts:716 的 JS 折叠式 vs Rust `caseFolded` | Node | 8 条路径一致（含 NFD、ß、Σ、İ、`a//b/./C`） |
| **全部 Unicode 标量的 `to_lowercase` vs JS `toLowerCase`** | Node | 见下 |
| 向量 JSON（`JSON.stringify`）→ f64 小端 BLOB，3549 个值（含随机位模式、次正规数、最大值） | Node Float64Array | 逐字节一致 |
| 余弦相似度（1536 维） | Node，同运算顺序 | **逐位一致** |
| 读电脑版 v0.40.1 样本 `.ngbackup` 的 manifest；解压 14 个文件 | Python zipfile 解压结果 | manifest 相同；14 个文件逐字节相同 |
| 恶意备份：`../`、`workspace/../../`、`/abs`、`C:/` 条目 | — | 全部拒绝，没写出目录外文件 |
| 备份里的同步凭据（大小写不敏感）、BM25 缓存 | — | 全部跳过 |

- **发现：Rust 与 JS 的 Unicode 版本不同时，大小写折叠会不一致。** Rust 1.100 用 Unicode 18.0，Node 22 用 17.0。Unicode 18 新增的 20 个大小写对（U+A7DD、U+A7E2、U+AB6C、U+AB6D、U+1DF40–U+1DF7E 一段），Rust 转小写、JS 不转；除此之外没有"两边都转但转得不同"的字符，Final Sigma（词尾 ς）规则两边一致。
  - 影响：`outbox.ts:716` 用 JS 折叠路径去比 Rust 算出的 `path_casefold`。文件名里有这 20 个罕见字母（音标扩展字母）时，"被隔离冲突挡住的路径"可能对不上。电脑版也有同样问题（WebView2 的版本和编译用的 Rust 版本不同），不是鸿蒙移植引入的。
  - 建议：移植时这一处改为调用核心的 `portable_path` 而不在 JS 里折叠（一处改动）；ArkWeb 的 Unicode 版本在 V-06 能力探针里测（把同一张表的哈希算出来与 Node 对照）。
- 顺带确认：JS `JSON.stringify(-0)` 得 `"0"`，所以前端传来的向量里 −0 会变成 +0（余弦不受影响）；上游 `serde_json` 开了 `float_roundtrip`，JSON → f64 无损（上面 3549 个值验证）。
- 没测：`backup_manager` 的建备份（`create_managed_backup`，要 sqlx 快照 + `AppHandle`）与恢复流程；`vector_search` 的 SQL 部分（旧 JSON 行迁移到 BLOB）。这两块等核心拆出 `AppHandle` 依赖后在 V-10/V-11 里做。
- 依据：本项均为 Rust/JS 语言与库行为，不涉及鸿蒙平台行为；Unicode 版本来自 `char::UNICODE_VERSION` 与 `process.versions.unicode` 实测。

---

## 本机模拟器第 1 轮（2026-12-17，jb_phone_26：HarmonyOS 7.0.0.107(SP8)，API 26.0.0，x86_64，4 核 4 GB；ArkWeb/7.0.0.105）

- 搭法：Command Line Tools 自带 Emulator 26.0.1.200，全程命令行（`tools/emu/`，见其 README 的官方依据），没装 DevEco Studio。镜像 2.09 GB，下载约 13 分钟；冷启动到 hdc 可用 121 s。
- 模拟器装**未签名** HAP；x86 模拟器要 **x86_64 的 so**（「设备支持类型」）。所以 V-03 加了 `x86_64-unknown-linux-ohos` 构建（rustup 目标、`tools/ohos-cc/x86_64-*`、`abiFilters` 加 `x86_64`），V-19 demo 用 `cargo tauri ohos build --target x86_64` 另编一份。
- 复现：`.\tools\emu\setup.ps1; .\tools\emu\start.ps1; .\tools\emu\run-hap.ps1 -Hap <unsigned.hap> -Out <dir>; .\tools\emu\stop.ps1`。证据在 `docs/audit/emu/run-01/`。

| 项 | 模拟器结果 | 和真机比 |
|---|---|---|
| V-03 Rust → N-API（x86_64） | ping、selfTest（47 ms）、catch_unwind、echoBytes 1 MB（3.40 ms）、slowTask 回调回到 JS 线程：**全部 PASS**；sqliteProbe 与真机一致 | 一致 |
| V-05 真前端 | 183 个资源全命中，0 外部请求；解包 417 ms，PAGE-END 410 ms；进入 `/mobile/chat` | 一致（真机 230 ms / 315 ms） |
| V-06 WASM 流式（probe7 修复） | 页面拿到 `application/wasm`，`instantiateStreaming` **成功**（返回 9） | 一致（第 7 次云调试） |
| V-07 / V-08 | 同真机：所有 frame 看得到桥、只有本页能调；代理 1 MB p50 34.5 ms，端口 1 MB p50 17.8 ms；6000 条流 0 丢 0 乱序 | 一致 |
| V-12 IME（小艺输入法 26 键） | 「你好」「世杰」上屏、退格正常；**无 composition 事件**，只有 `beforeinput/input insertText` | 一致 |
| V-13 旋转 | `Emulator -rotation left`：Web 区域 366x408 → 809x186 vp，页面收到 `resize`、`screen.orientation=landscape-primary`，**不重载**；转回同样 | 模拟器先测 |
| V-13 返回键 | 前端里切到「写作」后按 Back：`V13 back -> web history`，页面 `popstate`，回到 `/mobile/chat` | 模拟器先测 |
| V-13 平板（jb_tablet_26，2880x1920，probe9） | 横屏 Web 区域 1440x491 vp，竖屏旋转后 960x755，`resize` 送到页面，**不重载**；UA 为 `Tablet; OpenHarmony 7.0` | 模拟器先测 |
| V-13 平板上的界面 | 前端在 1440 vp 宽的平板上仍进 **`/mobile/chat` 手机界面** | 原因见下 |
| V-16 退后台 30 s | 进程号不变（6554），`onPageHide`/`onPageShow` 各 1 次，页面 `visibilitychange hidden→visible`，**不重载** | 真机同（第 1 次云调试） |
| V-14 内存（PSS） | 主进程 249 MB + 渲染进程 261 MB（首页） | **只能看相对值**（官方：模拟器不适合测资源占用） |
| V-19 demo（x86_64） | 能跑；`localStorage` 为 **null**（读源码的推断成立）；`isSecureContext=true`（推断"可能不是安全上下文"**不成立**）；invoke 1 KB 6.2 ms、1 MB 67.3 ms；srcdoc iframe 里看得到 ipc 对象（无 URL 白名单，推断成立） | 一致（第 7 次云调试，1 MB 63 ms） |

- probe8（1000010）新增：`module.json5` 的 `orientation: auto_rotation`；`onBackPress` 先 `accessBackward/backward`；Web `onAreaChange`；`onPageShow/onPageHide`；页面钩子记录 `resize/visibilitychange/pagehide/pageshow/popstate`。依据：ArkWeb FAQ arkweb-kit-faq-0007、arkts-routing 页面生命周期、ts-universal-component-area-change-event、module.json5 orientation（API 26.0.0）。
- 移植要点：
  - 返回键：原型要照 probe8 的写法，否则在前端里任何二级页按返回都会直接退出应用。
  - 旋转：手机上是否允许横屏是产品决定；技术上前端能收到尺寸变化、不重载。
  - V-19 的 `isSecureContext=true` 说明自定义 scheme 在这版 ArkWeb 上也算安全上下文；但 localStorage 不可用、IPC 无白名单仍是 Tauri 分支的硬伤。
  - 平板/电脑会显示手机界面：上游 `src/lib/check.ts` 的 `isMobileDevice()` 把 `platform() === 'ohos'` 一律当手机，`src/app/page.tsx` 据此进 `/mobile/chat`。我们的 shim 报 `platform: 'ohos'`，所以平板、2in1 都会进手机界面。要在平板/电脑上用桌面布局，得让 shim 按设备类型（`deviceInfo.deviceType`）报，或改前端判断条件（产品决定：平板用哪套界面）。
- 只能在真机定结论的：性能与内存（V-14/V-15）、受限权限（模拟器自动放行）、TEE/生物识别/NPU 相关、摄像头/麦克风类（V-18）。

### V-17 / V-18 系统能力（probes/caps，模拟器；详表 `docs/audit/emu/run-01/caps/README.md`）

| 能力 | 模拟器结果 | 结论 |
|---|---|---|
| 通知（Notification Kit） | 首次弹授权框，允许后 `publish ok`，通知中心看到「轻萃 · 同步完成」 | 通过 |
| 朗读（Core Speech TTS） | 引擎建立、`speak complete` | 通过 |
| 麦克风权限 | 弹窗（带我们写的理由）；拒绝 → `authResults=[-1]`，再请求不再弹窗；允许 → `[0]` | 拒绝路径通过；产品上要引导去设置 |
| 语音识别（Core Speech ASR） | 引擎建立、`onStart/onComplete`；录音 0 字节（模拟器没有麦克风输入） | 识别效果要真机 |
| 分享（Share Kit） | 系统分享面板正常弹出、可关闭 | 通过 |
| OCR（Core Vision） | `code=1001400001`；官方「Core Vision Kit 暂不支持模拟器」 | 要真机 / 云真机 |
| 文件夹授权（V-17） | `canIUse FolderSelection/FolderAuthorization` 都是 true，选择器能打开；自动化没能选中文件夹 | 未完成，待云真机或用户手机手动试；`FILE_ACCESS_PERSIST` 上架要申请受限权限（见 PUBLISH） |

- 依据见 `probes/caps/entry/src/main/ets/pages/Index.ets` 文件头（select-user-file、file-persistpermission、notification-enable、text-notification、texttospeech-guide、speechrecognizer-guide、using-audiocapturer-for-recording、request-user-authorization、share-app-sharing-mode、core-vision-text-recognition，均 API 26.0.0）。

## V-05 / V-06 / V-07 / V-08 ArkWeb 探针 — 两台真机 + 模拟器已测；真前端能从沙箱加载并进主页（第 6 次云调试修好锁屏）；WASM 流式加载已修（模拟器和真机都通过，第 7 次云调试）

- **真机结果（Mate 90，HarmonyOS 7.0.0.130；UA `OpenHarmony 7.0 … Chrome/144.0.0.0 … ArkWeb/7.0.0.117 Mobile`；截图 `docs/audit/device/run-01/10~15`）**。用的是不带真前端的探针包（87 KB）：带前端的 36 MB 包超过浏览器工具 25 MiB 的上传上限，V-05 真前端部分留到下次。

| 项 | 真机结果 |
|---|---|
| 自定义 origin `https://appassets.local`（onInterceptRequest 供 rawfile） | 能加载；`isSecureContext=true` |
| `crypto.subtle` 摘要 / AES-GCM / Ed25519、`randomUUID` | 全部可用 |
| localStorage / sessionStorage / IndexedDB | 可用（重启后是否保留：第 2 次未测成，见下） |
| module Worker（带 import）、经典 Worker + 内嵌 WASM、`WebAssembly.instantiate` | 全部可用 |
| `WebAssembly.instantiateStreaming` | **失败**："Incorrect response MIME type. Expected 'application/wasm'"——只调 `setResponseMimeType('application/wasm')` 不够 |
| `navigator.clipboard.writeText` | **失败**："Write permission denied" |
| MediaRecorder | `audio/webm`、`webm;opus`、`audio/mp4` 支持；ogg、wav 不支持 |
| CSS `:has`、`color-mix`、`dvh`、`@layer`、`registerProperty`；`structuredClone`、`BroadcastChannel`、`OffscreenCanvas`、`CompressionStream`、`Intl.Segmenter` | 都有 |
| JS 小写表（会变的码位数） | **1460**（Node 22 / 桌面 Chrome 159 = 1488，Rust 1.100 = 1508）：ArkWeb 的 Unicode 表更旧，V-04 的折叠差异在鸿蒙上更大 |
| 外站请求 `fetch('https://example.com/')` | 被拦截层拒绝（403 → `Failed to fetch`），并记 `V05 EXTERNAL-BLOCKED` |
| 主框架跳 `https://example.com/` | `onLoadIntercept` 挡住（`NAV BLOCK main=true`），页面留在原地 |
| 桥对象出现在哪些 frame | 本页、srcdoc、沙箱 srcdoc、blob、`evil.local` iframe、`evil.local` 主框架**都能看到** `ohosBridge`（与"注入所有 frame"的文档一致） |
| 桥能否调用 | 只有本页 `https://appassets.local/...` 能调（`ping`=pong、`echo` Promise=hello）；srcdoc（`about:srcdoc`）、沙箱 srcdoc、blob、`evil.local` 的 iframe 与主框架调用都报 **`Jsb Permission Denied`** |
| 方法级白名单 ∩ 对象级 | `denied`（只配 `evil.local`）在本页也报 `Jsb Permission Denied` → 交集语义成立（C5） |
| 代理往返（单次样本） | 64 B 3.4 ms、4 KB 5.9 ms、1 MB 47.6 ms、10 MB 411.8 ms |
| MessagePort ArrayBuffer 往返 | 64 B p50 2.9 / p95 44.1 ms；4 KB 0.5 / 1.2；1 MB 20.8 / 27；10 MB 242.6 / 272.8 |
| 60 s 流式（每 10 ms 1 块） | 6000/6000 到达，0 乱序，最大间隔 41.5 ms，>50 ms 长任务 0 |

- 结论：
  - 桥安全靠 `permission` 是可行的：**iframe 拿得到对象但调不动**，插件沙箱 iframe 碰不到原生能力。要注意它按 frame 的 URL 判，`about:srcdoc`、`blob:` 都不算本源，前端若在 srcdoc/blob 里需要桥，得经 `postMessage` 转给主页面。
  - 大数据走 MessagePort 比 JS 代理快约 2 倍（1 MB 21 ms 对 48 ms）；1 MB p95 27 ms，满足草案的 ≤ 50 ms。
- 发现的问题（已改，下次复测）：
  1. 代理返回的 Promise 上直接链 `.then` 时，循环只跑了 1 轮（每个尺寸 n=1）。已改为先 `Promise.resolve(...)` 包一层。
  2. WASM 流式编译要真正的 `Content-Type` 响应头：已加 `setResponseHeader([{headerKey:'Content-Type', …}])`（UNVERIFIED，下次看）。→ 第 3 次会话证明无效；第 6 次会话查到真正原因是编码带出的 charset，见下文。
  3. 剪贴板写入被拒：需要查官方文档里 Web 剪贴板的权限/手势要求（web-clipboard），再决定用 ArkTS 剪贴板接口代替。
- **真机第 2 台（OSTA O1 Pro ACO-AL00，ArkWeb/7.0.0.114；probe4，HAP 10,500,320 B；截图与日志转写 `docs/audit/device/run-02/`）**：

| 项 | 结果 |
|---|---|
| V-05 解包 | rawfile/web.zip 10,408,999 B → 沙箱 `filesDir/web`：复制 9 ms，共 249 ms（首次运行） |
| V-05 真前端加载 | `PAGE-END` 309 ms；47 个资源全部命中，0 个 404，**0 个外部请求**；DOM 83 个节点，`isSecureContext=true` |
| V-05 前端调了哪些原生命令 | `close_developer_tools`×1、`plugin:store\|load`×2、`plugin:store\|get`×2、`plugin:fs\|exists`×1 |
| V-05 画面 | 停在「启动密码锁」页，提示「无法读取或保存密码锁设置，请重试」：探针对所有命令回错误，前端读锁设置失败后按设计锁住（upstream `src/lib/app-lock.ts`，读不到就不放行） |
| 修复复核：代理循环 | 已修好，每个尺寸跑满 n=200/200/20/3 |
| 修复复核：剪贴板 | 用户点按钮后 `clipboard.writeText` **成功**（手势触发即可，不需要换 ArkTS 剪贴板接口） |
| 修复复核：WASM 流式 | **仍失败**，报同样的 MIME 错误；加 `setResponseHeader('Content-Type')` 没用 |
| V-07 | 与 Mate 90 一致：所有 frame 都看得到桥对象，只有本页能调；外站主框架导航被拦 |
| V-08 代理往返（p50 / p95，ms） | 64 B 1.1 / 1.8（n=200）；4 KB 1.7 / 2.3（n=200）；1 MB 40 / 44.3（n=20）；10 MB 374 / 422（n=3） |
| V-08 端口 ArrayBuffer（p50 / p95，ms） | 64 B 0.3 / 0.5；4 KB 0.4 / 0.8；1 MB 19 / 20.8；10 MB 214.9 / 219.8 |
| V-08 流式 60 s | 6000/6000，0 乱序，最大间隔 59.9 ms，>50 ms 长任务 0 |

- 第 2 台的结论：
  - **V-05 前端路线可行**：压缩包解到沙箱后由拦截层供文件，首次解包 0.25 s，加载 0.3 s，基础使用零外联。正式移植要在第一屏之前实现 plugin-store 和 fs exists，否则用户会卡在锁屏页；`harmony/` 原型里的 StoreService 已经有。
  - **WASM 流式**：当前前端产物里没有 .wasm 文件，Turbopack 运行时里的 `instantiateStreaming` 用不到，现阶段不影响。以后如果引入 WASM，要改成先取 ArrayBuffer 再 `WebAssembly.instantiate`（这条路两台真机都通）。probe5 加了一项，看页面拿到的 content-type，用来查原因。
  - **剪贴板**：网页剪贴板只能在用户点按时写入，NoteGen 的复制按钮本来就是点按触发，可直接用。
  - 1 MB 往返：端口 19 ms，代理 40 ms，与 Mate 90 结论一致（大数据走端口）。
- 没做完：冷启动复测（localStorage 计数 ≥ 1、"already unpacked"），因为会话在约 12 分钟时断开（控制台报「连接设备失败」）；IME 也没测，因为前端停在锁屏页，没有输入框。probe5（1000006）已加内存版 store 让前端越过锁屏，并加了 IME 记录；第 4 次会话因为上传文件的确认卡片两次过期，没装上。
- **第 5 次会话（OSTA O1 Pro 7.0.0.115，probe5）**：装上并跑完（解包 222 ms，前端 PAGE-END 314 ms，47/47，0 外部请求，IME 记录脚本注入成功 `V12 ime-hook ok`），但**前端仍停在锁屏页**，命令调用次数与第 3 次完全一样（store load×2、get×2、fs exists×1）。
  - 原因分析：第 3 次所有命令都回错误，前端却照样调了 `get`，说明错误没被当成异常抛出。shim 是直接在桥方法返回的 Promise 上接 `.then` 解析 `{"ok":…}`/`{"err":…}`；第 1 次真机 V-08 已经见过这种写法在 ArkWeb 上行为异常（循环只跑 1 轮），改成先 `Promise.resolve(...)` 包一层后，第 3 次跑满 200 轮。推断 shim 也是同样问题：前端拿到的是原始文本 `{"ok":[null,false]}`，按数组解构后取到 `"{"`，锁设置校验失败。**推断，未经设备确认**。
  - 已改：`harmony/shim/tauri-shim.js`（原型与探针共用的那份）改为 `Promise.resolve(window.ohosBridge.call(...)).then(...)`，注释写明是设备观察、文档未写（UNVERIFIED）。probe6（1000007，10,504,642 B）已构建签名，等下次会话装机确认。
  - 第 5 次会话里上传 probe6 的确认卡片过期；之后开发者控制台登录失效（「您的登录已失效，请重新登录」），要用户重新登录。
- **第 6 次会话（2026-12-17，OSTA O1 Pro 7.0.0.115，probe6；截图与日志 `docs/audit/device/run-06/`）**：

| 项 | 结果 |
|---|---|
| 启动密码锁 | **已修好**：前端进入主页 `/mobile/chat`（430 个节点）。根因确认是 shim 的 Promise 链 |
| V-05 真前端 | 183 个资源全命中，0 个 404，0 外部请求；首次解包 230 ms，PAGE-END 315 ms |
| 前端首屏调用的原生命令 | store load×50 / get×405 / set×102 / save×5、fs exists×1、sql load×2、http fetch×2、os locale×2、`close_developer_tools`、`track_analytics_event`、`set_mobile_system_bars`、`get_app_storefront_country_code`×2 |
| 冷启动（划掉后重开） | localStorage 计数 1（**数据保留**）；跳过解包（`already unpacked`） |
| WASM 流式 | 仍失败；页面拿到的 Content-Type 是 `application/wasm; charset=utf-8` |
| V-12 IME 冒烟（小艺输入法 26 键拼音） | 「你好」「视界」上屏、退格都正常，无丢字无重复；**没有 composition 事件**，只有 `beforeinput/input insertText`；键盘弹出时 `visualViewport` 高度不变 |

  - WASM 的原因：`setResponseEncoding('utf-8')` 让 Content-Type 多了 `; charset=utf-8`，而 WebAssembly Web API §2（[webassembly.github.io/spec/web-api](https://webassembly.github.io/spec/web-api/)）规定 `application/wasm` 不能带参数。官方文档说编码要与数据实际编码一致（arkts-basic-components-web-webresourceresponse setResponseEncoding，API 26.0.0）。已改为只给文本类型设编码：`probes/arkweb/.../Index.ets`（probe7，1000008）和原型 `harmony/entry/src/main/ets/web/WebAssets.ets`。"ArkWeb 会把编码拼进 Content-Type"是设备观察，文档没写。待模拟器复测。
  - IME 的含义：小艺输入法的拼音只在输入法自己的条里显示，选词后一次性提交。Tiptap/CodeMirror 走 `beforeinput insertText` 即可；依赖 `compositionstart/end` 的逻辑（如上游 `use-mobile-caret.ts`）在鸿蒙上不会被触发。只测了一种输入法、一台手机。
  - V-19 demo 没装上：报 `code:9568263 install version downgrade`。原因是 demo 与探针同包名 `com.mubibai.jotbrew`，demo 的 versionCode 1000005 低于已装的 probe6（1000007）。已把 demo 改成 1000009 重新打包签名（`probes/v19-tauri-ohos/` 整个目录在 .gitignore 里，改动记在这里）。
  - 用户改了测试顺序（2026-12-17）：先本地模拟器跑通全部验证项，再上云真机复核，最后用户实机。所以 probe7 和 V-19 demo 不再传云真机，改在模拟器上装。

- 云调试使用经验：每次会话 20 分钟就自动结束（"本次优惠时长已用完"）；上传与已有包同版本号的 HAP 会提示"已存在相同版本"而不安装，探针包之后每次构建要换 versionName。第 2 次会话（OSTA O1 Pro，7.0.0.111）因此只装上了包列表，没跑出结果。

- 工程：`probes/arkweb/`（独立探针，不动 `harmony/` 原型）。构建：`.\tools\build-arkweb.ps1 -Mode release -WithFrontend` → `BUILD SUCCESSFUL`，未签名 HAP 36,137,731 字节，`module.json` 里 `bundleName = com.mubibai.jotbrew`。签名后同 V-03 走云调试。
- 原生侧（`entry/src/main/ets/pages/Index.ets`，每个 API 的官方依据写在文件头）：
  - `onInterceptRequest`：`https://appassets.local/*` 从 `rawfile/web` 返回；`https://evil.local/probe/*` 当作"另一个来源"返回同一批文件；其它 http(s) 一律回 403 并记 `V05 EXTERNAL-BLOCKED`。声明了 `INTERNET` 权限，所以"零外联"是拦截层做到的，不是没权限。
  - `javaScriptProxy`：`call`/`echo` 放在 `methodList` 并返回 Promise（C3 的正确写法）；`permission` 对象级只放行 `https appassets.local`；另给 `denied` 方法单配 `evil.local`，按 webviewController 文档"方法级 ∩ 对象级"，它在哪里都应调不到。
  - `onLoadIntercept`：主框架只放行本源；iframe 放行 `evil.local/probe/`；每次都记 `V07 NAV allow/BLOCK main=… gesture=…`（回答"iframe 导航是否触发"）。
  - `MessagePort`：`onPageEnd` 时建端口对、发给页面；原生端回显 string/ArrayBuffer；`stream:10:6000` 时每 10 ms 推 1 个约 200 B 的块，共 60 s。
  - 顺序：探针页 → 3 s 后加载真前端（`upstream/out`，V-05）→ 15 s 后读 DOM 统计和前端调用过的桥命令 → 主框架跳到 `evil.local`（V-07 b）→ `ALL DONE`。结果同时显示在屏幕下半部分和 hilog（前缀 `[PROBE]`）。
- 页面侧（`rawfile/web/probe/probe.js`）：V-06 能力表（安全上下文、`crypto.subtle` 摘要/AES-GCM/Ed25519、`randomUUID`、localStorage 重启计数、sessionStorage、IndexedDB、WASM 同步与流式、module Worker 带 import、经典 Worker 内嵌 WASM、剪贴板、MediaRecorder 支持的格式、CSS `:has`/`color-mix`/`dvh`/`@layer`、Unicode 小写表大小）；V-07 自身/srcdoc/沙箱 srcdoc/blob/evil 跨源 iframe 各自能否看到并调用桥、主框架跳外站；V-08 代理与端口各 64 B/4 KB/1 MB/10 MB 往返 p50/p95、60 s 流式丢包/乱序/最大间隔/长任务。
- 主机冒烟（不是设备结果）：`tools/probe-smoke.mjs` 用无头 Chrome 159 跑探针页，整条流程跑到 `DONE probe`；顺带修了 2 个页面脚本错误（桥不存在时同步抛错会中断后续测试；srcdoc 的来源要用 `self.origin`）。Chrome 下 Unicode 小写表大小 1488（与 Node 22 相同），可作设备对照。
- **新发现：HAP 内 rawfile 不压缩。** 打包工具文档写明"`--lib-path` 指定目录外的文件不会进行压缩"（packing-tool，MCP）。实测 824 个前端文件 35,950,030 字节全部按原样存入 HAP，所以带前端的 HAP 约 36 MB，而前端压缩后只有 10.5 MB。应用市场下载时是否再压缩**未验证**。后手：前端打成一个压缩包放 rawfile，首次启动解到沙箱再由拦截层读取；或按需下载。记入上架清单待定项。
- 未做（需真机）：全部设备结果；飞行模式能否在云设备上开（不能就以拦截层日志代替，计划里已写）。

---

## V-10 崩溃安全与原子写 — 主机和鸿蒙模拟器：原子写 1000 次杀进程 0 损坏；直接写会坏；SQLite 0 损坏；断电与真机未测

- 做法：`probes/v10-crash`（Rust）。子进程循环做三件事：保存 `store.json`（32 KB）、保存一篇 64 KB 笔记、一次 SQLite（WAL）事务。父进程随机 20~200 ms 后强杀子进程（Windows 上是 TerminateProcess），再按"应用重启"的方式检查：store 能否解析且长度对、笔记是否完整、`PRAGMA quick_check`、事务计数是否一致、有没有残留临时文件。
- 对比两种写法：
  - plain：桌面版现在的做法（plugin-store 的 `save` 就是 `fs::write`，plugin-fs 的写文件是截断后写），不刷盘也不改名。
  - atomic：同目录写临时文件 → fsync → 改名覆盖。上游 `cloud_folder_sync.rs` 等文件已经用这个写法。
- 限制条件（按用户要求）：同时最多 1 个子进程（顺序跑），全程前台、带超时，总用时约 9.5 分钟（含第一次 1000 次一批跑超时被停掉的 4 分钟），没用 WMI/CIM 查询，结束后无残留进程。因为数据库随次数增大、每次检查变慢，1000 次一批会超时，所以改成每批 250 次、每批新目录。
- 结果（2026-12-16 重跑；命令 `v10-crash.exe run <dir> <plain|atomic> 250 32768`，原始输出在 `probes/v10-crash/target/v10-rerun/*.json`，不入库）：

| 写法 | 杀进程次数 | store.json 损坏 | 笔记损坏 | SQLite 损坏 / 计数不一致 | 残留临时文件 |
|---|---|---|---|---|---|
| atomic | 1000（4×250） | 0 | 0 | 0 / 0 | 647（重启时删掉即可，没被误读） |
| plain | 550（2×250 + 50） | 0 | **3** | 0 / 0 | 0 |

  重启前（不限并发、1000 次一批、store 尺寸不同）那一次：plain 有 store 损坏 35 次、笔记损坏 6 次；atomic 0 次；SQLite 0 次。
- 结论：
  - 主机上：**原子写 1000 次 0 损坏，符合 V-10 的通过标准**；直接写会把笔记或设置写成半截。移植时 store 与笔记保存都用"临时文件 + fsync + 改名"；`harmony/` 原型的 StoreService 已经是先写临时文件再改名，但还没有 fsync。
  - SQLite WAL 两种写法下都没坏。
- **鸿蒙文件系统上（2026-12-17，模拟器 jb_phone_26，HarmonyOS 7.0.0.107 x86_64）**：同一个程序编成 `x86_64-unknown-linux-ohos`（`cargo build --release --target x86_64-unknown-linux-ohos`），`hdc file send` 到 `/data/local/tmp/` 后用 `hdc shell` 直接跑（Linux 上杀子进程是 SIGKILL，原子写额外 fsync 目录）。同样一次 1 个子进程、前台、共 268 s。原始输出 `docs/audit/emu/run-01/v10-emulator.jsonl`。

| 写法 | 杀进程次数 | store.json 损坏 | 笔记损坏 | SQLite 损坏 / 计数不一致 | 残留临时文件 |
|---|---|---|---|---|---|
| atomic | 1000（4×250） | **0** | 0 | 0 / 0 | 412（没被误读） |
| plain | 1000（4×250） | **9** | 0 | 0 / 0 | 0 |

  - 结论不变：鸿蒙上直接写会把设置写坏（1000 次 9 次），原子写 0 次；SQLite WAL 0 次。V-10 通过标准（1000 次 0 损坏）在模拟器的鸿蒙文件系统上**对原子写成立**。
- 没测（缺口）：断电（云真机和模拟器都做不了，按计划记为已知缺口）；真机上能否这样直接跑命令行程序未验证（模拟器不校验签名），真机复核时改为在 V-03 的 N-API 包里跑同样的循环。

---

## V-19 Tauri OHOS 分支对照 — 构建部分完成：demo 能编；NoteGen 后端接不上分支；真机部分等签名

- 工具：`cargo install tauri-cli --git https://github.com/tauri-apps/tauri --branch feat/open-harmony --locked` 与 `cargo install ohrs` 在 Windows 上装成功（`cargo-tauri.exe` tauri-cli 2.11.4 @ e3bf6eb1，`ohrs` 1.5.0，装在 `.toolchain/cargo/bin`）。
- demo（`richerfu/tauri-demo` @ 9f74069，`compatibleSdkVersion`/`targetSdkVersion` 改成 `"26.0.0"`，包名走 `brand.json`）：
  - `cargo tauri ohos build --ci --target aarch64`：前端与 Rust 编译成功（5 分 57 秒）；**组装 HAP 这一步在 Windows 上失败**（tauri-cli 调 `ohpm` 不带 `.bat`，报"系统找不到指定的文件 (os error 2)"）。按 demo README 的后手直接 `ohpm install` + `hvigorw assembleHap` → `BUILD SUCCESSFUL`，未签名 HAP 7,566,300 字节（`libtauri_demo_lib.so` 6,148,560 字节）。脚本：`tools/v19-build.ps1`。
  - 已加设备探针 `src/v19-probe.ts`：页面顶部和 console 显示 origin、`isSecureContext`、`crypto.subtle`、localStorage/IndexedDB、`invoke` 1 KB/1 MB 往返、srcdoc iframe 里能否看到 IPC 对象。等签名后上云真机。
- 读源码得到的结论（文档依据见各条；设备行为**未验证**）：
  1. **localStorage 很可能用不了。** 实际打进 HAP 的 `@ohos-rs/ability` 0.4.0-beta.5 的 `DefaultWebview.ets` 没有设 `domStorageAccess`；官方文档：不显式调用时默认不开启 DOM Storage（web-attributes）。NoteGen 前端有 13 个文件用 localStorage。要用就得改这个库。
  2. **IPC 没有 URL 白名单。** wry 的 OHOS 后端用 ArkWeb NDK 注册 `ipc.postMessage`，`ohos-web-binding` 0.1.1 调的是不带 `permission` 参数的 `registerJavaScriptProxy`；官方文档：代理对象注入所有 frame（C4）。所以任何 iframe 都能发 IPC。NoteGen 插件沙箱 iframe 依赖不到桥这一点。
  3. **自定义协议没有 SECURE 选项。** `openharmony-ability-derive` 注册 scheme 时用 `STANDARD|CORS_ENABLED|CSP_BYPASSING|FETCH_ENABLED|CODE_CACHE_ENABLED`，没有 `ARKWEB_SCHEME_OPTION_SECURE`（文档：设了才按 https 的安全规则处理，capi-arkweb-scheme-handler-h）。页面是否算安全上下文、`crypto.subtle` 能否用，要真机看；且 `CSP_BYPASSING` 让该 scheme 绕过 CSP。
  4. **插件的原生侧调用没实现。** tauri 分支 `plugin/mobile.rs` 里 OHOS 的 `run_command` 是 `// TODO` 空函数；只能用纯 Rust 命令的插件，dialog/通知/剪贴板这类要原生侧的插件走不通标准路径。
  5. wry OHOS 后端里 `set_bounds`、`go_back/forward`、`cookies()`、`set_cookie`、devtools 开关都是空实现；`platform_webview_version` 固定返回 `"1.0.0"`。
- NoteGen 后端接入（`probes/v19-notegen/`，上游 `src-tauri` 副本，只把 tauri 系 crate 指到分支）：
  - 第一次：去掉上游 lock 让 cargo 重新解析 → 选中了 crates.io 的 tauri 2.13.1，分支补丁全部"未使用"，结果在 ohos 目标上去编 gtk/webkit2gtk/dbus/wayland/pipewire/openssl（ohos 目标的 `target_os` 也是 `linux`），17 个 crate 失败。原因：分支是 tauri 2.11.5，上游锁定 `=2.11.6`，新版插件要更新的 tauri。
  - 第二次：用上游 lock + 把 tauri 钉到 `=2.11.5`，tauri/tauri-runtime-wry/tao 来自分支。NoteGen 自己的代码 0 个错误，但依赖失败 17 处：
    - **分支本身编不过**：tao 分支（813572f）在 `platform_impl/ohos/mod.rs` 报 8 个错（`InputEvent::TouchEvent/KeyEvent/ImeEvent` 不存在、`MainEvent::WindowResize` 形状变了）。原因：tao 与 wry 分支都依赖 `openharmony-ability` 的 git 最新版（1.0.0-beta.8），它的 API 已改，且已删掉 wry 要的 `webview` 特性。想钉回 demo 用的 295a276（0.3.0）也不行：分支要求 `^1.0.0-beta`，版本冲突。
    - **wry 混进了 crates.io 的 0.56.1**（比分支的 0.56.0 新），它在 ohos 目标上走 Linux 分支，拉进 gtk/webkit2gtk/soup3/javascriptcore 一整套。
    - **NoteGen 的桌面依赖**：openssl-sys（reqwest、reqwest_dav、reqwest-websocket、tauri-plugin-http、updater 默认 TLS）、pipewire/libspa 与 wayland（xcap 截图、clipboard-manager）、nix（keyring、notification、opener、single-instance）。要上鸿蒙得逐个加 cfg 排除或换掉。
  - 结论（构建这一问）：**官方 tauri-apps 分支目前自身不一致，NoteGen 后端接不上。** 只有 demo 用的 richerfu 分支组合（tauri 2.8.5，钉死版本）能编；NoteGen 锁的是 tauri 2.11.6，要退到 2.8 并改掉一批桌面插件，工作量不比路线 B 的核心拆分小。V-19 在构建上到此为止（限时内），剩下用 demo 包在真机上回答"能否运行、IPC 是否通、localStorage/安全上下文"，等签名。
- 依据：DOM Storage 默认值 arkts-basic-components-web-attributes；scheme 选项 capi-arkweb-scheme-handler-h；JS 代理注入所有 frame arkts-basic-components-web-attributes；均经官方知识 MCP（API 26.0.0）。

---

## 云真机复核（第 7 次云调试，2026-12-17，OSTA O1 Pro 7.0.0.115；详见 `docs/audit/device/run-07/README.md`）

两段会话（15:11–15:51、16:04–16:20），全部在免费额度内，没有付费。按 versionCode 从小到大装了 V-19 demo（1000009）、probe9（1000013）、caps3（1000014）。

| 项 | 云真机结果 | 结论 |
|---|---|---|
| V-06 WASM 流式 | `instantiateStreaming` 成功（Content-Type `application/wasm`） | 第 6 次会话的修复在真机确认 |
| V-13 返回键 | 前端二级页按 Back 退回网页历史，不退出应用 | probe8/probe9 的写法在真机确认 |
| V-08 代理 1 MB | p50 67 ms（单次会话） | 仍是端口比代理快，大数据走端口不变 |
| V-19 demo | `isSecureContext=true`；localStorage null；invoke 1 MB 63 ms；srcdoc iframe 能用 ipc | 与模拟器一致 |
| V-17 受限权限 | 声明 `FILE_ACCESS_PERSIST` 的 release 包能装 | 上架仍要申请受限权限（PUBLISH） |
| V-18 OCR | 807 ms，文字正确 | 通过 |
| V-18 通知 / 麦克风权限 / 朗读 / 分享 | 都正常 | 通过 |
| V-18 语音识别 | 引擎能用，云真机没有声音输入 | 识别效果移到开发阶段 |

**移到开发阶段（用户 2026-12-17 决定）**：选文件夹（V-17）、有声音的语音识别（V-18）、真机性能（V-14/V-15）、用户实机安装、2in1 上的 V-13、V-21 上架预演。朗读和分享已在第 2 段会话测过并通过，不在此列。

## V-21 上架预演 — 移到开发阶段（延后到正式版 HAP，只选 1 台优惠机型）

- 用户决定（2026-12-17）：等正式版 HAP 再提交，到时只选 1 台优惠机型（约 310 分钟，在每天赠送的 600 分钟内）。这次没有提交。
- 只读看过的流程（AGC → 云测试 → 创建测试任务 →「新增测试任务」页）：
  1. 测试对象：上传 Release 包（HAP、APK、RPK、AAB、APP，单个不超过 4 GB），或选已有应用；选应用分类。
  2. 测试任务：任务名称（最多 64 字）；测试场景选「上架测试」，测试范围固定勾选 兼容性 15 + 稳定性 120 + 性能 75 + 功耗 40 + UX 60 分钟，单设备预估 **310 分钟**；「隐私」可另选。另一个选项是「自定义测试」。
  3. 预置条件（可选）：登录账号与密码的资源 ID/xPath、自定义指令（点击等）。我们的应用不需要登录，可不填。
  4. 下一步：选择测试设备，再提交。
- 费用：1 台 = 310 分钟，在每天 600 分钟免费额度内；选 2 台 = 620 分钟，超出免费额度，会产生费用（当时「按量付费」未开通、套餐 0 分钟）。
- 该页截图含开发者账号名，只留在本机，不入库。

---

## MCP 复核记录（2026-12-16）

**渠道**：华为官方知识 MCP（服务器 `https://connect-api.cloud.huawei.com/api/developerknowledge/mcp`，工具 `searchDocuments`/`getDocumentsById`）。起初本会话工具箱里看不到 `huawei-dev-knowledge` 工具（会话重载后已能直接调用，之后的检索都直接用工具，整篇存档仍用脚本写文件），改用同一服务器的 HTTP 接口（公开，无需凭据）：`tools/hdk-mcp.ps1`（单查）、`tools/hdk-batch.ps1`（批量检索）、`tools/hdk-getdocs.ps1`（取整篇）。检索原始 JSON 存 `docs/audit/mcp-cache/`，整篇文档存 `docs/audit/mcp-docs/<ID>.md`（文件头写 uri 与取得时间）。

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

### 追加更正（V-03 准备时发现）

| # | 原结论 | MCP 文档所写 | 影响 |
|---|---|---|---|
| C12 | 云调试"支持已签名 debug/release 包"〔原引 agc-help-clouddebug-restriction，文档站缓存〕 | 云调试 FAQ："当前不支持上传debug版本的应用包"，须用发布证书、Build Mode 选 release〔AppGallery-connect-Guides/agc-clouddebug-faq-0000001058073610〕 | 两页官方说法不一致，按更严格的 FAQ 做：申请**发布证书 + 发布 Profile**，`-p buildMode=release` 构建（`docs/SIGNING-STEPS.md`）。不需要登记设备 UDID |
| C13 | 云调试是否有 PC/2in1"需用户登录控制台确认"（V-20） | 云调试 FAQ："目前线上提供直屏手机、折叠屏手机和平板设备" | 云调试**没有 PC/2in1**；电脑形态验证本就暂缓，V-20 只需确认机型与系统版本 |

### 补充核对（V-05~V-08 探针编写时）

- C5 再核：指南 web-in-page-app-function-invoking 的示例注释写"Object 级权限如果匹配，所有 Method 都授权"；参考文档 arkts-apis-webview-webviewcontroller 的 `permission` 说明更具体：只配对象级时对所有方法生效；某方法自己配了方法级列表时，最终白名单是两者**交集**。以参考文档为准，C5 不变；探针里的 `denied` 方法专门在真机上验证这一点。
- bundleName 命名规则（app-configuration-file）：点号分隔至少三段，每段只含字母/数字/下划线，首段字母开头，每段以字母或数字结尾，7~128 字节。`tools/apply-brand.ps1` 已按此校验。
- HAP 里 rawfile 不压缩（packing-tool：`--lib-path` 外的文件不压缩），见 V-05~V-08 一节。

### MCP 未收录、保留原引用的页
`agc-help-clouddebug-price-*`、`agc-help-clouddebug-restriction-*`、`agc-help-clouddebug-applyequip-*`、`agc-help-cloudtest-*`（性能/稳定性/UX/兼容性标准）、`agc-help-release-app-prepare`、`50104`（审核指南）：MCP 检索只返回 AGC 的 FAQ/简介页，未返回这些页。它们仍以 `docs/audit/docs-cache/`（官方文档站接口读取）为依据，未经 MCP 二次核对。

### 仍未验证（文档没写，需真机）
module Worker / WASM / `crypto.subtle` / `isSecureContext` 在 `https://appassets.local`（拦截提供）下的行为（V-06）；`permission` 对 iframe 的匹配对象（V-07）；Rust 目标代码链进 NDK so 后的运行（V-03）；RDB 的 JSON1/`INSTEAD OF`（V-09）；onFirstContentfulPaint 对拦截页是否触发（V-15）。
