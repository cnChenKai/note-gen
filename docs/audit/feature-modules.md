# NoteGen 前端功能模块评估：复用 / 适配 / 重写 / 砍掉

任务 C 产出。基线：上游 `upstream/`（`codexu/note-gen`，应用 0.41.0），目标 HarmonyOS 7（API 26.0.0），路线「ArkWeb 承载原版前端 + 原生宿主，复杂组件留在 ArkWeb，其余逐步 ArkUI 原生化」。

配套自动扫描：`tools/audit/scan-frontend.mjs` → `docs/audit/frontend-deps.json` / `frontend-deps.md`（每个功能目录的文件数、行数、Tauri 模块与具体 API、invoke 命令、浏览器能力、Next 特性）。本文的行数均来自该扫描（TS/TSX，不含 CSS）。

## 0. 怎么读这份文档

- 「读了什么」一栏只写我实际打开读过的文件和读到的内容（含行号）。没读的结论标 `未读，待核`。
- 平台行为（ArkWeb、ArkUI、系统 Kit）只有在 `docs/audit/docs-cache/` 里有官方文档原文时才下结论，引用格式 `[objectId]`；没有就标 `未验证`。
- 判定：`复用`（几乎原样）/ `适配`（改桥接层或少量代码）/ `重写`（用 ArkTS/ArkUI 或 TS 另写）/ `砍掉`（桌面专属或无法支持）。
- 「倾向」：`ArkWeb` 留在网页里；`ArkUI` 适合原生化；`宿主` 是纯原生能力（无界面）。
- 术语：「shim」指在 Web 侧实现的、替代 Tauri 的桥接层。「上游移动端」指 Tauri 的 Android/iOS 构建，其入口是 `src-tauri/src/lib.rs`，桌面入口是 `src-tauri/src/main.rs`。

## 1. 先说五个贯穿全局的发现

这些发现决定了后面几乎每个模块的判定，所以放在前面。

### 1.1 所有 Tauri 调用都收敛在 `window.__TAURI_INTERNALS__`，可以在协议层做一个 shim

读了 `upstream/node_modules/@tauri-apps/api/core.js`：`invoke()` 只有一行 `return window.__TAURI_INTERNALS__.invoke(cmd, args, options)`（第 201–202 行），`Channel` 走 `transformCallback`/`unregisterCallback`（第 72、118 行），`convertFileSrc` 走 `__TAURI_INTERNALS__.convertFileSrc`（第 234–235 行）。`plugin-fs`、`plugin-sql` 等插件的 JS 只是 `invoke('plugin:fs|read', …)`、`invoke('plugin:sql|execute', …)` 这类调用（`plugin-fs/dist-js/index.js`、`plugin-sql/dist-js/index.js`）。

含义：如果宿主在页面里提供 `window.__TAURI_INTERNALS__`（`invoke` / `transformCallback` / `convertFileSrc` / `unregisterCallback`），并在原生侧实现 `plugin:*|*` 与 154 个应用命令，373 个用到 Tauri 的前端文件**不用改一行**。备选做法是在打包时用别名把 `@tauri-apps/*` 指向自写模块（改动面也在构建配置，不在业务文件）。两条路都需要先实现命令集；两者的取舍留给路线讨论。`__TAURI_INTERNALS__` 的二进制响应（`plugin:fs|read_file` 返回 ArrayBuffer）与 `Channel` 的具体消息格式我只读了 JS 一侧，原生侧要怎么回包 `未验证`。

规模（`frontend-deps.md` §2）：`plugin-store` 192 个文件、`plugin-fs` 143、`api/core` 79、`api/path` 61、`plugin-dialog` 42、`plugin-os` 40、`plugin-http` 31、`plugin-opener` 28、`api/event` 20、`api/window` 19、剪贴板 17、其余各不足 10。

### 1.2 上游已经把"手机能用的集合"划出来了

`src-tauri/src/main.rs`（桌面入口）注册 `browser`、`tray`、`web_clipper`、`local_mcp`、`screenshot`、`quick_record`、`deep_link`、`updater`、`global_shortcut`、`autostart`；`src-tauri/src/lib.rs`（移动入口）里这些模块不存在（`printing` 两个入口都有），另外用 `#[cfg(not(any(target_os = "android", target_os = "ios")))]` 排除了 `skill_runtime`（跑 Python/Node 脚本）、`plugin_terminal`、插件市场安装（`plugin_install_market`、`plugin_import_local`、`plugin_uninstall` 等）和 `open_developer_tools`。所以"首版范围"可以直接以上游移动端为参照，不用自己猜。

### 1.3 手机界面是桌面组件的薄壳

69 个移动端文件里 38 个直接 import `@/app/core/…`，涉及 75 个不同的桌面模块（`main/mark` 15、`setting/sync` 11、`main/chat` 8、`setting/editor` 8、`main/file` 6）。`app/mobile/chat/page.tsx` 只有 18 行：渲染 `ChatContent` 和 `ChatInput`（桌面组件）。`app/mobile/writing/mobile-editor.tsx` 直接用桌面的 `TipTapEditor`。`app/mobile/setting/pages/*` 大量复用 `app/core/setting/*` 的表单。真正手机独有的只有：导航壳（`mobile/layout.tsx`、`app-footbar.tsx`）、写作页的文件浏览（`writing/custom-header.tsx`）、记录流（`record/mobile-record-stream.tsx` 933 行）、"我"页和抽屉。**所以原生化 Web 侧的组件，一份工作量同时服务手机、平板和电脑。**

### 1.4 路由与资源加载需要宿主做 URL 映射

`next.config.ts` 是 `output: "export"`；已实测导出 `upstream/out` 共 34.3 MB，页面是 `core/main.html`（不是 `core/main/index.html`），另有 60 个 `*.txt`（App Router 的 RSC 载荷，如 `core/main.txt`）。没有动态路由目录，没有 API 路由（扫描结果：`dynamicRouteDirs` 与 `apiRoutes` 均为空）。代码里写死了根路径资源：`new window.Worker('/plugin-runtime.js')`（`lib/plugins/runtime/community-runtime.ts:190`）、`new window.Worker('/markdown-lexer.js?v=…', {type:'module'})`（`markdown-lexer-async.ts`）。官方文档说明 `resource://rawfile` 与 Next 根路径不兼容时用 `onInterceptRequest` 或 `SchemeHandler`（见 `docs/PLAN.md` §6.1，依据 [web-resource-interception-request-mgmt]、[web-scheme-handler]）。**ArkWeb 能否在自定义 scheme 下启动 module Worker、`crypto.subtle`、`getUserMedia` 是否要求"安全上下文"，缓存的官方文档没写，标 `未验证`**（`web-rtc` 示例里的报错文案提到"HTTPS 环境"，只能算旁证）。

### 1.5 本地图片、数据库、AI 流式各有一个"咽喉点"

- 本地图片：全部经 `convertFileSrc`（`lib/utils.ts:43,62` 的 `convertImage` / `convertImageByWorkspace`，另 `canvas-thumbnail.tsx`、`control-scan.tsx`、`response-controls.tsx` 等共 6 处），生成 `asset://` 地址；`image-src.ts` 把 `asset://`、`tauri://`、`data:`、`blob:` 视为已解析。宿主只要让 `convertFileSrc` 返回自己能拦截的 URL，图片链路就通。
- 数据库：`db/index.ts` 用 `plugin-sql` 打开 `sqlite:note.db`，建表、触发器、`json_each`/`json_group_array`/`json_set`/`json_extract`（`db/marks.ts`）都写在 TS 里；`lib/bm25-disk.ts` 另开 `sqlite:bm25.db`，用了 `INSTEAD OF INSERT` 触发器挂在视图上做原子写入。官方 RDB 文档写明 RDB 底层是 SQLite，支持事务、索引、视图、触发器、外键（[data-persistence-by-rdb-store] 第 17 行），但 `INSTEAD OF` 触发器和 JSON1 函数没有写，`未验证`。
- AI：所有请求经 `lib/ai/tauri-client.ts` 一个文件（`invoke('ai_chat_completion_stream', {request, onEvent: Channel})` 等 9 个命令），上层用的是 `OpenAICompatibleClient` 接口。这是替换网络层的唯一入口。

---

## 2. 功能模块清单

每个模块的行数取自 `frontend-deps.md`。「读了什么」里的文件都是我打开读过的。

### M01 笔记编辑（Tiptap 富文本编辑区）

- **路径**：`src/app/core/main/editor/markdown/`（tiptap-editor.tsx 8507 行，style.css 2048 行，outline.tsx 1234，bubble-menu.tsx 994，slash-command/suggestion.tsx 973，image-node-view.ts 943，md-editor-wrapper.tsx 528 等）；整个 `app/core/main/editor` 118 文件 38710 行。移动端入口 `app/mobile/writing/mobile-editor.tsx`。
- **读了什么**：
  - `tiptap-editor.tsx`：全部 import（第 1–140 行附近）。Tiptap 3：StarterKit、Link、Underline、TextAlign、Typography、Dropcursor、Table 系列、Image、CharacterCount、`@sereneinserenade/tiptap-search-and-replace`、`@tiptap/pm`（model/state/view/history/transform），另有自写扩展：math、mermaid、wiki 元数据/引用、GitHub 风格提示块、颜色标记、标题折叠、斜杠命令、块拖拽手柄。协作编辑用 Yjs（`@/lib/self-hosted-sync/markdown-collaboration`）。
  - 同文件的 Tauri 使用点只有几处：`openPath/openUrl`（第 45 行，4705 行调用）、`dialog.open` + `fs.readFile`（5759–5771，选图插入）、`readFile(…, {baseDir: AppData})`（6815）、`appDataDir/join`。其余是 DOM：`ClipboardEvent`（5379、5602）、`navigator.clipboard.writeText`（714）、`serializeForClipboard`（5634）。
  - `use-mobile-caret.ts`（157 行）：用 `visualViewport`、`getSelection`、`createRange` 在输入法组合态里测光标位置，并读 `getFloatingKeyboardRect()`。
  - `mobile-writing-toolbar.tsx`、`mobile-editor-context-bar.tsx`、`mobile-editor-more-sheet.tsx` 只读了文件名和行数，`未读，待核`。
