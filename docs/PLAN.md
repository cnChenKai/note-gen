# NoteGen → HarmonyOS 客户端移植计划

更新：2026-12-17（第 3 版：验证阶段完成，路线确认为自建宿主；下一阶段 = 正式开发 M1，范围草案见 §8。验证总结见 `docs/VERIFICATION-SUMMARY.md`）

## 1. 结论

| 项 | 结论 |
|---|---|
| 系统/SDK 基线 | HarmonyOS 7.0 = API 版本 **26.0.0**（Release，2026/08/29）。`compatibleSdkVersion`、`targetSdkVersion` 写 `"26.0.0"`（字符串）。用户的怀疑成立，我上一版把 26.0.1 当 HarmonyOS 7 是不准确的。 |
| 本机工具 | Command Line Tools 自带 SDK 26.0.1（官方称其为 26.0.0 的增量版，仅供尝鲜）。用它编译、`compatibleSdkVersion` 设为 26.0.0，已实测能构建出 .hap。 |
| ArkWeb 内核 | HarmonyOS 7.0 默认 Chromium **M144**（可选 M132）。Next 15 / Tailwind 4 / Tiptap 3 要求的浏览器能力（Chrome ≥111）不是问题。 |
| 许可证 | 上游 GPL-3.0。用户已同意移植版同样 GPL-3.0 公开。名称/图标可换，开发期用占位。 |
| 路线 | **(b′) 已确认**：自建宿主（ArkTS 外壳 + ArkWeb 承载上游前端 + N-API + Rust 核心），逐步把列表/设置/系统能力原生化。V-01~V-21 验证后确认可行；Tauri OHOS 分支对照后不采用（`docs/VERIFICATION-SUMMARY.md` §2）。 |

## 2. 上游技术栈（仓库为准，`upstream/` 克隆，提交 5247db2，应用版本 0.41.0）

- 外壳 Tauri 2（Rust）；前端 Next.js 15 静态导出（`output: "export"`）+ React 19 + Tailwind 4 + shadcn/Radix。
- 编辑器 Tiptap 3 + CodeMirror 6 + Yjs；Markdown 为核心格式。图表 mermaid / KaTeX / xyflow / cytoscape / recharts。
- AI：openai SDK + Rust 流式调用；MCP、Skills、插件系统（QuickJS 沙箱）。
- 存储：文件系统（`$APPDATA/article`）+ SQLite（sqlx/plugin-sql）+ plugin-store 键值。
- 同步：WebDAV、S3 类、Git 类、自托管（XChaCha20/X25519/Argon2 端到端加密）、云盘文件夹。
- 已有移动端：Tauri 支持 iOS/Android，前端有移动界面 `src/app/mobile/`（canvas、chat、record、setting、writing）。
- 功能：记录（文字/图片/截图/录音/链接/文件）→ AI 整理为 Markdown；编辑；文件树/标签/搜索（模糊、BM25、向量）；AI 对话/写作；知识库 RAG；画布；OCR；多语言；同步/备份；插件/MCP/Skills；网页剪藏。桌面专属：托盘、全局快捷键、截图、悬浮窗、更新器、终端。

### 规模计量（用于估原生重写工作量，来自 `tools/` 之外的一次统计）
| 部分 | 行数 |
|---|---|
| 前端 TS/TSX 合计 | 约 280,000 |
| 其中 `src/app/core`（桌面界面） | 约 108,600 |
| 其中 `src/app/mobile`（手机界面） | 约 10,200 |
| 同步 `src/lib/sync` + `self-hosted-sync` | 约 42,000 |
| Agent/AI/RAG/Wiki/Skills/MCP/插件 | 约 45,000 |
| Rust 后端（不含 vendor） | 约 28,500，154 个自定义命令，22 类 Tauri 插件 |
| 用到 Tauri API 的前端文件 | 373 / 1239 |

