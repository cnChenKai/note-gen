# 验证阶段总结（VERIFICATION-SUMMARY）

日期：2026-12-17。验证阶段到此结束，下一步进入正式开发 M1（范围草案见 `docs/PLAN.md` §8）。
细节和原始数据在 `docs/VERIFICATION-RESULTS.md`；验证项的定义在 `docs/VERIFICATION-PLAN.md`。

测试环境：
- 电脑：Windows 本机（Rust 1.100.1，Command Line Tools 26.0.1，SDK 26.0.1，工程按 API 26.0.0 编）。
- 模拟器：本机命令行模拟器，HarmonyOS 7.0.0.107，手机 `jb_phone_26`、平板 `jb_tablet_26`（x86_64）。
- 云真机：华为云调试，Mate 90（7.0.0.130）1 次，OSTA O1 Pro（7.0.0.111~115）6 次。全部用免费额度，没有付费。

## 1. 逐项结论

「移到开发」= 用户 2026-12-17 决定不在验证阶段做，放进开发阶段（见 §5）。

| 项 | 内容 | 结论 | 在哪测的 | 证据 |
|---|---|---|---|---|
| V-01 | Rust 交叉编译到鸿蒙 | 通过 | 电脑 | `core-probe/`；RESULTS §V-01 |
| V-02 | 上游 Rust 依赖能否编到鸿蒙、体积 | 通过（关掉 reqwest / reqwest_dav 默认 TLS） | 电脑 | `core-v02/`；RESULTS §V-02 |
| V-03 | Rust → N-API → HAP 在设备上运行 | 通过 | 云真机 + 模拟器 | `docs/audit/device/run-01/01~07`、`docs/audit/emu/run-01/v03/` |
| V-04 | 核心单测与黄金向量（加密、ID、路径、备份读取） | 通过（15/15） | 电脑 | `core-v04/`；RESULTS §V-04 |
| V-05 | 真前端离线加载 | 通过（进主页，0 外部请求） | 云真机 + 模拟器 | `docs/audit/device/run-02/`、`run-06/01,03,07,08`、`docs/audit/emu/run-01/probe7/` |
| V-06 | ArkWeb 能力矩阵（安全上下文、加密、存储、Worker、WASM、剪贴板等） | 通过（WASM 流式修好后真机确认） | 云真机 + 模拟器 | `run-01/10~15`、`run-06/02`、`run-07/08` |
| V-07 | 桥安全：来源校验与白名单 | 通过（iframe 看得到桥但调不动） | 云真机 + 模拟器 | `run-01/12~15`、`run-02/02~04` |
| V-08 | 桥吞吐与延迟 | 通过（1 MB 端口约 19 ms，代理 40~67 ms） | 云真机 + 模拟器 | `run-01/13~15`、`run-02/02~04`、`run-07/06` |
| V-09 | SQLite 引擎一致性 | 部分：自带 SQLite 在电脑和设备上一致；系统 relationalStore 对照没做 | 电脑 + 云真机 | `probes/v09-sqlite/`、`run-01/01~03` |
| V-10 | 崩溃安全与原子写 | 通过：原子写 1000 次强杀 0 损坏；直接写会坏。真机复核与断电移到开发 | 电脑 + 模拟器 | `probes/v10-crash/`、`docs/audit/emu/run-01/v10-emulator.jsonl` |
| V-11 | 与电脑版互通 | 部分：电脑版样本已导出，备份读取逐字节一致，旧库重放建库代码幂等；鸿蒙端导入和双向同步移到开发 | 电脑 | RESULTS §V-11 准备、§V-04（样本不入库） |
| V-12 | 输入法、选区、软键盘 | 部分：小艺输入法拼音上屏正常，没有组字事件；编辑器（Tiptap/CodeMirror）里打字移到开发 | 云真机 + 模拟器 | `run-06/04~06b`、`docs/audit/emu/run-01/ime/` |
| V-13 | 窗口、旋转、平板、返回键 | 部分：旋转和平板尺寸变化不重载，返回键退网页历史；2in1 与分屏移到开发 | 模拟器 + 云真机 | `docs/audit/emu/run-01/v13/`、`v13-tablet/`、`run-07/04,05,07` |
| V-14 | 内存 | 移到开发（模拟器只有相对值：主进程约 250 MB + 渲染进程约 260 MB） | 模拟器 | RESULTS「本机模拟器第 1 轮」V-14 一行；`tools/emu/mem.ps1` |
| V-15 | 性能基线 | 移到开发（真机性能） | — | — |
| V-16 | 后台与恢复 | 部分：退后台 30 s、5 min 回来不重载、进程不变；30 min 与渲染进程被回收的恢复移到开发 | 模拟器 + 云真机 | `docs/audit/emu/run-01/v16/`、`v16-5min/`、`run-01/07` |
| V-17 | 用户目录授权（选文件夹） | 移到开发（选择器能打开，没选中过文件夹；带受限权限的包能装） | 模拟器 + 云真机 | `docs/audit/emu/run-01/caps/05~12f`；`run-07/README.md` |
| V-18 | OCR、语音、分享、通知、权限 | 部分：通知、朗读、分享、OCR（807 ms）、麦克风权限都通过；有声音的语音识别移到开发 | 云真机 + 模拟器 | `run-07/09,10,12,13`、`docs/audit/emu/run-01/caps/` |
| V-19 | Tauri OHOS 分支对照 | 通过（对照做完，结论是不采用，见 §2） | 电脑 + 模拟器 + 云真机 | `tools/v19-build.ps1`、`docs/audit/emu/run-01/v19/`、`run-07/01` |
| V-20 | 云真机摸底 | 通过（187 台；PC/2in1 7 台，平板 11 台） | 云调试控制台 | `docs/audit/verify/V-20.md` |
| V-21 | 上架预演（云测试「上架测试」） | 移到开发（等正式版 HAP，只选 1 台优惠机型，约 310 分钟，在每天 600 分钟免费额度内） | 只看了提交页面，没提交 | RESULTS §V-21 |