- **原生依赖**：`plugin-opener`（外链/打开路径）、`plugin-dialog.open`（选图）、`plugin-fs`（读图）、`api/path`；手机端依赖宿主发 `notegen:android-ime` / `notegen:ios-floating-keyboard` 事件（见 M23）。
- **鸿蒙替代思路**：以上都落到 §1.1 的 shim：openUrl→`Want`/浏览器，dialog.open→`DocumentViewPicker`/`PhotoViewPicker`（`web-file-upload` 文档示例用 `onShowFileSelector` + `picker.DocumentViewPicker`，[web-file-upload]），readFile→宿主文件接口。键盘避让：ArkWeb 支持 `RESIZE_CONTENT`/`RESIZE_VISUAL`/`OVERLAYS_CONTENT` 三种模式（[web-docking-softkeyboard]），上游的 `visualViewport` 逻辑能否原样工作 `未验证`。
- **判定**：`复用`（编辑器本体）+ `适配`（桥接层与键盘事件）。
- **理由与倾向**：**ArkWeb，绝不原生化**。Tiptap/ProseMirror 的选区、IME 组合态、拖拽、撤销栈、协作光标都在 DOM 里，8500 行单文件里每个 `Plugin`/`NodeView` 都依赖 `contenteditable`，原生重写等于重写一个编辑器。性能：上游已做了视口激活（`viewport-activation.ts`）、分块高亮（`viewport-lowlight-plugin.ts`）、大文档降级（`large-markdown.ts`）。

### M02 Markdown 往返转换与导出

- **路径**：`editor/markdown/schema-markdown.ts`（192）、`markdown-tokenizers.ts`（256）、`markdown-lexer-async.ts`（222）、`markdown-lexer-worker.ts`（32）、`markdown-export.ts`（797）、`lib/markdown/`（3 文件 592 行）、`lib/markdown-to-plain-text.ts`、`lib/markdown-file-link.ts`、`lib/markdown-image-path.ts`、`lib/markdown-media-path.ts`（457）。
- **读了什么**：
  - `schema-markdown.ts` 头部：用 `@tiptap/markdown` 的 `MarkdownManager`，把后台 Worker 算好的 `marked` token 通过 `instance.lexer` 注入，规避主线程解析。
  - `markdown-lexer-async.ts`：`new window.Worker('/markdown-lexer.js?v=…', {type:'module'})`，队列上限 4、超时 10 秒、失败后 30 秒内不重试（常量在文件顶部），失败时回落主线程。构建脚本 `package.json` 的 `markdown-lexer:build` 用 esbuild 产出 `public/markdown-lexer.js`（222 KB，已在 `out/` 里核实）。
  - `markdown-export.ts` 头部：导出格式 `markdown | html | json | pdf`；PDF 走 Tauri 新建打印窗口（`tauri://created`、`tauri://error`，659–662 行）+ `invoke('print_webview')`（`app/print/page.tsx`）；保存用 `plugin-dialog.save` + `writeTextFile`。
- **原生依赖**：Worker（浏览器能力）；导出依赖 `plugin-dialog.save`、`plugin-fs`、`api/webviewWindow`（新建窗口）、`print_webview`。
- **鸿蒙替代思路**：Worker 失败时自动回落主线程，所以即使 module Worker 在自定义 scheme 下不可用，功能也不丢，只是大文档变慢；是否可用 `未验证`。PDF 导出：ArkWeb 支持 `window.print()` 拉起打印适配器并生成 PDF，需 `ohos.permission.PRINT`（[web-print]），可替换"新建 Tauri 窗口再打印"的做法；HTML/Markdown/JSON 导出走保存文件选择器。
- **判定**：往返转换 `复用`；导出 `适配`（改 `markdown-export.ts` 里的 PDF 分支与保存路径）。
- **倾向**：ArkWeb（与编辑器同一运行时）。

### M03 CodeMirror 源码模式

- **路径**：`editor/markdown/source-markdown-editor.tsx`（798 行）、`source-markdown-language.ts`（109）。
- **读了什么**：`source-markdown-editor.tsx` 头部 import：`@codemirror/commands`（history、indentWithTab、invertedEffects）、`lang-css`、`@codemirror/language`、`search`、`state`、`view`（Decoration、drawSelection、highlightActiveLine）；`@notegen/plugin-api` 的 `PluginError`。全部纯 DOM，无 Tauri 引用（扫描 `app/core/main/editor` 的 Tauri 引用集中在 `tiptap-editor.tsx`、`browser-panel.tsx`、`image-editor.tsx` 等，不含此文件）。
- **判定**：`复用`。**倾向**：ArkWeb，不原生化（理由同 M01）。注意 CodeMirror 6 在触屏上的选择手柄和 IME 行为 `未验证`，需真机。

### M04 富内容块：图片、表格、数学公式、mermaid、代码高亮

- **路径**：`image-node-view.ts`（943）、`image-bubble-menu.tsx`（323）、`table-*.tsx`（268/235/152）、`math-extension.tsx`（418）、`math-editor-dialog.tsx`（132）、`mermaid-extension.tsx`（326）、`code-block-*.ts(x)`、`viewport-lowlight-plugin.ts`（387）、`lib/code-highlighter.ts`（212）、`lib/infographic.ts`（173）。
- **读了什么**：
  - `mermaid-extension.tsx`：`import('mermaid')` 懒加载，`securityLevel: 'loose'`，渲染排成串行队列（`mermaidRenderQueue`），进入视口才渲染（`useViewportActivation`）。
  - `code-block-extension.ts`：基于 `@tiptap/extension-code-block` 重写 `parseMarkdown/renderMarkdown`（注释写明修复 note-gen #1195：保留 `~~~` 围栏），NodeView 自写，高亮由 `viewport-lowlight-plugin` 分块执行。
  - `image-src.ts`：见 §1.5，`shouldTransformImageSrcToWorkspaceAsset` 决定哪些 src 要转成工作区资源。
  - 数学公式用 KaTeX（`tiptap-editor.tsx` 引入 `katex/dist/katex.min.css`）；`@antv/infographic`、`recharts`、`cytoscape` 在源码中只出现在 `lib/infographic.ts`、`canvas/nodes/canvas-chart.tsx`、wiki 图谱两个文件（grep 结果）；`shiki` 在 `package.json` 里，但 grep `from 'shiki'` 无结果，未确认谁在用。
- **原生依赖**：图片依赖 §1.5 的 `convertFileSrc`；其余无。
- **判定**：`复用`；图片 `适配`（仅 URL 转换）。**倾向**：ArkWeb。mermaid/KaTeX 体积大但在首次出现时才加载。

### M05 图片编辑器与标注

- **路径**：`editor/image/image-editor.tsx`（877）、`image-annotation-canvas.tsx`（253）、`lib/screenshot-editor.ts`（203）；依赖 `cropperjs`、`react-advanced-cropper`。
- **读了什么**：只读了文件清单、`lib/image-picker.ts`（用 `<input type=file accept=image/*>`，26 行）。`image-editor.tsx` 本体 `未读，待核`。
- **判定**：暂定 `复用`（Canvas 2D + DOM）；保存路径走 `plugin-fs`，`适配`。**倾向**：ArkWeb。

### M06 文件树、标签页与工作区

- **路径**：`app/core/main/file/`（43 文件 9593 行；file-manager.tsx 1247、file-item.tsx 1145、file-more-menu.tsx 455、file-footer.tsx 450、file-dnd.ts 293）；`editor/tab-bar.tsx`（517）、`editor-layout.tsx`（2056）、`editor-group-layout.ts`（773）；`stores/article.ts`（4493 行）；`lib/workspace.ts`（222）、`lib/files.ts`（167）；手机版 `app/mobile/writing/`（9 文件 2170 行）。
- **读了什么**：
  - `use-file-tree.ts`：`@headless-tree/core`（`hotkeysCoreFeature`、`selectionFeature`、`syncDataLoaderFeature`），数据来自 `DirTree`。
  - `file-manager.tsx`：`@tanstack/react-virtual` 虚拟列表（892 行）、Radix `ContextMenu`（右键菜单，1164–1232 行）。
  - `file-dnd.ts`：HTML5 `DataTransfer`，自定义 MIME，有 WebKit 在 `dragover` 阶段隐藏 payload 的兼容注释（93 行附近）。
  - `use-workspace-file-watcher.ts`：`plugin-fs` 的 `watch` 返回 `WatchEvent`（含 `rename` 的 `from/to/both`），再换算成工作区相对路径。**这是上游唯一依赖文件系统监听的地方**（扫描：`watch` 只出现 2 次）。
  - `lib/workspace.ts`：默认工作区是 `AppData/article`；可设置**任意绝对路径**为自定义工作区（`getFilePathOptions` 对绝对路径直接返回，不带 `baseDir`）。
  - `stores/article.ts`：大量 `exists/mkdir/readDir/readTextFile/writeTextFile/stat`（2457–3720 行），文件树的加载、重命名、乐观更新都在这个 4493 行 store 里。
  - 手机：`mobile/writing/writing-screen.tsx` 用 `files | editor` 两个视图切换；`custom-header.tsx` 导入 `fs`（readDir/copyFile/rename/stat）和 `mobile/writing/entry-list-item.tsx`（含触摸事件）做**下钻式文件列表**，与桌面树不是同一套 UI。
  - `editor-layout.tsx`：由 import 与 `tab.kind === 'blank'` 判断，标签内容有 markdown 编辑、记录详情（`MarkDetailPanel`）、画布（`CanvasEditor`）、图片（`ImageEditor`）、文件夹（`FolderView`，含 wiki 图谱）、浏览器（`BrowserPanel`）、空白页；多分组拆分由 `editor-group-layout.ts` 管理（该文件内部未读）。
