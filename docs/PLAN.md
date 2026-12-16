# NoteGen → HarmonyOS 客户端移植计划

日期：2026-12-16　状态：调研完成，空 Stage 工程已构建出 .hap

## 1. 结论（先看这里）

| 项 | 结论 |
|---|---|
| 技术路线 | **(b) ArkWeb 内嵌上游 Web 前端 + ArkTS 原生壳 + 桥接层**，后续按需把热点能力换成原生 |
| 许可证 | 上游 **GPL-3.0**。可以移植、可以上架，但本移植版必须同样以 GPL-3.0 开源并附源码获取方式。上架条款是否冲突要用户确认（见 §3） |
| 工具链 | 命令行工具能构建空 Stage 工程，产出 .hap（未签名，15 KB）。已实测 |
| 模拟器 | 模拟器程序在，但**没有系统镜像**，需下载（见 §6） |
| 版本 | 本机 SDK 是 HarmonyOS 26.0.1（API 26）。"HarmonyOS 7"在本机 SDK 里对应的版本号体系是 26.x（见 §4） |

## 2. 上游技术栈（以仓库为准，克隆于 `upstream/`，提交 5247db2，应用版本 0.41.0）

- 外壳：**Tauri 2**（Rust 后端），前端 **Next.js 15（`output: "export"` 静态导出）+ React 19 + Tailwind 4 + shadcn/Radix**。
- 编辑器：Tiptap 3（富文本）+ CodeMirror 6（源码）+ Yjs；Markdown 为核心格式。
- 图表/展示：mermaid、KaTeX、@xyflow、cytoscape、recharts。
- AI：openai SDK + 自带 Rust 的流式调用（`ai_chat_completion_stream` 等）；MCP、Skills、插件系统（QuickJS 沙箱）。
- 本地存储：文件系统（Markdown 文件在 `$APPDATA/article`）+ SQLite（sqlx / plugin-sql）+ plugin-store（键值）。
- 同步：WebDAV、S3 类、Git 类、自托管（含 XChaCha20/X25519/Argon2 端到端加密，Rust 实现）、云盘文件夹同步。
- 已有移动端：Tauri 已支持 iOS/Android，前端有独立移动界面 `src/app/mobile/`（canvas、chat、record、setting、writing）。这是最大利好：手机 UI 已存在。
- 规模：前端 1239 个 ts/tsx 文件；其中 373 个用到 Tauri API。

### 功能清单（来自仓库目录与 README）
记录（文字/图片/截图/录音/链接/文件）→ AI 整理成 Markdown 笔记；Markdown 编辑（Tiptap/源码）；文件树/标签/搜索（模糊、BM25、向量）；AI 对话与写作；知识库/RAG；画布；OCR；多语言（next-intl）；同步与备份；插件/MCP/Skills；网页剪藏；桌面专属：托盘、全局快捷键、截图、悬浮记录窗、自动更新、终端。

## 3. 许可证与上架义务

- `LICENSE`：GNU GPL v3，版权 "2025 codexu"。README 写明 "released under GPL v3.0"。
- 在上游 README 与 LICENSE 中**未发现商标条款**。但"NoteGen"名称、图标、官网 notegen.top 归上游作者。上架用同名同图标，建议先征得作者同意；否则改名并换图标（我会在 PUBLISH.md 里标为待办）。
- 义务：①整个衍生作品（含 ArkTS 壳、桥接层）按 GPL-3.0 发布；②保留版权声明与许可证文本；③标明修改；④向用户提供对应源码（公开仓库 + 应用内"关于"页链接）；⑤不得附加更严格的限制。
- **风险（需用户知情）**：华为应用市场的分发协议/开发者协议有无"附加限制"与 GPL 冲突，我无法在登录前核实。同类先例是 GPL 软件上 Apple App Store 的争议。缓解：公开源码 + 作者书面授权（作者可对自己的代码另行授权）。上游官网有 "business" 商业合作页，可作联系入口。
- 第三方依赖：多为 MIT/Apache；移植时用脚本导出依赖许可证清单（待办）。
- README 中的赞助商图片/链接不随应用分发。

## 4. HarmonyOS 版本与工程模型（本机实测）