## 2. 路线结论

**自建宿主（ArkTS 外壳 + ArkWeb 承载上游前端 + N-API + Rust 核心）确认可行，作为正式开发路线。** 关键依据：
- Rust 核心经 N-API 在真机上能加载、调用、跨线程回调，panic 能接住（V-03）。
- 上游前端打包进应用、离线加载，进入主页，默认 0 外部请求（V-05）。
- 桥的白名单在 frame 级别生效，插件沙箱 iframe 调不到原生能力（V-07）。
- 大数据走 MessagePort，1 MB 往返约 19 ms（V-08）。
- 原子写在鸿蒙文件系统上 1000 次强杀 0 损坏（V-10）。
- 通知、朗读、分享、OCR、权限这些系统能力在真机上都能用（V-18）。

**Tauri OHOS 分支对照的结论：不采用。**
- 官方 tauri-apps 分支自己编不过（tao 与 openharmony-ability 新版 API 不匹配），NoteGen 后端接不上；只有社区 demo 的固定版本组合（tauri 2.8.5）能编，NoteGen 要从 2.11.6 退回并改掉一批桌面插件，工作量不比自建小。
- demo 在模拟器和真机上能跑，但 localStorage 不可用（前端 13 个文件在用）、IPC 没有 URL 白名单（任何 iframe 都能发）、插件的原生侧调用没实现。
- 读源码时担心的「自定义协议不算安全上下文」不成立：`isSecureContext=true`。

## 3. 被推翻或修正的架构假设