- **原生依赖**：`plugin-fs` 全套（`exists` 70 处、`mkdir` 50、`readDir` 28、`remove` 20、`rename` 7、`copyFile` 10、`stat/lstat` 32）、`watch`、`api/path.appDataDir/join`、`plugin-dialog.open`（选工作区）、`move_paths_to_trash`（系统回收站，桌面）。
- **鸿蒙替代思路**：沙箱内工作区可行（应用沙箱目录，[app-sandbox-directory]）。"任意绝对路径"的自定义工作区在鸿蒙上需要改为用户选择的文档目录 URI，授权能否持久、能否像路径一样递归访问，缓存文档没有写，`未验证`。文件监听：鸿蒙是否有可在 Web 侧订阅的变更事件，`未验证`；退路是只监听应用自己的写入和进入前台时扫描。
- **判定**：`适配`（Web 侧逻辑与 `fs` 接口保持；宿主实现 `fs`/`watch`）。手机下钻式文件列表是**原生化收益最大的候选**。
- **倾向**：桌面树/标签栏：先 ArkWeb，之后可将"文件树"整体原生化（ArkUI `List`/`Tree` 懒加载，数据形状见 §7）。手机文件浏览：ArkUI。标签页与分栏编辑区：ArkWeb（与编辑区同窗口、拖拽标签依赖 DOM 拖拽）。

### M07 记录（文字 / 图片 / 链接 / 文件 / 待办）与标签

- **路径**：`app/core/main/mark/`（49 文件 11301 行；mark-item.tsx 1120、mark-detail-panel.tsx 1034、organize-notes.tsx 1461、control-*.tsx、tag-manage.tsx 430）；`db/marks.ts`（594）、`db/tags.ts`（259）、`stores/mark.ts`（668）、`stores/tag.ts`（315）；手机 `app/mobile/record/`（8 文件 2187 行，mobile-record-stream.tsx 933）、`components/mobile-record-tools.tsx`。
- **读了什么**：
  - `db/marks.ts`：`Mark.type` 取值 `scan | text | image | link | file | recording | todo`；列表预览用 SQL 里的 `json_set/json_extract/json_valid`；标签匹配用 `json_each` 子查询（RECORD_TAG_MATCH_SQL）。
  - `control-image.tsx`：手机选图用隐藏 `<input type=file>`（379 行）+ `isMobileDevice()`；桌面用 `plugin-dialog.open`。`lib/image-picker.ts` 同样是 `input[type=file]`。
  - `control-file.tsx`：`platform() === 'android'` 才调 `take_android_markdown_files`、`pick_android_record_file`（安卓选择/接收文件入口；`lib.rs` 里 `pick_android_record_file`、`take_android_markdown_files` 仅 Android，`open_record_file` 在 Android 与 iOS）；其余平台走 `plugin-dialog.open` + `readTextFile`。
  - `control-link.tsx`：`tauri-plugin-clipboard-api` 的 `hasText/readText`；桌面内嵌浏览器抓正文用 `invoke('browser_get_content')`。
  - `mobile/layout.tsx`：六个 `Control*`（Text/Recording/Image/Link/File/Todo）以隐藏组件常驻挂载，通过 `emitter`（mitt）事件被 Dock 的"+"抽屉触发。
  - `app-footbar.tsx`：五个入口：对话、写作、"+"快速记录、记录、画布；支持左右滑动切换（`touchstart/touchend`，阈值 72px）。
- **原生依赖**：`plugin-fs`（图片、录音写入 `AppData`）、`plugin-dialog`、剪贴板、`execute_record_transaction`（Rust 事务）。
- **鸿蒙替代思路**：选图/选文件可借 ArkWeb 的 `onShowFileSelector`（[web-file-upload]），上游手机端的 `<input type=file>` 路径因此可用；"系统分享进来一个 Markdown 文件"在 Android 上是专用插件，鸿蒙需要 Share Kit/Want 接收端，`未验证`（系统分享文档只读了目录，[system-share]）。
- **判定**：数据层 `适配`（db 与事务）；`mark-*` UI `复用`；记录入口（Dock + 抽屉 + 记录流列表）`重写为 ArkUI` 收益最大。
- **倾向**：记录列表/记录流、Dock、快速记录抽屉：ArkUI。记录详情编辑、`organize-notes`（AI 整理对话框）：ArkWeb（含 Tiptap）。

### M08 截图与屏幕采集（桌面专属）

- **路径**：`app/screenshot`（671）、`app/screenshot-pin`（349）、`control-scan.tsx`（823）、`lib/desktop-screenshot.ts`、`lib/screenshot-editor.ts`、`components/desktop-screenshot-bridge.tsx`；Rust `screenshot.rs`（68 KB）、`screenshot_cleanup.rs`。
- **读了什么**：`control-scan.tsx` 的 `invoke('screenshot')` 返回屏幕/窗口图片列表（含 `capture_id`），再用 `convertFileSrc` 展示；`pin_screenshot` 钉图；`lib.rs`（移动入口）不含 `screenshot` 模块（§1.2）。
- **判定**：`砍掉`（依据：上游移动端没有；全局屏幕/窗口采集在手机无对应）。PC/平板上"截图记录"`可延后`，思路是系统截屏后用相册/文件选择器导入。
- **倾向**：不适用。

### M09 录音（记录类型 recording）与语音输入/朗读

- **路径**：`control-recording.tsx`（392）、`stores/recording.ts`（202）、`lib/audio.ts`（266）、`lib/speech/`（10 文件 671 行）、`stores/speech-recognition.ts`（227）、`app/core/main/chat/chat-voice-input.tsx`（328）；Rust `ai.rs` 的 `ai_transcribe_stream/append`、`ai_speech_stream`。
- **读了什么**：
  - `stores/recording.ts`：`navigator.mediaDevices.getUserMedia({audio:true})` + `MediaRecorder`，按 `isTypeSupported` 选 mime（48–92 行）。
  - `lib/speech/capabilities.ts`：能力检测 `speechSynthesis`、`SpeechRecognition/webkitSpeechRecognition`；`dictation.ts`/`playback.ts`/`connection.ts` 用 `AudioContext`，注释里写明 MediaRecorder 作为备份。
  - `lib/audio.ts`：`SpeechSynthesisUtterance` 本地朗读，失败回落到云 TTS（174 行）。
  - `lib/ai/tauri-client.ts`：`invokeSpeechStream`、转写流经 Rust 命令。
- **鸿蒙替代思路**：ArkWeb 可通过 W3C `getUserMedia` 访问麦克风，前提是声明权限并在 `onPermissionRequest` 里处理（[web-rtc]）。`MediaRecorder` 的 mime 支持、Web Speech API 是否存在，文档没写，`未验证`；上游本身对缺失有回落（能力检测 + 云端转写），所以最坏情况是本地听写/朗读不可用。鸿蒙系统自带 Core Speech Kit：语音识别（短语音≤60 秒、长语音≤8 小时，[speechrecognizer-guide]）与文本转语音（≤10000 字符，[texttospeech-guide]），可作为宿主能力，具体语种与设备限制我只读了开头，`未验证`。
- **判定**：录音 `复用`（待真机验证 MediaRecorder）；听写/朗读 `适配`（能力检测回落已有，加宿主 STT/TTS 作为可选来源）。
- **倾向**：ArkWeb（录音组件嵌在记录流程里）；系统 STT/TTS 做成宿主接口。

### M10 搜索：模糊 / BM25 / 向量

- **路径**：`lib/fuzzy-search.ts`（128）、`lib/search-utils.ts`（204）、`lib/bm25*.ts`（288 + 197 + 157 + 221）、`lib/knowledge-search.ts`（651）、`lib/knowledge-index.ts`（286）、`lib/lexical-tokenizer.ts`、`lib/rag.ts`（1362）、`db/vector.ts`（283）、`stores/vector.ts`、`app/core/main/sidebar-search.tsx`；Rust `fuzzy_search.rs`、`article_search.rs`（含 `search_article_fuzzy`）、`bm25_index.rs`、`vector_search.rs`。
- **读了什么**：
  - `fuzzy-search.ts`：`RustFuzzySearch` 类，调用 `fuzzy_search` / `fuzzy_search_parallel`，匹配信息含 `indices`。
  - `rag.ts:844`：`invoke('search_article_fuzzy')` 返回 `{file, score, snippet}[][]`，在 Rust 里读工作区文件做模糊匹配。
  - `bm25-disk.ts`：BM25 索引存在独立 SQLite（`sqlite:bm25.db`），表 `workspaces/sources/chunks/bodies/postings`，用 `INSTEAD OF INSERT` 触发器挂视图做"带冲突检测的原子写入"，另有 Rust 命令 `replace_bm25_source`。
  - `db/vector.ts` 与 `vector_search.rs`：向量以 BLOB 存 SQLite，`search_vector_documents` 在 Rust 里逐条做余弦相似度（`cosine`，第 133 行）。嵌入由 AI 接口生成（`lib/ai/embedding.ts` 经 `invokeAiJson`）。
  - `sidebar-search.tsx`：UI 组合 `searchKnowledge`（混合检索）与本地 `search`（`search-utils.ts`），无 Tauri 直接依赖。
- **原生依赖**：`plugin-sql`（两个库）、Rust 命令 `fuzzy_search(_parallel)`、`search_article_fuzzy`、`replace_bm25_source`、`read/write/search_vector_documents`（共 7 个）。
- **鸿蒙替代思路**：这 7 个命令是"Rust 做计算"，逻辑上都可以用 TS 在 Web Worker 里重写（余弦、BM25 排序、模糊匹配没有平台依赖），代价是性能；或者在宿主用 ArkTS/NAPI。向量规模大时哪个更合适，需要实测。SQL 部分取决于 §1.5 里 SQLite 的能力。
- **判定**：`适配`（计算命令改实现，SQL 方言需验证）。
- **倾向**：搜索输入与结果列表可 ArkUI（简单列表）；检索引擎在宿主或 Worker，不在 UI 层。

### M11 AI 对话与 Agent