- Command Line Tools 26.0.1.450；hvigor 6.26.22；ohpm 26.0.1.220；codelinter 6.0.240；SDK `HarmonyOS 26.0.1`，**apiVersion 26**。自带 Node 22 与 JRE，不需另装。
- 版本说明：华为在新一代把版本号改为与 API 对齐（26.x）。用户说的 "HarmonyOS 7" 我按"本机 SDK 能构建的最新版"理解；`compatibleSdkVersion` 先设 `6.0.0(20)`，以便覆盖 6.x 设备，后续按目标机型再调。**待用户确认目标最低系统版本**。
- 应用模型：**Stage 模型**（UIAbility + ArkTS）。设备类型 `phone`、`tablet`（后续可加 `2in1`）。
- 构建命令（已通）：见 `tools/env.ps1`、`tools/build-hap.ps1`。环境变量只设在当前进程。
- 本机 SDK 已含：ArkWeb（`@ohos.web.webview`：`WebSchemeHandler`、`createWebMessagePorts`、`registerJavaScriptProxy`）、关系型库 `@ohos.data.relationalStore`（SQLite）、HUKS 密钥库、HMS 文字识别 `textRecognition`、可信 HTTP（`@ohos.net.http`）。

## 5. 路线对比

评分 1–5，越高越好。

| 维度 | (a) ArkTS 原生重写 | (b) ArkWeb + ArkTS 壳 + 桥接 | (c) Tauri/Rust 直接编到鸿蒙 |
|---|---|---|---|
| 可上架 | 5 | 4（WebView 套壳需有实质原生能力，审核可接受；离线内置前端资源） | 2（Tauri 无官方鸿蒙目标，社区方案未验证） |
| 性能 | 5 | 3–4（编辑器大文档需测） | 3 |
| 维护成本 | 1（1200 个文件、Tiptap/CodeMirror/mermaid 全要重写） | **4** | 2（要自己维护 Tauri 运行时移植） |
| 手机/平板适配 | 5 | 4（上游已有移动 UI；平板分栏用 CSS 断点 + 原生窗口事件注入） | 3 |
| 跟上游同步 | 1 | **5**（补丁小，可 rebase） | 4 |
| 工期 | 数月 | **数周** | 不确定 |

**选定 (b)**。理由：编辑器、渲染、AI 对话 UI 体量巨大，重写不现实；上游已有手机界面；Web 层可跟上游同步。原生部分只做：壳、文件/数据库/安全存储/网络桥、窗口与分屏、系统能力（分享、剪贴板、OCR、通知）。
后续混合：编辑体验若不达标，仅把"笔记列表/文件树/设置"换成 ArkUI 原生，编辑器仍留在 ArkWeb。

### 桥接设计
Tauri 前端通过 `window.__TAURI_INTERNALS__.invoke(cmd, args)` 与插件 IPC 调后端。做法：
1. 在页面加载前注入 `tauri-shim.js`，实现 `invoke`、`transformCallback`、事件 `listen/emit`，以及 `plugin:fs|*`、`plugin:store|*`、`plugin:sql|*`、`plugin:http|*`、`plugin:dialog|*`、`plugin:os|*`、`plugin:opener|*`、`plugin:clipboard-manager|*` 等。
2. 通道：ArkWeb `WebMessagePort`（双向、可传二进制）；大文件走 `WebSchemeHandler` 自定义协议（替代 Tauri 的 asset 协议，`protocol-asset` 用于图片显示）。
3. ArkTS 侧按命令名分发到各 Service。不改上游 1200 个文件，只加 shim 和少量补丁（平台判断 `isOhos`）。
4. 前端静态资源打进 `rawfile/`，用自定义 `https://appassets.local/` 一类的 scheme 加载，避免 file:// 限制。

## 6. Rust 后端能力在鸿蒙上的替代

上游共 154 个 `invoke` 命令、22 类 Tauri 插件。按优先级：