| 原来的假设或做法 | 验证后 | 来源 |
|---|---|---|
| 审计里写 reqwest_dav 可以直接关默认特性 | 它默认拉 openssl，在鸿蒙上编不过；上游没用到它，核心里删掉；reqwest 只开 rustls | V-02 |
| Rust 编成 cdylib 直接放进 HAP | 官方要求预构建 so 有 SONAME；改为 Rust staticlib 链进 CMake 生成的 `libentry.so`，并隐藏 Rust 符号 | V-01、V-03（MCP 复核 C2） |
| 可能要用 `panic=abort` 省体积 | 不需要：`catch_unwind` 在真机能接住 panic，保留 unwind | V-03 |
| 桥方法放进 `asyncMethodList` 返回 Promise | 官方文档：异步方法拿不到返回值；改为 `methodList` 里返回 Promise | MCP 复核 C3 |
| 直接在桥返回的 Promise 上接 `.then` | 真机上行为异常（循环只跑 1 轮、前端卡在启动密码锁）；先 `Promise.resolve(...)` 包一层后正常。文档没写，属设备观察 | V-05、V-08 |
| 前端原样放进 rawfile | rawfile 不压缩，HAP 约 36 MB；改成 `web.zip` 首次启动解到沙箱，HAP 10.5 MB，解包约 0.25 s | V-05 |
| WASM 流式失败是 MIME 没设对 | 真正原因是设置了编码后 Content-Type 带上 `charset`；只给文本类型设编码后真机通过 | V-06 |
| 网页剪贴板写入要换成 ArkTS 接口 | 用户点按触发时网页剪贴板就能写，NoteGen 的复制按钮本来就是点按 | V-06 |
| 平板按设备类型选界面 | 上游 `isMobileDevice()` 把 `ohos` 一律当手机，平板也进手机界面；要改判断方式（见 §4） | V-13 |
| 中文输入会有组字事件 | 小艺输入法没有 `composition` 事件，只有 `insertText`；依赖组字事件的上游逻辑不会触发 | V-12 |
| Rust 和 JS 的 Unicode 大小写表只差一点 | ArkWeb 的表更旧（1460 个，Node 1488，Rust 1508），差异在鸿蒙上更大；路径比较改调核心 | V-04、V-06 |
| 声明受限权限 `FILE_ACCESS_PERSIST` 会影响安装 | release 包在云真机上能装；上架时仍要按受限权限申请 | V-17 |
| ARCHITECTURE / VERIFICATION-PLAN 里的文档引用 | 官方知识 MCP 逐条复核，11 处更正（C1–C11）已回写 | RESULTS「MCP 复核记录」 |

## 4. 已知问题（开发时要处理）

| 问题 | 现状 | 处理 |
|---|---|---|
| 返回键 | 原型 `harmony/` 还没接 `onBackPress`，前端二级页按返回会直接退出应用 | 照 probe8/probe9 的写法：先退网页历史，没有历史再退出 |
| asyncMethodList | 原型 `harmony/entry/src/main/ets/pages/Index.ets` 把 `call` 放在 `asyncMethodList`，拿不到返回值 | 改成 `methodList` 返回 Promise，shim 侧先 `Promise.resolve` |
| 原子写 | 原型 `StoreService` 先写临时文件再改名，但没有 fsync | 按 V-10 的写法：临时文件 → fsync → 改名，并在启动时清掉残留临时文件 |
| `isMobileDevice` 把 `ohos` 当手机 | 平板、2in1 也进手机界面 | 由 shim 按 `deviceInfo.deviceType` 或窗口宽度报平台，或改上游判断条件；用哪套界面是产品决定 |
| 输入法没有组字事件 | 上游 `use-mobile-caret.ts` 等依赖 `compositionstart/end` 的逻辑不会触发 | 编辑器里打字测一遍，必要时改成按 `beforeinput` 处理 |
| 包体压缩方案 | 前端用 `web.zip` 已解决（HAP 10.5 MB）；Rust so 约 9.7 MB，HAP 里不压缩；应用市场下载时是否再压缩没验证 | 文档导入类 crate 放进可选特性（约占代码段 40%）；上架前看实际下载大小 |

其它：V-08 第 7 次云调试代理 1 MB p50 67 ms，比之前 40 ms 慢，只有一次样本；大数据走端口的结论不变。

## 5. 移到开发阶段的项目

| 项 | 放到哪 | 需要什么 |
|---|---|---|
| 真机性能（V-14 内存、V-15 冷启动/滚动/输入） | M1 结束时测首个基线，之后每个里程碑复测 | 云真机；云测试「性能」要用每天免费额度 |
| 用户实机安装 | M1 结束时 | 用户申请调试证书和调试 Profile，登记手机 UDID（`docs/SIGNING-STEPS.md`） |
| 选文件夹（V-17） | M2（系统能力） | 云真机或用户手机上手动点一次 |
| 有声音的语音识别（V-18） | M2 或 M4 | 用户手机（云真机没有声音输入） |
| 2in1 / 分屏上的 V-13 | M2（平板与大屏布局） | 2in1 模拟器或云真机 |
| 编辑器里打字（V-12）、30 min 后台与渲染进程恢复（V-16） | M1~M2 | 模拟器 + 云真机 |
| 与电脑版互通（V-11 剩余部分） | M3（同步） | 鸿蒙端实现导入后用已导出的样本测 |
| V-21 上架预演 | 有正式版 HAP 时 | 只选 1 台优惠机型（310 分钟，免费额度内）；提交前问用户 |

朗读和分享原本也在这张表里，第 7 次云调试第 2 段会话已测过并通过，不再列入。