- **路径**：`app/core/main/chat/`（77 文件 14565 行；chat-input.tsx 1981、chat-send.tsx 1643、chat-content.tsx 793、agent-run-timeline.tsx 782）、`lib/ai/`（27 文件 6218）、`lib/agent/`（28 文件 9169）+ `lib/agent/tools/`（21 文件 7539）、`lib/chat-ui/`（15）、`components/chat-ui/`（12）、`stores/chat.ts`（754）、`db/chats.ts`（732）、`db/conversations.ts`（388）；手机 `app/mobile/chat/`（12 文件 861 行，复用桌面）。
- **读了什么**：
  - `lib/ai/tauri-client.ts`：对 openai SDK 做了适配层 `createTauriOpenAIClient`，只暴露 `chat.completions.create`（流式/非流式）和 `models.list`；流式用 `Channel<StreamEvent<T>>` 收 `chunk/error/done`；还有代理配置（direct/system/custom，支持 http/https/socks5）、取消（`cancel_ai_request`）、multipart、二进制。
  - `app/mobile/chat/page.tsx`（全文 18 行）：`ChatContent` + `ClipboardListener` + `ChatInput`。
  - `lib/agent/tools/` 目录：note/folder/editor/mark/tag/canvas/knowledge/memory/web/system/skill 等工具；`扫描`显示这些工具直接用 `plugin-fs`、`api/path`、`plugin-store`。具体权限与审批逻辑（`permission-engine.ts`）只读了文件名，`未读，待核`。
  - `chat-input.tsx` 的 IME/@提及/附件逻辑未读，`未读，待核`（1981 行是最大风险点之一）。
- **原生依赖**：9 个 `ai_*` 命令（Rust 做 HTTP，绕开 WebView 的 CORS，并支持代理）；`plugin-notification`（审批通知）；`plugin-fs`（附件）；剪贴板监听（`clipboard-listener.tsx` 用 `tauri://focus` 事件）。
- **鸿蒙替代思路**：把 `tauri-client.ts` 里的 `invoke(…)` 换成"宿主 HTTP 流式接口"：ArkTS 侧用网络库发请求，把 SSE 块通过 ArkWeb 的数据通道推给页面（官方数据通道支持 string 与 ArrayBuffer，[web-app-page-data-channel]）。如果让页面直接 `fetch` 到各模型服务商，会撞 CORS，官方文档里没有关闭 CORS 的开关，`未验证`。代理（system/custom）必须在宿主实现。
- **判定**：`适配`：UI `复用`，网络层（1 个文件 + 宿主命令）重写。
- **倾向**：ArkWeb。对话渲染含流式 Markdown、思考块、工具调用时间线、审批面板；输入框依赖 IME 和富交互。**会话历史列表、模型选择**这类外围可原生化，但优先级低。

### M12 写作辅助（AI 补全、润色、翻译、斜杠命令）

- **路径**：`editor/markdown/ai-completion.tsx`（201）、`ai-suggestion*.ts(x)`、`slash-command/`、`lib/ai/completion.ts`、`rewrite.ts`、`translate.ts`、`hooks/useAiCompletion.ts`（92）。
- **读了什么**：`tiptap-editor.tsx` 的 import 清单显示 `fetchAiPolishStream/ConciseStream/ExpandStream/TranslateStream` 和 `AISuggestion`、`AISuggestionFloating`、`AiSuggestionHighlight`；事件总线用 `start-ai-streaming`、`update-ai-streaming-content`、`accept-ai-suggestion` 等（扫描 `events` 一栏）。内部实现 `未读，待核`。
- **判定**：`复用`，依赖 M11 的网络层。**倾向**：ArkWeb。

### M13 知识库、RAG 与 Wiki

- **路径**：`lib/rag.ts`（1362）、`lib/knowledge-*.ts`、`lib/rag-*.ts`、`lib/wiki/`（21 文件 5937）、`db/wiki.ts`（718）、`components/wiki/`（17 文件 1473）、`editor/folder/`（wiki 图谱，`cytoscape`，约 2600 行）、`stores/ragSettings.ts`、`stores/vector.ts`；设置页 `core/setting/rag`、`mobile/setting/pages/rag`。
- **读了什么**：`lib/wiki/runtime.ts` 头部：应用壳一次性安装的运行时，监听编辑器事件，经队列增量维护 Wiki 页面；`wiki-knowledge-graph.tsx` 的图依赖 `cytoscape`（`import type`）。`lib/rag.ts`、`lib/wiki/queue.ts` 的完整流程 `未读，待核`。
- **原生依赖**：`plugin-store`、`plugin-fs`、AI 网络层、向量与 BM25（M10）。无特有原生命令。
- **判定**：`适配`（随 M10/M11）。Wiki 图谱 `可延后`。**倾向**：ArkWeb（图谱用 cytoscape/Canvas，交互复杂）。

### M14 画布（`canvas`、`@xyflow`、`perfect-freehand`）

- **路径**：`app/core/main/canvas/`（9 文件 5791 行；canvas-editor.tsx 3110、canvas-sidebar.tsx 744、chart-editor-panel.tsx 381）、`lib/canvas/`（13 文件 1493）、`stores/canvas.ts`（578）、`db/canvases.ts`（360）；手机 `app/mobile/canvas/`（2 文件 495 行）。
- **读了什么**：
  - `canvas-editor.tsx` 头部与检索：`@xyflow/react`、`elkjs`（自动布局）、`html-to-image`（`toPng/toSvg` 导出，1917 行）、`plugin-dialog.open/save`、`plugin-fs.writeFile/readFile`；手写笔迹用 `Pointer Events`（`setPointerCapture`、`event.pressure`，2080–2100 行），笔迹由 `lib/canvas/freehand.ts`（`perfect-freehand`）生成。
  - `mobile/canvas/editor/page.tsx`：直接 `<CanvasEditor canvasId={…} mobile />`，路由用 `?id=`（`useSearchParams`），并在 `mobile/layout.tsx` 里缓存已打开的画布实例。
  - `lib/canvas/` 有 `mermaid.ts`（画布与 mermaid 互转）、`file-format.ts`、`static-export.ts`（`canvasDocumentToPngFile`，编辑器嵌入画布时用）。
- **原生依赖**：`plugin-dialog`、`plugin-fs`；无自有 Rust 命令。
- **鸿蒙替代思路**：手写笔压感：ArkWeb 的手势遵循 W3C Touch/Pointer/UI Events（[web-gesture]）；`event.pressure` 在手写笔上是否给出有效值、手写笔低延迟 `未验证`（鸿蒙有 Pen Kit，没读）。
- **判定**：`复用`+`适配`（导出与文件对话框）。**倾向**：**ArkWeb，绝不原生化**：节点拖拽、连线、缩放、笔迹、`html-to-image` 导出都依赖 DOM/SVG。仅"画布列表"页（`mobile/canvas/page.tsx` 338 行，缩略图网格）可原生化。

### M15 设置（模型 / 同步 / 主题 / 语言 / 编辑器 / 快捷键…）

- **路径**：`app/core/setting/`（139 文件 25761 行，24 个子页）、`app/mobile/setting/`（33 文件 3616 行）、`stores/setting.ts`（2120）、`stores/settingsSync.ts`（389）、`stores/settings-dialog.ts`。
- **读了什么**：
  - `core/layout.tsx`：桌面设置是**对话框**（`SettingsDialog`），`/core/setting*` 路径被拦截并改为打开对话框后 `router.replace` 回上一页。
  - `mobile/setting/page.tsx` → `MobileMePage`；`mobile/setting/pages/*` 是 21 个子页（ai/audio/canvas/defaultModel/editor/file/general/imageHosting/imageMethod/mcp/memories/plugins/prompt/rag/readAloud/record/skills/sync/template/theme/webSearch），大量直接 import 桌面表单（如 `SelfHostedSync`、`GithubSync`、`S3Sync`、`WebDAVSync`、`ServerList`、`EditorMode`、`LayoutSettings`）。
  - `stores/setting.ts`：`primaryBackupMethod: 'local'|'github'|'gitee'|'gitlab'|'gitea'|'s3'|'webdav'|'cloudFolder'|'selfHosted'`（311 行）；持久化走 `plugin-store`。
  - 设置页的 Tauri 使用：`general`（12 个模块，含 `plugin-autostart`、`plugin-notification`、`api/window`、`plugin-process.relaunch`）、`sync`（8 个模块）、`ai`（`plugin-shell.open`）。
- **原生依赖**：`autostart`、`relaunch`、`notification` 权限、`get_system_media_permissions`、`list_system_fonts`、`plugin-shell.open`（桌面）、对话框。
- **判定**：设置页内容 `复用`（表单）；导航壳与分组列表 `重写为 ArkUI` 更自然；桌面特有项（自启动、托盘、快捷键、更新器）`砍掉`。
- **倾向**：设置**入口与导航**（列表、搜索、分组）ArkUI；各个表单内容先留在 ArkWeb，因为它们与同步、模型配置的复杂校验绑定在一起。

### M16 同步 UI 与逻辑

- **路径**：`lib/sync/`（67 文件 28033 行，provider：`github.ts`、`gitee.ts`、`gitlab.ts`、`gitea.ts`、`s3.ts`、`webdav.ts`、`onedrive.ts`、`cloud-folder.ts`）、`lib/self-hosted-sync/`（38 文件 14135）、`stores/sync*.ts`、`hooks/use-sync-*.ts`、`app/core/setting/sync/`（20 文件 5766）、`app/core/main/editor/sync/`（冲突与历史界面）。
- **读了什么**：
  - `s3.ts`：自写 AWS Signature V4（`crypto.subtle` 的 SHA-256/HMAC，54–200 行），请求走 `plugin-http` 的 `fetch`（支持 `Proxy`）。`webdav.ts` 同样走 `plugin-http`。
  - `lib/sync/` 的 `invoke` 命令：云盘文件夹 `pick_ios_sync_folder`、`pick_android_sync_folder`、`list/read/write/delete_*_cloud_folder_file`、`get_icloud_sync_folder`、`migrate_workspace_to_cloud_folder`；OneDrive `microsoft_oauth_request`；安卓安全存储 `set/get/delete_android_secure_value`。
  - `lib/self-hosted-sync/` 的 `invoke`：25 个，`self_hosted_encrypt/decrypt`、`generate_workspace_key`、`generate_device_key_pair`、`secure_set/get/delete`、`atomic_write`、`recover_file_journal`、`move_path` 等（加密与文件日志在 Rust 里）。
  - `stores/update.ts`：移动端更新检查是抓 `https://download.notegen.top/updates/latest.json`（`MOBILE_UPDATE_MANIFEST_URL`），桌面用 `plugin-updater`。
