# 任务 C：按功能模块评估「复用 / 适配 / 重写」（前端 + 原生能力依赖）

## 背景
项目：把开源软件 NoteGen（Tauri 2 + Next.js 15 + React 19）移植为 HarmonyOS 7（API 26.0.0）手机/平板/电脑统一应用。技术路线（已裁定）：用 ArkWeb 承载 NoteGen **原版前端**，外加原生宿主；复杂组件（Tiptap 编辑器、画布等）继续放在 ArkWeb，其余界面**逐步**改成 ArkUI 原生。现在要评估的是"每个功能模块到底要复用、适配还是重写"，**不能只按文件数量或行数判断**，要读代码判断它依赖什么。
上游源码 `C:/Users/yxxck/Workspaces/NoteGen-Harmony/upstream/`（只读，**不要修改**）。先读 `C:/Users/yxxck/Workspaces/NoteGen-Harmony/AGENTS.md`。
已知：前端 TS/TSX 约 28 万行，1239 文件；373 个文件用到 Tauri API；154 个 `invoke` 命令（清单见 `tools/scan-tauri.ps1` 的输出思路，你可自写脚本）；移动端界面在 `src/app/mobile/`（canvas、chat、components、record、setting、writing），桌面界面在 `src/app/core/`（main 下有 editor、canvas、mark、chat、knowledge…），另有 `quick-record`、`screenshot`、`screenshot-pin`、`print`、`editor-window` 等桌面专属窗口；共享逻辑在 `src/lib/`（sync、self-hosted-sync、agent、ai、wiki、plugins、skills、mcp、canvas、rag.ts…）、`src/stores/`、`src/db/`、`src/hooks/`、`src/components/`。`src/lib/check.ts` 的 `isMobileDevice()` 靠 `platform()` 判断移动端。

## 要产出（只写这些文件）
1. `tools/audit/scan-frontend.mjs`：可一键重跑的 Node v22 脚本（仅标准库），输出 `docs/audit/frontend-deps.json` 与 `docs/audit/frontend-deps.md`：对 `src/` 下每个功能目录（到二级或三级，粒度由你定，要能覆盖全部 TS/TSX）统计：文件数、行数、用到的每个 `@tauri-apps/*` 模块与具体 API（`invoke('cmd')` 的命令名、`plugin-fs` 的函数、`plugin-store` 文件名…）、是否用 `window`/`document` 之外的浏览器能力（`navigator.clipboard`、`MediaRecorder`、`getUserMedia`、`Worker`、`WebAssembly`、`SharedArrayBuffer`、`Notification`、`IndexedDB`、`File System Access`、`SpeechRecognition` 等）、是否用 Next 特性（`next/navigation`、`next-intl`、动态路由、API 路由 —— 静态导出下不可用的）。
2. `docs/audit/feature-modules.md`：**功能模块清单**。每个模块一节，包含：
   - 模块名、对应源码路径（目录/关键文件）、行数；
   - **你实际读了哪些文件、读到什么**（至少列 2–5 个关键文件及要点，例如"`editor/index.tsx` 用 Tiptap 3，扩展 X/Y/Z，粘贴走 `plugin-clipboard-manager`…"）；
   - 依赖的原生能力（Tauri 命令/插件名，逐个列），以及鸿蒙上的可能替代方式（只写思路，平台行为未核实则标"未验证"）；
   - 判定：`复用`（几乎原样）/ `适配`（改桥接或少量代码，说明改哪里）/ `重写`（用 ArkTS/ArkUI 或 TS 另写，说明为什么）/ `砍掉`（桌面专属或无法支持，说明依据）；
   - 判定理由与"留在 ArkWeb 还是适合 ArkUI 原生化"的倾向（给出原因：交互复杂度、输入法/选区/拖拽依赖、性能、系统集成度）。
   覆盖范围至少包括：笔记编辑（Tiptap 富文本、CodeMirror 源码模式、Markdown 往返转换、图片/表格/数学公式/mermaid/代码块高亮）、文件树与标签、记录（文字/图片/截图/录音/链接/文件）、搜索（模糊/BM25/向量、对应 Rust 命令）、AI 对话与 Agent、写作辅助、知识库/RAG/Wiki、画布（`canvas`、`@xyflow`、`perfect-freehand` 手写）、设置（模型/同步/主题/语言）、同步 UI 与逻辑、备份/导入导出（Notion 导入、zip）、插件/Skills/MCP、OCR、网页剪藏、分享/剪贴板/通知/打开外部链接、桌面专属窗口（quick-record/screenshot/print/editor-window/tray/global shortcut/updater/terminal）、国际化、主题与深色模式、响应式布局与移动端界面（`src/app/mobile`）、状态管理（zustand stores）。
3. 汇总一节"三端（手机/平板/电脑）界面建议"：基于 `src/app/mobile` 与 `src/app/core` 的实际布局代码（读 `layout.tsx`、`use-mobile.tsx`、`react-resizable-panels` 用法、断点、触控/键盘事件、`hotkeys-js` 快捷键），回答：平板应该走哪套界面（桌面三栏 / 手机界面放大 / 混合）？各自需要改什么？列出依据（文件与要点）。
4. 汇总一节"首版范围建议"：按"必须/应该/可延后/不做"分类，说明每类的依据。
5. 汇总一节"留在 ArkWeb vs 可原生化（ArkUI）"：从交互与系统集成角度，逐模块给出倾向与理由，标出**绝不应原生化**的（Tiptap 编辑区、画布等）以及原生化收益最大的（文件树/列表/设置/导航/记录入口等），并指出原生化时需要的 Web↔原生接口（只列接口名与数据形状，不实现）。

## 纪律
- 不要靠目录大小下判断；每个判定必须有"读了什么"的依据；没读就标 `未读，待核`。
- 只读上游；只写 `docs/audit/` 与 `tools/audit/` 下属于你的文件；不 `git add/commit`。
- 涉及 HarmonyOS/ArkWeb/ArkUI 平台行为的结论需官方文档依据（`tools/doc-search.ps1`、`tools/doc-fetch.ps1`，用法见脚本头；输出到文件再读，控制台是 GBK 会乱码）；不查就标"未验证"。已缓存的官方文档在 `docs/audit/docs-cache/`（含 ArkWeb 的 JS 桥接、本地资源、拦截请求、离线 Web 组件、数据通道，以及自由窗口、云调试），可直接读并引用其 objectId。
- 完成后用一段话汇报：写了哪些文件、最关键的 5 个发现、哪些地方标了未读/未验证。