| 能力 | 上游实现 | 鸿蒙替代 | 阶段 |
|---|---|---|---|
| 文件读写、路径 | plugin-fs / path（135+58 处用到） | `@ohos.file.fs` + 应用沙箱目录；shim 实现 | M1 |
| 键值设置 | plugin-store（187 处） | 沙箱内 JSON 文件（保持格式兼容）或 `preferences` | M1 |
| SQLite | sqlx / plugin-sql | `relationalStore`；SQL 方言兼容需逐条验证 | M1 |
| HTTP/AI 流式 | reqwest + `ai_*` 命令、plugin-http | `@ohos.net.http`（流式用 `requestInStream`）或 WebView 内直接 `fetch`（需跨域放行） | M2 |
| 模糊/BM25/向量检索 | Rust（fuzzy-matcher、bm25_index、vector_search） | TS 重写（数据量不大）；向量先暴力余弦 | M2 |
| 端到端加密、哈希（`self_hosted_*`） | chacha20poly1305/x25519/argon2 | WebCrypto + 纯 JS（`@noble/*`）；或后期 Rust→`.so`（NAPI）。**注意与上游格式字节兼容** | M3 |
| 安全存储 | keyring / android secure value | HUKS + 加密偏好 | M3 |
| WebDAV/云盘文件夹同步 | reqwest_dav、cloud_folder_sync | TS 版 WebDAV（net.http）；文件夹用文件选择器授权 | M3 |
| 文档解析（anydoc）、Notion 导入、zip | Rust | JS 库（zip.js/mammoth 等）或 NAPI；优先级低 | M4 |
| OCR | ios_ocr/android_ocr | HMS `textRecognition` | M4 |
| 对话框/分享/剪贴板/通知 | 对应插件 | `picker`、`share`、`pasteboard`、`notificationManager` | M2 |
| 窗口/状态栏 | `set_mobile_system_bars` | `window` API（沉浸式、避让区） | M1 |
| MCP stdio、终端、技能脚本运行 | 子进程 | **鸿蒙不支持起子进程，砍掉**；仅保留 HTTP 型 MCP | 不做 |
| 托盘、全局快捷键、截图、悬浮记录窗、更新器、自启 | 桌面专属 | 不做；更新走应用市场 | 不做 |

## 7. 手机/平板适配要点

- 断点：用窗口宽度 `<600vp` 手机、`600–840` 中、`≥840` 平板分栏。原生壳监听 `windowSizeChange` 把宽度发给 Web，前端切换到上游的移动/桌面布局；平板用上游桌面三栏的精简版（待验证）。
- 分屏/悬浮窗：`module.json5` 设 `resizeable`；`orientation: auto_rotation_unspecified`；窗口大小变化不重建 Web 页。
- 输入：外接键盘快捷键（hotkeys-js 已用）、手写笔（`perfect-freehand` 画布）、软键盘避让（`avoidArea` → CSS 变量）。
- 深色模式：监听系统颜色模式，同步 `next-themes`。

## 8. 里程碑

- **M0（完成）**：调研、PLAN、空 Stage 工程出 .hap。
- **M1**：构建上游前端（pnpm build → `out/`）打进 rawfile；ArkWeb 壳 + shim（fs/store/sql/path/os）跑通首页与本地笔记创建；codelinter 过。
- **M2**：HTTP/AI 流式对话、搜索、对话框/分享/剪贴板、手机/平板布局。
- **M3**：加密与同步（WebDAV、自托管）、安全存储。
- **M4**：OCR、导入、打磨、性能；上架材料（PUBLISH.md）。

## 9. 风险

1. ArkWeb 的 Chromium 版本是否满足 Next 15 / Tiptap 3 构建目标（需真机或模拟器验证）。
2. 本机无模拟器镜像，也未验证虚拟化。不能运行就只能靠云真机。
3. `pnpm install` 需要走代理下载依赖，体积较大（上游 1200+ 文件，node_modules 预计数百 MB，低于 2 GB）。
4. GPL 与应用市场条款（见 §3）。
5. 上游迭代很快（版本 0.41.0），shim 要覆盖新增命令；用"未实现命令统一报错并记录"的方式控制。

## 10. 需要用户的事

1. 确认目标最低系统版本与"HarmonyOS 7"对应的设备（SDK 为 API 26）。
2. 同意移植版按 GPL-3.0 公开，并决定是否联系上游作者取得"NoteGen"名称/图标授权，或改名。
3. 模拟器：需下载系统镜像（预计数 GB，若超过 2 GB 我会先报告再下）。
4. 后续上架需用户的华为开发者账号（见 PUBLISH.md，M4 写）。