- **原生依赖**：`plugin-http`（31 个文件）、30 余个 Rust 命令（云盘文件夹、自托管加密与日志、OAuth、安全存储）、`crypto.subtle`。
- **鸿蒙替代思路**：Git 类/S3/WebDAV 是纯 HTTP，只需宿主 HTTP 代理（同 M11）。云盘文件夹对应鸿蒙的文档目录授权（`DocumentViewPicker` 与持久授权能力 `未验证`）；OneDrive OAuth 需要自定义 scheme 回调或应用内浏览器，`未验证`；自托管同步的加密命令需要宿主实现或把 Rust 代码编到鸿蒙（属任务 A 的范围，本文不展开），安全存储对应 HUKS（[huks-overview] 只读了概览，未核对所需算法）。`crypto.subtle` 是否可用见 §1.4。
- **判定**：`适配`，工作量集中在宿主命令；`lib/sync` 和 `self-hosted-sync` 的 TS 逻辑 `复用`。同步设置表单与状态徽章 ArkWeb。
- **倾向**：同步引擎无 UI，跑在 Web 侧或移至宿主后台（后台保活与定时同步在鸿蒙上受长时任务限制，`未验证`）；"同步状态"入口可原生。

### M17 备份、导入与导出

- **路径**：`lib/backup/managed-backup.ts`（187）、`components/error-recovery.tsx`、`app/core/setting/backup/`、`app/core/main/file/use-markdown-import.ts`（246）、`document-to-markdown-dialog.tsx`、`lib/document-parser.ts`（164）、`editor/markdown/markdown-export.ts`；Rust `backup.rs`（zip）、`backup_manager.rs`（36 KB）、`notion_import.rs`、`document_parser.rs`。
- **读了什么**：`managed-backup.ts`：`create_managed_backup / list_managed_backups / restore_managed_backup` 与定时（`disabled|daily|weekly`）；`backup.rs` 用 `zip` crate 压缩/解压；`error-recovery.tsx` 里 `export_app_data`、`delete_local_database`；`use-markdown-import.ts`：Notion 导出 zip 走 `import_notion_zip`，普通 Markdown 导入走 `copyFile`；`document_parser.rs` 支持 docx 与 pdf（含"扫描件需要 OCR"错误码 `SCANNED_PDF`）。
- **鸿蒙替代思路**：zip：Web 侧可用 JS 库（项目未引入，需新增依赖）或宿主 ArkTS 的压缩能力；docx/pdf 解析需要库，鸿蒙无对应系统 API，`未验证`。
- **判定**：备份/还原 `适配`（命令改宿主实现）；Notion 导入、docx/pdf 转 Markdown `可延后`。
- **倾向**：入口按钮 ArkWeb 即可；文件选择和分享导出是宿主能力。

### M18 插件、Skills、MCP

- **路径**：`lib/plugins/`（32 文件 8566，`runtime/` 3 文件 1595）、`components/plugins/`（33 文件 2502）、`stores/plugins.ts`（1390）、`lib/skills/`（13 文件 3957）、`lib/mcp/`（11 文件 1403）、`lib/local-mcp/`（3 文件 714）；Rust `plugins.rs`（**309 KB**）、`skills.rs`（65 KB）、`skill_runtime.rs`（64 KB）、`remote_skills.rs`（56 KB）、`mcp.rs`、`local_mcp.rs`（57 KB）、`plugin_terminal.rs`。
- **读了什么**：
  - 插件运行时：`community-runtime.ts` 创建 `new window.Worker('/plugin-runtime.js')`；`public/plugin-runtime.js` 875 KB（已在 `out/` 核实），由 `quickjs-emscripten-core` + `@jitl/quickjs-singlefile-browser-release-sync`（WASM 内嵌）构成。
  - 插件界面：`plugin-sandboxed-view.tsx` 与 `plugin-document-preview.tsx` 用 `<iframe sandbox="allow-scripts">`、`srcdoc` + CSP、`MessageChannel`、`blob:` URL；`lib/plugins/code-block-renderers.ts` 同样。
  - `lib.rs`（移动入口）：插件**市场安装/卸载/回滚/本地导入**命令只在桌面入口；移动入口保留 `plugin_*_workspace_note`、`plugin_network_fetch`、`plugin_storage_*` 等。
  - `lib/mcp/client.ts`：`stdio`（`start_mcp_stdio_server`，启动子进程）与 `http`（`plugin-http` fetch）两种；`local-mcp-bridge.tsx`：桌面本机 HTTP 服务（axum）把 MCP 请求转给前端执行。
  - `skills`：`import_skill`、`install_skill_package`、`validate_skill_package`（文件操作）与 `run_skill_script/run_skill_code/inspect_skill_python`（只在桌面入口）。
- **判定**：
  - 插件运行时（QuickJS Worker + 沙箱 iframe）：`适配`，前提是 module Worker/blob/MessageChannel 在 ArkWeb 可用，`未验证`；首版`可延后`。
  - 插件市场/安装：沿用上游移动端 `不做`。
  - Skills 安装与目录管理：`适配`、`可延后`；Skills 脚本执行（Python/Node）：`砍掉`（依据：上游移动端排除；HarmonyOS 无通用子进程执行，`未验证`）。
  - MCP HTTP：`适配`（走宿主 HTTP）；MCP stdio、本机 MCP 服务、终端：`砍掉`。
- **倾向**：ArkWeb（管理界面是普通表单与列表）；运行时在 Web Worker 内。

### M19 OCR

- **路径**：`lib/ocr.ts`（72）、`lib/ocr-packages.ts`（66）、`lib/image-recognition.ts`（87）、Rust `ocr_packages.rs`（16 KB）、`android_ocr.rs`、`ios_ocr.rs`；设置 `app/core/setting/imageMethod`、`mobile/setting/pages/imageMethod`。
- **读了什么**：`ocr.ts`：先把图片写到 `AppData/temp_ocr`，再 `run_ocr_provider({providerId, imagePath, languages})`，超时 30 秒，默认语言 zh-Hans/zh-Hant/en-US/ja-JP/ko-KR；没有可用提供者时报"当前平台暂无内置 OCR 引擎"。`ocr-packages.ts`：`list_ocr_providers` 返回 `{id,name,version,platform,builtin}`，活动提供者存在 `store.json`。
- **鸿蒙替代思路**：系统 Core Vision Kit 提供通用文字识别（[core-vision-text-recognition]，支持来自相机、图库的图像；识别语言与离线能力文档开头未写，`未验证`）。接口形状已经是"可插拔提供者"，宿主只需注册一个 `harmony-core-vision` 提供者。
- **判定**：`适配`（新增宿主提供者）。**倾向**：宿主能力，UI 在 ArkWeb 不变。

### M20 链接抓取与网页剪藏

- **路径**：`app/core/main/mark/control-link.tsx`（457）、`lib/web-capture/`（4 文件 1012）、`lib/web-clipper/`、`components/web-clipper-bridge.tsx`、`lib/link-capture.ts`（81）、`editor/browser-panel.tsx`（733）；Rust `browser.rs`（28 KB）、`web_clipper.rs`（38 KB，axum 本机 HTTP 服务）。
- **读了什么**：`web_clipper.rs` 头部：axum Router、配对/令牌校验，供**浏览器扩展**向桌面应用推送内容；`web-clipper-bridge.tsx` 头部 import `listen`、`invoke`、`insertExternalMark`、`getTags/insertTag`，即桌面端把扩展推来的内容经事件写入 `marks`（事件名未读）；`browser-panel.tsx`：用 `invoke('browser_create/set_bounds/navigate/…')` 在编辑区上方叠一个**原生子 WebView**（读 `getBoundingClientRect` 同步位置）；`control-link.tsx` 在手机端走另一条路径（`checkIsMobileDevice`，第 58 行）；抓取正文很可能走 `lib/web-capture`（扫描显示它用 `plugin-http` 与 `plugin-fs`；`package.json` 有 `@mozilla/readability`），具体流程 `未读，待核`。
- **判定**：链接记录（手机路径）`适配`；浏览器扩展服务 `砍掉`；内嵌浏览器面板：手机 `砍掉`（用系统浏览器打开），平板/PC `可延后`，实现思路是宿主在编辑区上叠加第二个 `Web` 组件，多 Web 实例与叠放行为 `未验证`。
- **倾向**：内嵌浏览器属宿主原生视图，不在 ArkWeb 内。

### M21 剪贴板、分享、通知、打开外部链接

- **路径**：`app/core/main/chat/clipboard-listener.tsx`（87）、`clipboard-monitor.tsx`、`mark/clipboard.tsx`（185）、`chat-clipboard.tsx`；`lib/agent/approval-notification.ts`；`plugin-opener` 28 个文件。
- **读了什么**：扫描统计：`plugin-clipboard-manager` 只用 `writeText/writeImage/writeHtml`（9 个文件）；`tauri-plugin-clipboard-api` 用 `hasText/readText/readImageBase64/clear`（8 个文件，用于读取剪贴板内容并提示"是否记录"，监听 `tauri://focus`）；`plugin-notification` 只用 `isPermissionGranted/requestPermission`（3 个文件）；`plugin-opener` 用 `openUrl`（16）、`openPath`（15）、`revealItemInDir`（6）。**上游没有系统分享（share）功能**，grep 无结果。
- **鸿蒙替代思路**：W3C 异步剪贴板 `navigator.clipboard.writeText/write/readText/read` 在 ArkWeb 受支持，读取需要 `ohos.permission.READ_PASTEBOARD`（[web-clipboard]）。`readImageBase64` 对应的图片读取可用 `clipboard.read()`，`未验证`。`tauri://focus` 要换成页面 `visibilitychange/focus`。通知用宿主 Notification Kit，`未验证`（未读文档）。系统分享（Share Kit）属新增能力，文档只读了目录，`未验证`。
- **判定**：`适配`（小面积）。**倾向**：宿主能力；"分享"入口应在 ArkUI 菜单里。

### M22 桌面专属窗口与系统集成