## 3. 许可证与上架义务
- 上游 LICENSE：GPL v3，版权 "2025 codexu"。上游 README/LICENSE 未见商标条款；名称与图标归上游，**故移植版换名换图标**（用户已同意），在"关于"页注明基于 NoteGen 并给出上游与本仓库链接。
- 义务：整个衍生作品（含 ArkTS 壳、桥接层）GPL-3.0 发布、保留版权与许可证文本、标明修改、提供对应源码、不加额外限制。
- 风险：华为应用市场的分发协议与 GPL 是否冲突，我登录前核实不了，上架前列入 PUBLISH.md 让用户确认。
- README 中赞助商图片/链接不随应用分发。

## 4. 版本核实（官方文档依据）

| 事实 | 依据 |
|---|---|
| 26.0.0 Release 配套：API 26.0.0，SDK "HarmonyOS SDK 26.0.0 Release"（基于 OpenHarmony SDK 26.0.0.105），DevEco Studio 26.0.0.821/851/865；该版本把 ArkWeb 的 Chromium 从 132 升到 144 | [26.0.0 版本概览](https://developer.huawei.com/consumer/cn/doc/doccenter-release-notes/overview-2600)（更新 2026-11-23） |
| 26.0.1 是 26.0.0 的增量版本，"仅供对新增特性有需求的开发者尝鲜"；SDK 26.0.1.130，DevEco 26.0.1.450 | [26.0.1 版本概览](https://developer.huawei.com/consumer/cn/doc/doccenter-release-notes/overview-2601)（更新 2026-12-08） |
| 自 API 26.0.0 起版本号采用 SemVer X.Y.Z；此前为 X.Y.Z(N) | [版本号格式调整说明](https://developer.huawei.com/consumer/cn/doc/doccenter-release-notes/version-number-26) |
| `compatibleSdkVersion`/`targetSdkVersion` 自 API 26.0.0 起 HarmonyOS 与 OpenHarmony 统一，字符串，如 `"26.0.0"`；之前 HarmonyOS 写法如 `"6.1.1(24)"` | [app 级 build-profile.json5](https://developer.huawei.com/consumer/cn/doc/doccenter-deveco-studio/ide-hvigor-build-profile-app) |
| HarmonyOS 7.0 → Chromium M144（默认，推荐）/ M132（可选）；6.0 → M132；4.1–5.1 → M114 | [ArkWeb简介](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/web-component-overview)（更新 2026-11-13） |
| 本机模拟器镜像列表写作 "HarmonyOS 7.0.0(26.0.1)" | `Emulator -imageList` 输出（工具自带，仅作旁证） |

**推断说明**：没有找到一页明文写"HarmonyOS 7 = API 26.0.0"。链条是：ArkWeb 文档把 HarmonyOS 7.0 对应 M144；26.0.0 版本概览说 26.0.0 把 Chromium 升到 144；模拟器镜像名也是 "HarmonyOS 7.0.0(26.0.x)"。三者一致，结论可信，但最终以真机"设置 > 关于本机"显示的 API 版本为准。

已落实：`harmony/build-profile.json5` 写 `"26.0.0"`，`hvigorw assembleHap` 构建通过。

## 5. 工程模型与工具链（本机实测）
- Command Line Tools 26.0.1.450（hvigor 6.26.22、ohpm 26.0.1.220、codelinter 6.0.240），自带 Node 22 与 JRE。Stage 模型，UIAbility + ArkTS。已构建出空工程与带 Web 组件的原型 .hap（未签名，约 94 KB，不含前端）。
- 构建：`tools/env.ps1` + `tools/build-hap.ps1`（环境变量只在进程内）。
- 上游前端已在本机构建通过（`pnpm build` → `upstream/out`，816 个文件，约 36 MB）。pnpm 11 需要在 `upstream/pnpm-workspace.yaml` 里放 overrides 与 allowBuilds（该文件不入库，步骤见 STATUS）。

## 6. 路线对比（按官方文档补强）

### 6.1 ArkWeb 对第三方前端的支持（文档依据）
| 项 | 文档结论 | 依据 |
|---|---|---|
| 内核 | HarmonyOS 7 默认 M144，现代 CSS/JS 无障碍 | [ArkWeb简介](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/web-component-overview) |
| 加载本地页面 | 放 `resources/rawfile`，用 `$rawfile()` 或 `resource://rawfile/xxx` 加载；沙箱文件用 `file://` 且需 `fileAccess(true)` | [使用Web组件加载页面](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/web-page-loading-with-web-components) |
| 本地加载与 Next 导出的冲突 | Next 导出页用根路径 `/_next/...`，`resource://rawfile` 下会找不到。文档给出的解法：`onInterceptRequest` 自定义响应，或 `SchemeHandler`（可拿 POST 数据；自定义 scheme 须在 Web 初始化前注册） | [自定义页面请求响应](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/web-resource-interception-request-mgmt)、[拦截网络请求](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/web-scheme-handler) |
| JS 调原生 | `javaScriptProxy()` / `registerJavaScriptProxy()`，对象方法列表 `methodList`；方法可返回 Promise，前端 `.then`；可用 `permission` JSON 限定哪些 URL 可调哪些方法（安全上必须配） | [前端页面调用应用侧函数](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/web-in-page-app-function-invoking) |
| 原生与网页数据通道 | `createWebMessagePorts()`，支持 string 与 **ArrayBuffer**（适合文件/图片），对象需 JSON 字符串化 | [建立应用侧与前端页面数据通道](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/web-app-page-data-channel) |
| 性能 | 自定义响应的 JS 可在响应头加 `ResponseDataID` 生成 CodeCache 加速；另有离线 Web 组件、预加载等 | 同上"自定义页面请求响应"、[使用离线Web组件](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/web-offline-mode)（未细读） |
| 调试 | DevTools、白屏定位、Hypium 自动化 | [ArkWeb简介](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/web-component-overview) |

我现有原型里 `asyncMethodList` + 返回 Promise 的写法**文档未明确**（文档示例是 `methodList` 里的方法返回 Promise），标为 UNVERIFIED，路线定后改成文档示例的写法。`@ohos.web.webview.d.ts` 只说明异步方法列表"不能与同步列表同时为空"。

### 6.2 上架审核风险（纯壳应用）
[华为应用市场审核指南](https://developer.huawei.com/consumer/cn/doc/doccenter-submission/50104)（更新 2026-11-27）3.5 条："应用需具备实用价值，能为用户提供实质功能/服务……不得是简单打包的网站页面或套用模板、内容聚合、罗列链接……"。
- 风险判断：NoteGen 是本地优先的笔记应用，有本地存储、同步、AI，不属于"打包网站"。但如果只是一个 WebView 加载本地页面，审核人员看不出原生价值。
- 缓解：原生壳承担真实功能（本地文件/数据库、系统分享、相册/文件选择、通知、快捷入口、分栏/多窗口），并逐步把导航、列表、设置原生化。
- 其它：隐私政策（§7）、权限说明、测试账号等见 PUBLISH.md。我没有找到审核指南里禁止 WebView 的条文，该判断是对 3.5 条的解读，**需要真正提审才能确认**。

### 6.3 原生重写工作量计量
- 手机界面 `src/app/mobile` 约 1 万行；但它依赖 `src/lib` 下 10+ 万行共用逻辑（同步、AI/Agent、RAG、Wiki、Skills、MCP、插件）。ArkTS 没有现成的 Tiptap/CodeMirror/mermaid/KaTeX 等价物，富文本编辑器（ArkUI `RichEditor`）要自己做 Markdown 的双向转换。
- 粗估：只做"手机核心集"（记录、编辑、列表搜索、AI 对话、WebDAV 同步、设置）约 3–5 万行 ArkTS；做到上游同等功能需 15 万行以上。人月规模 6–12+，且每次上游更新都要手工回灌。该估算是代码行数推算，不是排期承诺。

### 6.4 对比表（1–5，越高越好）
| 维度 | (a) ArkTS 原生重写 | (b) ArkWeb 套 Web 前端 + 桥接 | (b′) 推荐：(b) + 渐进原生化 | (c) 把 Tauri/Rust 直接移植到鸿蒙 |
|---|---|---|---|---|
| 可上架 | 5 | 3（3.5 条风险） | 4 | 2（Tauri 无官方鸿蒙目标，需自维护运行时） |
| 性能 | 5 | 3–4（M144，大文档要实测） | 4 | 3 |
| 维护成本 | 1 | 4 | 3 | 1 |
| 手机/平板适配 | 5 | 4（上游已有移动界面，平板靠断点） | 4–5 | 3 |
| 跟上游同步 | 1 | 5（补丁很小） | 4 | 4 |
| 首个可用版本 | 数月 | 数周 | 数周 + 持续迭代 | 不确定 |

### 6.5 Tauri/Rust 能力在鸿蒙上的替代（与路线无关，(a)(b) 都要）
| 能力 | 上游实现 | 鸿蒙替代（API 依据待逐项核验，见 AGENTS.md） | 优先级 |
|---|---|---|---|
| 文件读写、路径 | plugin-fs / path | `@ohos.file.fs`（`fileIo`）+ 应用沙箱目录 | 高 |
| 键值设置 | plugin-store | 沙箱 JSON（保持格式兼容）或 `preferences` | 高 |
| SQLite | sqlx / plugin-sql | `@ohos.data.relationalStore` | 高 |
| HTTP/AI 流式 | reqwest、plugin-http | `@ohos.net.http`（流式）或网页内 `fetch` | 高 |
| 搜索 | fuzzy/BM25/向量（Rust） | TS 重写，向量先暴力余弦 | 中 |
| 加密（`self_hosted_*`） | chacha20poly1305/x25519/argon2 | WebCrypto + 纯 JS，或 Rust→`.so`（NAPI）；须与上游格式字节兼容 | 中 |
| 安全存储 | keyring / android secure value | HUKS | 中 |
| 同步 | reqwest_dav、云盘文件夹 | TS WebDAV；文件夹用文件选择器授权 | 中 |
| OCR | ios_ocr / android_ocr | HMS 文字识别 | 低 |
| 文档解析/导入 | anydoc、Notion 导入 | JS 库或 NAPI | 低 |
| 对话框/分享/剪贴板/通知 | 对应插件 | `picker`、`share`、`pasteboard`、`notificationManager` | 中 |
| MCP stdio、终端、技能脚本 | 子进程 | 鸿蒙无子进程，不做；保留 HTTP 型 MCP | 不做 |
| 托盘、全局快捷键、截图、悬浮记录窗、更新器 | 桌面专属 | 不做 | 不做 |

## 7. 推荐与待用户讨论的点
推荐 **(b′)**：先用 (b) 在数周内得到可用版本并验证真机表现，同时把"原生壳 + 真实系统能力"作为上架卖点，按审核反馈和性能数据决定是否继续把列表/设置/记录页原生化。理由：重写 28 万行 TS 不现实；(b) 的补丁小，能跟上游；3.5 条风险可用原生能力缓解。

需要用户讨论：
1. 是否接受 (b′)；还是要为上架确定性直接走更多原生（工期显著增加）。→ 已确认 (b′)（STATUS；验证阶段 2026-12-17 完成后转正式开发）。
2. 平板：用上游桌面三栏界面（`core`，功能全但触控未优化）还是手机界面放大。
3. 先上架"精简版"（记录/编辑/AI/WebDAV）还是对齐全部功能。

## 8. 里程碑
- M0 完成：调研、版本核实、空工程构建、fork、约束文件。
- **验证阶段完成（2026-12-17）**：V-01~V-21，结论与证据见 `docs/VERIFICATION-SUMMARY.md`。没做的真机项已移到下面各里程碑。
- **下一阶段 = M1（正式开发第一步）**，草案如下，等用户确认后开工。
- M2：AI 流式、搜索、系统能力（选文件夹、语音识别等）、手机/平板布局（含 `isMobileDevice` 的处理、2in1/分屏）。
- M3：加密与同步；与电脑版互通（V-11 剩余部分）。
- M4：OCR/导入/打磨、上架材料；正式版 HAP 做 V-21 上架预演（只选 1 台优惠机型）。

### M1 范围草案：能离线记笔记的最小可用版

目标：在手机上打开应用，越过启动密码锁进入主页，在本地工作区新建、编辑、保存笔记，重启后还在。不联网也能用。

做：
1. 把 `harmony/` 原型做成正式外壳：前端以 `web.zip` 打包、首次启动解到沙箱，由拦截层供文件（沿用 `WebAssets.ets`，只给文本类型设编码）；外站请求默认拦截。
2. 修已知问题：返回键先退网页历史（照 probe8/probe9）；桥方法从 `asyncMethodList` 改到 `methodList` 返回 Promise，shim 先 `Promise.resolve`；桥的 `permission` 只放行本源。
3. 实现前端首屏要的原生命令（第 6 次云调试实测清单）：`plugin:store` 的 load/get/set/save，`plugin:fs` 的 exists 和读写、建目录、列目录、删除、改名（工作区用到的部分），`plugin:sql` 的 load/execute/select，`plugin:os` 的 locale，`plugin:http` 的 fetch，以及 `close_developer_tools`、`track_analytics_event`（空实现，不上报）、`set_mobile_system_bars`、`get_app_storefront_country_code`。
4. Rust 核心第一版（`notegen-core`）：只放 SQLite（自带编译，与电脑版同族）和原子写（临时文件 → fsync → 改名），经 N-API 给 ArkTS 调用，链接方式照 V-03（staticlib 链进 `libentry.so`，隐藏 Rust 符号）。
5. 没实现的命令统一报「未实现」并记日志，不让前端卡住。
6. 每个用到的鸿蒙接口按 AGENTS.md 在注释里写官方文档依据（API 26.0.0）。

不做（留到后面）：AI 对话、同步、搜索、OCR/语音/分享/通知、选文件夹、平板布局、上架。

完成标准（草案）：
- 模拟器和 1 台云真机上：启动进主页；新建一篇笔记、输入中英文、保存；划掉应用重开后笔记和设置都在；前端二级页按返回不退出应用；默认 0 个外部请求；全程无崩溃。
- 强杀测试：保存过程中强杀 100 次，设置和笔记 0 损坏（V-10 方法，在设备上跑）。
- 首个性能基线：云真机冷启动到主页的时间、内存（V-14/V-15 移过来的项），记下数值，暂不设门槛。
- 包体积记录在 PUBLISH.md（参考：验证阶段 HAP 10.5 MB）。
- 用户实机装上一次（需要用户申请调试证书并登记手机 UDID，`docs/SIGNING-STEPS.md`）。

## 9. 风险
1. ArkWeb 实际表现（首屏、大文档、软键盘）需真机验证；云真机登录由用户操作。
2. 审核 3.5 条（§6.2）。
3. GPL 与应用市场条款。
4. 上游迭代快，桥接层要对账新增命令（未实现命令统一报错并记录）。
5. 现有原型代码有若干 UNVERIFIED 平台行为（asyncMethodList、文件 API 细节、ArkTS 严格语法已由编译器验证但语义未验证），路线定后逐项补文档依据。

## 10. 需要用户
- 确认 M1 范围与完成标准（§8）。
- §7 的 2、3 两点（平板用哪套界面、首版范围）在 M2 前定。
- 之后：云真机登录（到那一步再叫）；用户实机的调试证书与 UDID；上架账号相关见 PUBLISH.md。