| 功能 | 路径/依据 | 判定 | 理由 |
|---|---|---|---|
| 快速记录小窗 | `app/quick-record/page.tsx`（253）、`lib/quick-record-window.ts`、`lib/shortcut/quick-record-text.ts`、Rust `quick_record.rs`、`tray.rs` | `砍掉`（手机）/`可延后`（PC） | 依赖全局快捷键与独立窗口；手机已有 Dock"+"抽屉（M07）。PC 可以用自由窗口，思路 `未验证` |
| 截图/钉图 | M08 | `砍掉` | 同上 |
| 打印 | `app/print/page.tsx`（77）、`print_webview` | `适配` | 改用 `window.print()`（[web-print]，需 `ohos.permission.PRINT`） |
| 独立编辑窗口 | `app/editor-window/page.tsx`（316）、`lib/editor-windows.ts`（248：`WebviewWindow` 标签 `editor-<id>`，状态存 `Store`） | `可延后` | 多窗口在鸿蒙上对应自由窗口，PC/平板可用（[freeform-window-overview] 第 11–13 行：PC/2in1 窗口默认为自由窗口；部分 Tablet 可开启自由多窗/电脑模式）；手机 `砍掉` |
| 托盘、关闭行为、置顶 | `tray.rs`（13 KB）、`close-behavior-guard.tsx`、`pin-toggle.tsx`、`api/window.setAlwaysOnTop` | `砍掉` | 无对应 |
| 全局快捷键 | `stores/shortcut.ts` 用 `plugin-global-shortcut` 的 `register/unregister` | `砍掉` | 无对应；应用内快捷键（编辑器）保留 |
| 自启动/单实例/深链安装插件 | `plugin-autostart`、`deep_link.rs`（只认 `notegen://plugins/install`） | `砍掉` | 无意义/移动端已排除 |
| 更新器 | `plugin-updater`（`stores/update.ts`）；手机端 `mobile-update-prompt.tsx` 抓 JSON 清单 | `砍掉`→改为"跳转应用市场" | 上架应用走市场更新（上架清单见 `docs/PUBLISH.md`） |
| 自定义标题栏 | `components/title-bar.tsx`（`getCurrentWindow` 控制窗口，`core/layout.tsx` 里 `h-[calc(100vh-36px)] mt-9`） | `重写` | 自由窗口自带标题栏（[application-adaptation-freeform-window] 第 4 行：主窗口默认存在标题栏），需去掉自绘标题栏 |
| 终端、本机 MCP | `plugin_terminal.rs`、`local_mcp.rs` | `砍掉` | 见 M18 |
| 开发者工具 | `open_developer_tools` 命令 | `砍掉`；改用 ArkWeb DevTools（[web-debugging-with-devtools]） | 调试用途 |

### M23 响应式布局与移动端界面

- **路径**：`app/mobile/`（69 文件 10242 行）、`hooks/use-mobile.tsx`（75）、`components/mobile-viewport.tsx`、`mobile-statusbar.tsx`、`mobile-input.ts`、`app/mobile/mobile-styles.css`、`components/responsive-{dialog,select,popover,action-menu}.tsx`、`components/ui/{drawer,swipe-back}.tsx`。详见 §3。
- **读了什么**：
  - `lib/check.ts`：`isMobileDevice()` 用 `platform()` 判断，**已经把 `'ohos'` 列为移动端**（`platformName === 'android' || … || (platformName as string) === 'ohos'`），异常时回落到 UA 正则。
  - `app/page.tsx`：根页面读 `store.json` 的 `currentPage`，按 `isMobileDevice()` 把用户送到 `/mobile/chat` 或 `/core/main`。
  - `hooks/use-mobile.tsx`：断点 `MOBILE_BREAKPOINT = 768`，`matchMedia('(max-width: 767px)')`；`MobileModeProvider` 可强制移动模式（注释：窄的桌面窗口也可以用移动布局）。
  - `mobile/layout.tsx`：全局 `MobileModeProvider mobile`；路由级缓存写作、记录详情、画布编辑三个重页面以保状态；六个记录控件隐藏常驻。
  - `mobile-viewport.tsx`：监听 `notegen:android-ime`（布尔，宿主告知软键盘是否展开）、`notegen:ios-floating-keyboard`（`DOMRectInit|null`）、`visualViewport`，写入 CSS 变量 `--mobile-viewport-height/-offset-top`、`--mobile-keyboard-inset`，并在多指触摸时阻止界面缩放（画布 `.react-flow` 除外）。
  - `mobile-statusbar.tsx`：读主题色计算深浅色，调用 `set_mobile_system_bars`（Rust 移动端插件）设置系统栏。
  - 计数（`tools/audit/stats-modules.mjs` 当次输出）：`isMobileDevice()` 出现在 36 个文件，`useIsMobile()` 在 32 个，`responsive-*` 组件有 52 个使用者，`ui/drawer` 31 个、`ui/dialog` 34 个；触摸事件仅在 10 个文件（canvas-editor、bubble-menu、outline、use-mobile-caret、mobile-record-stream、entry-list-item、app-footbar、mobile-viewport、photo-preview-provider、swipe-back）。
- **判定**：`适配`。宿主要补：软键盘事件、系统栏、安全区（`env(safe-area-inset-*)`，`mobile-styles.css` 已用）、平台标识（`platform()` 返回值）。
- **倾向**：导航壳（Dock 底栏、返回手势、页面栈）ArkUI；其余内容 ArkWeb。

### M24 国际化

- **路径**：`src/i18n/`（2 文件 155 行）、`messages/{en,zh}.json`、`messages/common`、`components/providers/NextIntlProvider.tsx`、`hooks/useI18n.ts`。
- **读了什么**：`i18n/config.ts`：`SUPPORTED_LOCALES = ['en','zh']`，默认 `zh`，语言存在 `localStorage['app-language']`，另可由插件追加语言（`PLUGIN_LANGUAGES_CHANGED`）；`NextIntlProvider.tsx`：运行时按语言加载消息并和默认语言合并回落。`layout` 里 dayjs 还加载 de/ja/pt-BR 语言包。
- **鸿蒙替代思路**：语言默认值来自 `localStorage`，首次可由宿主传入系统语言（`plugin-os.locale` 在 2 个文件用到）。`localStorage` 在 ArkWeb 中需要 `domStorageAccess(true)`，数据保存在应用目录（[web-cookie-and-data-storage-mgmt] 第 117–128 行）。
- **判定**：`复用`。**倾向**：ArkWeb。系统级文案（权限弹窗、通知、桌面卡片）要另放在 ArkTS 资源里。

### M25 主题与深色模式

- **路径**：`components/theme-provider.tsx`、`lib/theme-utils.ts`（142）、`lib/font-settings.ts`（84）、`components/custom-css-controller.tsx`、`app/core/setting/general/interface-settings/`。
- **读了什么**：布局文件显示 `next-themes`（`attribute="class"`、`enableSystem`）+ `applyThemeColors(customThemeColors)`（写 CSS 变量）+ `applyAppFontFamily`；系统字体列表来自 `list_system_fonts`（Rust，`fonts.rs`）；`mobile-statusbar.tsx` 把主题色同步到系统栏。
- **鸿蒙替代思路**：深色模式：ArkWeb 支持页面用 `color-scheme`/`prefers-color-scheme` 适配，也可独立于系统设置或强制深色（[web-set-dark-mode]）。若不让 ArkWeb 自己反色，需要保证应用声明了 `color-scheme`，具体 API 名称（如强制深色开关）文档中给出，使用时再按该页写。字体列表需宿主提供。
- **判定**：`复用`+`适配`（字体列表、系统栏）。**倾向**：ArkWeb；系统栏颜色宿主执行。

### M26 状态管理与持久化（zustand、emitter、plugin-store、数据库层）

- **路径**：`stores/`（39 文件 15718 行：article 4493、setting 2120、plugins 1390、sync-platform-switch 1041…）、`db/`（20 文件 6352）、`lib/emitter.ts`（253，mitt）、`hooks/`。
- **读了什么**：
  - `Store.load('store.json')` 出现在 190 个文件（`tools/audit/stats-modules.mjs`），另有若干独立文件（`desktop-screenshot.json`、`self-hosted-sync-ui.json`、`app-lock.json`、`sync_*.json` 等，见 `frontend-deps.md` 各目录的 "plugin-store 文件名"）。
  - `db/index.ts`：单例 `Database.load('sqlite:note.db')`；建表/迁移/触发器都在 TS 内；`executeRecordTransaction` 走 Rust 命令。`lib/bm25-disk.ts` 另一库。`db/vector.ts` 用 BLOB。
  - `lib/emitter.ts`：事件名表 `Events` 类型化（编辑器与同步、文件树之间的内部总线）。
- **判定**：`zustand`/`emitter` 逻辑 `复用`；`plugin-store`（键值）和 `plugin-sql`（SQLite）`适配`，由宿主实现同名接口。
- **倾向**：宿主层。SQLite 兼容性是**全局风险点**（JSON1、触发器、视图、`PRAGMA`、`INSERT OR IGNORE` 等），需要先做兼容性小实验，`未验证`。

### M27 对话周边：记忆、定时对话、活动

- **路径**：`lib/memory/`（5 文件）、`db/memories.ts`（792）、`components/memories/`（5）、`lib/chat-schedule/`（6）、`components/chat-ui/chat-schedule-runtime.tsx`、`db/chat-schedules.ts`、`lib/activity`。
- **读了什么**：只读了布局里的挂载位置（`ChatScheduleRuntime` 在 `core/layout.tsx` 与 `mobile/layout.tsx` 中都挂载，`MemoryAutoNotifications` 同样），以及事件名 `chat-schedule-tick`、`article-saved`；内部 `未读，待核`。
- **判定**：`复用`；定时对话在应用不在前台时是否触发取决于鸿蒙后台策略，`未验证`，`可延后`。

### M28 图床

- **路径**：`lib/imageHosting/`（9 文件 1659）、`stores/imageHosting.ts`、`app/core/setting/imageHosting/`（9 文件 2371）。
- **读了什么**：扫描显示全部走 `plugin-http`、`plugin-store`、`plugin-fs`；具体上传实现 `未读，待核`。
- **判定**：`适配`（随宿主 HTTP）。**倾向**：ArkWeb。

### M29 初始设置、应用锁与引导

- **路径**：`components/initial-setup/`（9 文件 968）、`lib/initial-setup.ts`、`components/app-lock-gate.tsx`、`lib/app-lock.ts`（87）、`app/core/main/editor/onboarding-*.ts(x)`。
- **读了什么**：`app-lock.ts`：用 `store 'app-lock.json'` 保存 `{version, salt(32 hex), hash(64 hex)}`，迭代次数 600000（疑似 PBKDF2，`crypto.subtle`，实现细节未读），24 小时内记住；明确声明"不入同步/导出"。`mobile/layout.tsx` 里 `InitialSetupScreen` 在数据库初始化完成后才出现。
- **判定**：`复用`（依赖 `crypto.subtle`，见 §1.4）。可选：宿主生物识别替代手写密码，`可延后`。

---

## 3. 三端（手机 / 平板 / 电脑）界面建议

### 3.1 结论

**用"混合"，按窗口宽度而不是设备类型选界面。** 三档：

| 档位 | 窗口宽度（CSS px，待真机校准） | 界面 | 说明 |
|---|---|---|---|
| 手机 / 平板窄窗 | < 约 700 | 手机界面（`app/mobile/*`） | 单栏 + 底部 Dock + 下钻 |
| 平板竖屏 / 中等窗口 | 约 700–1000 | **手机界面的双栏变体**（新增，列表 + 详情） | 复用手机页面，不做桌面三栏 |
| 平板横屏 / 自由窗口 / PC | ≥ 约 1000 | 桌面界面（`app/core/main`） | 左侧栏 + 编辑区 + 右侧栏 |

阈值依据：桌面三栏布局的最小宽度常量是 左 320 + 中 400 + 右 280 px（`app/core/main/page.tsx` 的 `MIN_LEFT_SIDEBAR_WIDTH_PX`、`MIN_EDITOR_WIDTH_PX`、`MIN_RIGHT_SIDEBAR_WIDTH_PX`），并且三栏可折叠（`layoutKey` 组合 `left-center-right` 等 7 种）；两栏（左+中）最小约 720。组件库的移动断点是 768（`hooks/use-mobile.tsx`）。**具体阈值需要在真机/云真机上校准，目前是推导值。**

### 3.2 依据

1. **设备类型不能决定界面。** 官方文档说明部分平板可开启"自由多窗"和"电脑模式"，开启后应用窗口默认为自由窗口，可调整大小（[freeform-window-overview] 第 13、20–26 行）；应用需要借助断点等响应式能力，而且"不可能适配从零到正无穷的所有窗口宽度"（[application-adaptation-freeform-window] 第 22 行）。因此同一台平板的窗口宽度会在手机宽到桌面宽之间变化。上游 `isMobileDevice()` 用 `platform()` 一次判定并缓存（`lib/check.ts` 的 `cachedResult`），`app/page.tsx` 据此把用户路由到 `/mobile/*` 或 `/core/main`，不会随窗口变化重新选择。**这是改动点 1**：路由选择改为基于窗口宽度，并监听宽度变化切换（切换时保留打开的文件与记录）。
2. **手机界面已经有"列表→详情"两段结构**，加双栏只是布局变化：写作页 `WritingView = 'files' | 'editor'`（`writing-screen.tsx`）；记录页 `mobile-record-stream` + `mobile-record-detail`（详情被 `mobile/layout.tsx` 缓存为常驻实例）；画布列表 + 画布编辑。把这三对并排摆放就是平板双栏。官方有对应的原生容器：`Navigation` 支持单栏/分栏/自适应三种 `NavigationMode`（[arkts-navigation-split-mode]）。
3. **桌面三栏直接放到平板上会遇到的问题**（读了代码的部分）：
   - 自绘标题栏占 36px 且调用 Tauri 窗口 API（`core/layout.tsx` 的 `TitleBar` 与 `h-[calc(100vh-36px)] mt-9`）。
   - 右键菜单依赖 `onContextMenu`（`file-manager.tsx` 1175 行），触屏需要长按；ArkWeb 是否把长按转成 `contextmenu`，文档（[web-gesture]）未明确，`未验证`。
   - 文件树拖拽用 HTML5 `DataTransfer`（`file-dnd.ts`）；官方说明 ArkWeb 拖拽满足 H5 标准、长按可拖拽（[web-drag] 第 3 行），触屏可用但与滚动的冲突 `未验证`。
   - 桌面快捷键：`core/layout.tsx` 监听 `keydown`（Ctrl/Cmd+F、Ctrl/Cmd+S 等），平板外接键盘时可用，不影响触屏。全库有 46 个文件处理键盘/修饰键。`hotkeys-js` 在 `package.json` 里，但源码里没有 import（grep `hotkeys` 只命中 `@headless-tree` 的 `hotkeysCoreFeature` 和一条注释），文件树快捷键由 `@headless-tree` 和 `hooks/use-file-shortcuts.ts` 管理，且后者在移动端明确"不启用"。
   - 触屏事件在桌面组件里很少（见 M23 的 10 个文件），点击目标尺寸靠 `mobile-styles.css` 的 `.mobile-app-active` 放大（`min-height: 2.75rem`）；桌面界面没有这套放大。
4. **平板需要手机界面里本来没有的东西**：`MobileModeProvider mobile` 强制全局移动模式（`mobile/layout.tsx`），导致 `responsive-dialog/popover/select` 全部变成抽屉；双栏下应让大屏使用对话框/弹出层。可以让 `MobileModeProvider` 的值取决于宽度，而不是常量 `true`（`use-mobile.tsx` 里本来就支持 `forced === null` 时走 `matchMedia`）。

### 3.3 各端需要改什么

**手机**（首版）：
- 路由：沿用 `/mobile/*`。`isMobileDevice()` 的 `platform()` 由 shim 返回（上游已经识别 `'ohos'`）。
- 宿主：软键盘事件、系统栏、返回手势/返回键（上游 `SwipeBack` 组件只处理页面内滑动，系统返回键需宿主转发，`未验证`）、安全区。
- 去掉：更新提示改为跳转市场；设置页里所有桌面项。

**平板**：
- 新增：宽度驱动的界面选择；手机页面的双栏变体（至少写作与记录两处）；`MobileModeProvider` 随宽度变化。
- 键盘/鼠标：外接键盘时桌面快捷键可用；长按菜单、拖拽需真机验证。
- 竖屏/分屏窗口宽度较窄时回落到手机界面，不单独设计。

**电脑（PC/2in1）**：
- 用 `/core/main`，去掉自绘标题栏（自由窗口自带，见 M22），去掉托盘/置顶/全局快捷键/自启动/更新器入口。
- 标签与分栏编辑区、侧栏拖拽调宽、右键菜单保持不变（键鼠场景）。
- 独立编辑窗口、内嵌浏览器：`可延后`。

---

## 4. 首版范围建议

分类依据三条：①上游移动端是否已有（§1.2）；②是否依赖 Web 侧无法替代的原生能力；③是否是"笔记应用的核心价值"（记录→整理→编辑→检索→AI）。

### 必须（没有就不是笔记应用）

| 项 | 依据 |
|---|---|
| 宿主桥接 shim（fs / store / sql / path / os / dialog / opener / clipboard / http）与本地资源加载 | §1.1、§1.4；373 个文件依赖 |
| 工作区文件树 + Tiptap 编辑 + CodeMirror 源码模式（M01–M04、M06） | 核心功能，且是上游移动端已有 |
| 记录：文字 / 图片 / 链接 / 文件 / 待办 + 标签（M07） | 手机界面的 Dock 主入口 |
| 本地数据库（SQLite）与兼容性实验（M26） | 所有记录/对话/向量都依赖 |
| 本地搜索：模糊 + 全文（M10 前两种） | 文件多了之后的基本需求 |
| AI 对话（OpenAI 兼容、流式）+ 模型设置（M11、M15） | 产品核心卖点；先做网络层 |
| 手机界面壳 + 宽度驱动选择（M23、§3） | 三端统一的前提 |
| 本地备份导出/还原（M17 的备份部分） | 数据安全，上游有错误恢复入口 |
| 深色模式、中英文（M24、M25） | 已有，代价低 |

### 应该（上线时最好有）

| 项 | 依据 |
|---|---|
| 云端同步：WebDAV、S3、Git 类（M16） | 纯 HTTP，宿主 HTTP 就绪后几乎免费；用户迁移数据刚需 |
| 录音记录（M09）与 OCR（M19） | 上游移动端有；录音依赖 MediaRecorder 真机验证 |
| 写作辅助（M12） | 随 AI 网络层，代价低 |
| 向量/RAG（M10、M13） | 上游移动端有；性能需实测 |
| 画布基础（M14） | 上游移动端有；纯 Web |
| 图床（M28） | 随 HTTP |
| 应用锁（M29） | 纯 Web，依赖 `crypto.subtle` |

### 可延后

| 项 | 依据 |
|---|---|
| 自托管同步（加密）、云盘文件夹同步、OneDrive OAuth（M16 后半） | 需要大量宿主命令（30 余个）与 Picker/OAuth 设计 |
| Agent 全工具集、记忆、定时对话（M11、M27） | 先做基础对话；Agent 工具逐个验证 |
| Wiki 与图谱（M13） | 依赖较多，不影响主流程 |
| 插件运行时、Skills 安装、MCP HTTP（M18） | 依赖 Worker/WASM/blob 在 ArkWeb 的行为（`未验证`） |
| Notion 导入、docx/pdf 转换（M17） | 需新增库 |
| 系统 STT/TTS、Share Kit、通知（M09、M21） | 新增原生能力，先确认官方 API |
| 平板双栏变体、独立编辑窗口、内嵌浏览器（§3、M20、M22） | 需要真机/云真机试验 |
| PC 侧"快速记录小窗"（M22） | 需验证自由窗口 |

### 不做

| 项 | 依据 |
|---|---|
| 截图/钉图、托盘、全局快捷键、自启动、更新器、深链安装、终端、本机 MCP 服务、浏览器扩展剪藏服务、Skills 脚本运行（Python/Node）、MCP stdio、插件市场安装 | 上游移动端入口 `lib.rs` 已经排除；鸿蒙手机/平板没有对应能力或对应能力不适合（部分 `未验证`）；Windows 安装器、`analytics` 与上游上架无关 |

---

## 5. 留在 ArkWeb 与可原生化（ArkUI）

### 5.1 总表

| 模块 | 倾向 | 理由（交互 / 输入法 / 选区 / 拖拽 / 性能 / 系统集成） |
|---|---|---|
| Tiptap 编辑区、CodeMirror 源码模式（M01、M03） | **ArkWeb，绝不原生化** | 选区、IME 组合、拖拽、撤销栈、协作光标在 DOM；8500 行扩展；重写等于重写编辑器 |
| 画布（M14：xyflow、笔迹、导出） | **ArkWeb，绝不原生化** | 节点/连线/缩放/笔迹是 DOM + SVG + Pointer Events；`html-to-image` 导出依赖 DOM |
| 记录详情编辑、AI 整理对话框（M07） | ArkWeb | 内含 Tiptap |
| 对话内容、输入框、Agent 时间线（M11） | ArkWeb | 流式 Markdown、数学、工具调用、IME；1981 行输入框 |
| 写作辅助浮层（M12） | ArkWeb | 跟随编辑器选区定位 |
| Wiki 图谱、画布图表（M13） | ArkWeb | cytoscape/recharts |
| 设置表单内容（M15） | ArkWeb（首版） | 与同步/模型校验绑在一起，且三端共用 |
| 文件树 / 手机文件浏览（M06） | **ArkUI，收益最大** | 纯列表+懒加载，系统手势（侧滑、长按菜单）、长列表性能、与系统文件选择器集成；手机已是下钻列表（`custom-header.tsx`） |
| 记录流列表、标签树（M07） | **ArkUI，收益最大** | 933 行的 `mobile-record-stream.tsx` 是触摸列表 + 手势；原生列表复用与回收更好 |
| 底部 Dock、页面栈、返回手势（M23） | **ArkUI，收益最大** | 系统导航与返回键/手势要原生处理；上游的左右滑切页用 `touchstart/touchend` 自写 |
| 快速记录入口与抽屉（M07、M23） | ArkUI | 系统级入口，将来可接桌面卡片/快捷方式（`未验证`） |
| 设置导航与分组列表（M15） | ArkUI | 只是列表 + 跳转，系统风格更合适 |
| 对话历史列表、会话切换（M11） | ArkUI（后续） | 列表；需要 Web↔原生共享状态，先不动 |
| 搜索入口与结果列表（M10） | ArkUI（后续） | 结果列表可原生，检索逻辑在宿主 |
| 文件/图片选择、保存、分享、权限弹窗、通知（M21） | 宿主 + 系统 Picker | 官方 Picker 与 Kit |
| 同步状态、冲突对话框（M16） | ArkWeb（首版） | 冲突比较含文本 diff |
| OCR / STT / TTS / 剪贴板（M09、M19、M21） | 宿主能力 | 无界面 |
| 内嵌浏览器（M20） | 宿主原生视图 | 需叠放第二个 Web 组件，`未验证` |

### 5.2 原生化时需要的 Web ↔ 原生接口（只列名称和数据形状，不实现）

**Web → 宿主（命令）**：沿用 §1.1 的 shim 命令集，另加：

| 接口 | 数据形状 | 用途 |
|---|---|---|
| `host.fs.*` | `readFile(path)→bytes`、`writeFile(path, bytes)`、`readDir(path)→{name,isDirectory,isFile,isSymlink}[]`、`stat(path)→{size,mtime,ctime,isFile,isDirectory}`、`mkdir/remove/rename/copy/exists` | 即 `plugin-fs`；路径相对工作区或 AppData（`BaseDirectory.AppData`） |
| `host.kv.get/set/delete/save(file)` | `file: 'store.json'|…`，值为 JSON | 即 `plugin-store`（190 个文件） |
| `host.sql.load/execute/select/transaction` | `execute(db, sql, values[])→{rowsAffected,lastInsertId}`、`select(db, sql, values[])→row[]`、`executeRecordTransaction(statements: {sql, values, expectedRows?}[])` | 即 `plugin-sql` + `execute_record_transaction`（`db/index.ts:8–12` 的 `RecordStatement`） |
| `host.http.fetch` / `host.ai.stream` | `request:{url,method,headers,body,proxy,signal}`，响应流 `{type:'chunk'|'error'|'done', data}`（上游 `StreamEvent` 形状，`tauri-client.ts`） | 绕 CORS、代理、取消 |
| `host.pick.file/image/folder` | `{multiple, accept[]}` → `{uri, name, size}[]` | Picker；桥接 `plugin-dialog.open` |
| `host.share.send` / `host.notify.show` / `host.clipboard.*` | `{title, text, files?}`；`{id,title,body}`；`{text|html|imageBytes}` | 系统集成 |
| `host.ocr.run` | `{providerId, imagePath, languages[]}→string`（上游 `run_ocr_provider`） | OCR |

**宿主 → Web（事件，沿用上游已有名称）**：`notegen:android-ime`（`CustomEvent<boolean>`，改名或沿用均可，`mobile-viewport.tsx` 已监听）、`notegen:ios-floating-keyboard`（`DOMRectInit|null`，鸿蒙悬浮键盘是否有对应事件 `未验证`）、`window-size`（`{width,height}`，宽度驱动界面）、`app-resumed`、`back-pressed`、`open-files`（`string[]`，上游 `open-files` 事件）。

**原生 UI ↔ Web 状态同步（原生化文件树/记录流/Dock 时才需要）**：

| 接口 | 方向 | 数据形状 |
|---|---|---|
| `nav.route-changed` | Web→原生 | `{route:'/mobile/writing'|…, params:{id?}}`，来源 `usePathname/useSearchParams`；原生 Dock 据此高亮 |
| `nav.go` | 原生→Web | `{route, params}`；在 Web 内 `router.push` |
| `filetree.snapshot` | Web→原生 | `DirTree[]`（`stores/article.ts` 的 `DirTree`：`name, isFile, isDirectory, isLocale, children?, childrenLoaded?, size?, createdAt?, modifiedAt?, syncDirty?, syncError?`），增量用 `filetree.patch` |
| `filetree.op` | 原生→Web | `{op:'open'|'rename'|'delete'|'move'|'new-file'|'new-folder', path, to?}`；Web 内部仍走 `useArticleStore`，保证同步队列与乐观更新一致 |
| `records.snapshot` | Web→原生 | `Mark[]`（`id, tagId, tagIds?, type, content?, desc?, url, deleted, createdAt, sourceId?`），分页 `{cursor}` |
| `record.new` | 原生→Web | `{kind:'text'|'image'|'link'|'file'|'todo'|'recording', payload?}`；对应上游 `emitter` 的 `toolbar-shortcut-text` 等事件 |
| `editor.state` | Web→原生 | `{activePath, dirty, canUndo, canRedo, selectionKind}`，原生顶栏/工具栏据此更新 |
| `editor.command` | 原生→Web | `{cmd:'undo'|'redo'|'bold'|…}`；对应 `editor-shortcuts-extension.ts` 的命令 id |

**为什么一定要保持"单一状态源在 Web"**：文件树与记录流的写操作（重命名、移动、删除）都经过 `stores/article.ts` 的乐观更新、同步队列和插件广播（`use-workspace-file-watcher.ts` 里还调用 `emitPluginNoteChange`、`enqueueStaticAssetSync`）。如果原生 UI 自己改文件，会绕开这些副作用。所以原生化的只是"渲染与手势"，不是数据层。

---

## 6. 未读 / 未验证清单

**未读，待核**（只读了文件名、行数或导入）：
- `editor/image/image-editor.tsx`（M05）、`mobile-writing-toolbar.tsx` / `mobile-editor-more-sheet.tsx`（M01）
- `chat-input.tsx`（1981 行，IME/@提及）、`chat-send.tsx`、`lib/agent/permission-engine.ts`（M11）
- `lib/rag.ts` 主体流程、`lib/wiki/queue.ts`（M13）
- `lib/web-capture/*` 具体抓取流程（M20）、`lib/imageHosting/*`（M28）
- `lib/memory/*`、`lib/chat-schedule/*`（M27）
- `control-text.tsx`、`control-todo.tsx`、`organize-notes.tsx`（1461 行）、`mark-item.tsx`（M07）
- `lib/sync/*`（除 `s3.ts`、`webdav.ts` 头部和命令清单外）、`lib/self-hosted-sync/*` 具体协议（M16；属任务 B）
- Rust 侧所有实现细节（属任务 A）

**未验证**（缺官方文档依据）：
1. 自定义 scheme / `resource://rawfile` 下 module Worker、blob Worker、`crypto.subtle`、`getUserMedia` 的"安全上下文"要求（§1.4）。
2. `__TAURI_INTERNALS__` 二进制与 Channel 的回包格式（§1.1，只读了 JS 侧）。
3. RDB/SQLite 对 `INSTEAD OF` 触发器、JSON1 函数、`PRAGMA` 的支持；是否改用 Web 侧 SQLite（§1.5）。
4. `MediaRecorder` mime 支持、Web Speech API 是否存在（M09）。
5. 自定义（用户选择的）工作区目录的授权与递归访问、文件变更监听（M06）。
6. 长按是否触发 `contextmenu`、拖拽与滚动冲突、手写笔压感（§3.2、M14）。
7. `visualViewport` 逻辑与 ArkWeb 三种键盘避让模式的配合；悬浮键盘事件（M01、M23、§5.2）。
8. 系统返回键/手势的转发（M23）。
9. 后台保活与定时同步（M16、M27）。
10. Share Kit、Notification Kit、Core Vision/Core Speech 的具体 API 与语种/离线限制（M09、M19、M21；只读了概览页开头）。
11. 多 Web 实例叠放（内嵌浏览器）、自由窗口下多窗口编辑（M20、M22）。
12. §3.1 的宽度阈值（推导值，需真机校准）。

**本任务新增的官方文档缓存**（`docs/audit/docs-cache/`）：`web-print`、`web-docking-softkeyboard`、`web-clipboard`、`web-manage-upload-download`（目录页）、`web-use-multimedia`（目录页）、`web-rtc`、`web-file-upload`、`web-download`、`web-drag`、`web-gesture`、`web-focus`、`web-render-mode`、`web-debugging-with-devtools`、`web-set-dark-mode`、`arkts-navigation-split-mode`、`core-vision-text-recognition`、`system-share`（目录页）、`speechrecognizer-guide`、`texttospeech-guide`。

