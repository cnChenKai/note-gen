# 前端依赖扫描结果（自动生成）

由 `tools/audit/scan-frontend.mjs` 生成，源目录 `upstream/src`。重跑：`node tools/audit/scan-frontend.mjs`。

总计：1238 个 TS/TSX 文件，280324 行；373 个文件直接引用 Tauri 包；静态可识别的 `invoke` 命令 156 个（动态拼接命令名的文件见各组"动态 invoke"）。

局限：正则扫描，不做 AST；通过封装函数间接调用 Tauri 的地方，只在封装所在目录计数；注释中的字符串可能误报。

## 1. 目录概览

| 目录 | 文件 | 行 | 用 Tauri 的文件 | Tauri 模块 | invoke 命令数 | 浏览器能力数 | Next 特性 |
|---|---:|---:|---:|---|---:|---:|---|
| app/(root files) | 6 | 286 | 2 | plugin-store | 0 | 0 | next/dynamic, next/script, next/navigation |
| app/core/(root files) | 1 | 557 | 1 | plugin-store, api/window, api/core | 3 | 0 | next/navigation, next-intl |
| app/core/main/(root files) | 7 | 2355 | 2 | plugin-store | 0 | 3 | next-intl, next/dynamic, next/navigation |
| app/core/main/canvas | 9 | 5791 | 4 | plugin-dialog, plugin-fs, plugin-store, api/core, plugin-opener | 0 | 7 | next-intl, next-themes, next/image |
| app/core/main/chat | 77 | 14565 | 10 | plugin-fs, api/core, plugin-dialog, tauri-plugin-clipboard-api, api/event, plugin-store | 1 | 10 | next-intl, next/dynamic, next/navigation |
| app/core/main/editor | 118 | 38710 | 19 | api/core, api/event, plugin-opener, plugin-store, api/window, plugin-os, plugin-fs, api/path, plugin-dialog, api/webviewWindow | 10 | 15 | next/image, next-intl, next-themes, next/dynamic |
| app/core/main/file | 43 | 9593 | 23 | plugin-dialog, api/path, plugin-clipboard-manager, plugin-fs, plugin-os, plugin-opener, plugin-store, plugin-shell, api/core | 2 | 5 | next-intl, next/navigation |
| app/core/main/mark | 49 | 11301 | 13 | tauri-plugin-clipboard-api, plugin-fs, api/event, api/core, plugin-dialog, plugin-os, plugin-store, api/path, plugin-opener, plugin-http | 6 | 6 | next/image, next-intl, next/navigation, next/dynamic |
| app/core/setting/(root files) | 3 | 274 | 0 | - | 0 | 0 | - |
| app/core/setting/about | 3 | 624 | 2 | plugin-shell, plugin-process | 0 | 1 | next-intl, next/image |
| app/core/setting/ai | 7 | 2060 | 4 | plugin-store, plugin-dialog, plugin-shell | 0 | 0 | next-intl, next/image, next-themes |
| app/core/setting/audio | 2 | 149 | 0 | - | 0 | 0 | next-intl |
| app/core/setting/backup | 2 | 364 | 1 | plugin-process, plugin-dialog, plugin-opener, plugin-store | 0 | 0 | next-intl |
| app/core/setting/canvas | 1 | 377 | 0 | - | 0 | 0 | next-intl |
| app/core/setting/components | 6 | 912 | 1 | plugin-store | 0 | 0 | next-intl, next/dynamic |
| app/core/setting/defaultModel | 2 | 48 | 0 | - | 0 | 0 | next-intl |
| app/core/setting/editor | 9 | 525 | 0 | - | 0 | 0 | next-intl |
| app/core/setting/file | 3 | 386 | 1 | plugin-dialog, plugin-fs, plugin-os | 0 | 0 | next-intl |
| app/core/setting/general | 20 | 2660 | 7 | api/window, plugin-dialog, plugin-fs, plugin-process, plugin-store, api/core, api/app, plugin-clipboard-manager, plugin-os, plugin-autostart, plugin-opener, plugin-notification | 2 | 1 | next-intl, next-themes |
| app/core/setting/imageHosting | 9 | 2371 | 5 | plugin-store | 0 | 0 | next-intl, next/navigation |
| app/core/setting/imageMethod | 3 | 110 | 0 | - | 0 | 0 | next-intl |
| app/core/setting/mcp | 8 | 2419 | 2 | api/core, plugin-clipboard-manager, api/event | 6 | 0 | next-intl |
| app/core/setting/memories | 1 | 22 | 0 | - | 0 | 0 | next-intl |
| app/core/setting/plugins | 11 | 2689 | 2 | plugin-dialog, plugin-fs, plugin-opener | 0 | 0 | next-intl |
| app/core/setting/prompt | 2 | 477 | 0 | - | 0 | 0 | next-intl |
| app/core/setting/rag | 3 | 356 | 2 | plugin-store, plugin-dialog | 0 | 0 | next-intl |
| app/core/setting/readAloud | 2 | 87 | 0 | - | 0 | 0 | next-intl |
| app/core/setting/record | 6 | 660 | 1 | api/core, plugin-opener | 2 | 0 | next-intl |
| app/core/setting/shortcuts | 4 | 450 | 0 | - | 0 | 0 | next-intl |
| app/core/setting/skills | 9 | 968 | 3 | plugin-opener, api/core, api/path, plugin-dialog, plugin-fs | 1 | 0 | next-intl |
| app/core/setting/sync | 20 | 5766 | 10 | plugin-dialog, plugin-store, api/path, plugin-opener, plugin-clipboard-manager, plugin-os, plugin-fs, api/core | 2 | 1 | next-intl, next/navigation, next/image |
| app/core/setting/template | 2 | 445 | 1 | plugin-dialog | 0 | 0 | next-intl |
| app/core/setting/webSearch | 1 | 562 | 0 | - | 0 | 0 | next-intl |
| app/editor-window | 1 | 316 | 1 | api/window, api/event, plugin-os, plugin-fs, plugin-store | 0 | 0 | next-intl |
| app/mobile/(root files) | 1 | 336 | 1 | plugin-os | 0 | 0 | next/navigation, next/dynamic |
| app/mobile/canvas | 2 | 495 | 1 | plugin-store | 0 | 1 | next/navigation, next/dynamic, next-intl |
| app/mobile/chat | 12 | 861 | 1 | plugin-store | 0 | 2 | next/dynamic, next-intl |
| app/mobile/components | 4 | 577 | 1 | plugin-opener, plugin-os | 0 | 3 | next/navigation, next-intl |
| app/mobile/record | 8 | 2187 | 3 | plugin-dialog, api/core, api/path, plugin-os, plugin-opener, plugin-fs, plugin-store | 1 | 5 | next/navigation, next-intl, next/dynamic |
| app/mobile/setting | 33 | 3616 | 5 | plugin-store, plugin-os, plugin-clipboard-manager, plugin-opener, plugin-dialog | 0 | 2 | next/navigation, next-intl, next/image |
| app/mobile/writing | 9 | 2170 | 1 | plugin-fs, plugin-os, plugin-store | 0 | 3 | next/navigation, next-intl |
| app/print | 1 | 77 | 1 | api/core, plugin-store | 1 | 0 | - |
| app/quick-record | 1 | 253 | 1 | api/window, plugin-store, tauri-plugin-clipboard-api | 0 | 1 | next-intl |
| app/screenshot | 1 | 671 | 1 | api/core, api/image, api/window, plugin-clipboard-manager, plugin-dialog, plugin-fs | 7 | 4 | next-intl |
| app/screenshot-pin | 1 | 349 | 1 | api/core, api/event, api/image, api/window, plugin-clipboard-manager, plugin-dialog, plugin-fs | 4 | 1 | next-intl |
| components/(root files) | 46 | 8140 | 17 | plugin-store, api/core, api/window, plugin-fs, api/event, plugin-process, api/app, api/path, plugin-os, plugin-opener, plugin-dialog, plugin-shell | 10 | 10 | next/navigation, next/dynamic, next-intl, next/image, next-themes, next/link |
| components/activity | 5 | 504 | 0 | - | 0 | 1 | next-intl |
| components/chat-ui | 12 | 1636 | 3 | api/window, plugin-fs, api/core, tauri-plugin-clipboard-api | 0 | 0 | next-intl, next/navigation |
| components/initial-setup | 9 | 968 | 3 | plugin-store, plugin-os, api/path, plugin-dialog, plugin-fs | 0 | 1 | next/navigation, next/image, next/dynamic, next-intl |
| components/markdown | 6 | 583 | 0 | - | 0 | 0 | next-intl |
| components/memories | 5 | 712 | 0 | - | 0 | 1 | next-intl |
| components/plugins | 33 | 2502 | 0 | - | 0 | 5 | next-intl, next-themes |
| components/providers | 2 | 72 | 0 | - | 0 | 1 | next-intl, next/dynamic |
| components/ui | 56 | 8178 | 0 | - | 0 | 3 | next-intl, next-themes, next/navigation |
| components/wiki | 17 | 1473 | 2 | api/path, plugin-fs | 0 | 0 | next-intl, next/navigation |
| config | 4 | 487 | 0 | - | 0 | 0 | - |
| contexts | 1 | 69 | 0 | - | 0 | 0 | - |
| db | 20 | 6352 | 7 | plugin-sql, api/core, plugin-store, plugin-fs, api/path | 5 | 0 | - |
| hooks | 18 | 1394 | 9 | plugin-os, plugin-store, plugin-fs | 0 | 2 | next-intl |
| i18n | 2 | 155 | 0 | - | 0 | 0 | next-intl, next/navigation |
| lib/(root files) | 91 | 12874 | 41 | plugin-store, plugin-fs, api/core, plugin-sql, api/path, plugin-dialog, plugin-opener, plugin-os, api/webviewWindow, api/app, api/event, api/window, plugin-notification | 14 | 7 | - |
| lib/activity | 4 | 244 | 0 | - | 0 | 0 | - |
| lib/agent | 28 | 9169 | 3 | api/window, api/core, plugin-notification, plugin-fs, plugin-store | 0 | 1 | - |
| lib/agent/tools | 21 | 7539 | 7 | plugin-fs, api/path, plugin-store | 0 | 1 | - |
| lib/ai | 27 | 6218 | 9 | plugin-store, api/core, plugin-os, plugin-http, plugin-fs | 9 | 1 | next-intl |
| lib/backup | 1 | 187 | 1 | api/core, plugin-store | 3 | 0 | - |
| lib/canvas | 13 | 1493 | 1 | api/path, plugin-fs | 0 | 2 | - |
| lib/chat-schedule | 6 | 682 | 2 | api/path, plugin-fs, plugin-store | 0 | 0 | - |
| lib/chat-ui | 15 | 1928 | 2 | plugin-fs | 0 | 1 | - |
| lib/config-center | 2 | 191 | 1 | plugin-http | 0 | 0 | - |
| lib/context | 1 | 326 | 0 | - | 0 | 0 | - |
| lib/diagnostics | 2 | 212 | 0 | - | 0 | 0 | - |
| lib/imageHosting | 9 | 1659 | 7 | plugin-http, plugin-store, api/path, plugin-fs | 0 | 2 | - |
| lib/local-mcp | 3 | 714 | 1 | plugin-fs | 0 | 1 | - |
| lib/markdown | 3 | 592 | 0 | - | 0 | 1 | - |
| lib/mcp | 11 | 1403 | 3 | api/core, plugin-http, api/event | 7 | 0 | - |
| lib/memory | 5 | 653 | 0 | - | 0 | 0 | - |
| lib/plugins | 32 | 8566 | 6 | api/app, api/core, plugin-os, api/path, plugin-dialog, plugin-fs, plugin-clipboard-manager, api/window, api/event | 4 | 7 | next-intl |
| lib/self-hosted-sync | 38 | 14135 | 21 | api/path, plugin-fs, api/core, plugin-http, plugin-store, api/event, plugin-os, plugin-opener | 25 | 4 | - |
| lib/shortcut | 2 | 176 | 2 | api/core, api/window, api/event, api/webviewWindow, plugin-store | 1 | 0 | - |
| lib/skills | 13 | 3957 | 8 | api/core, plugin-fs, plugin-store, api/path | 10 | 1 | - |
| lib/speech | 10 | 671 | 0 | - | 0 | 4 | - |
| lib/sync | 67 | 28033 | 49 | plugin-store, api/app, plugin-http, plugin-fs, api/core, plugin-os, plugin-dialog, api/path | 25 | 3 | - |
| lib/web-capture | 4 | 1012 | 2 | plugin-fs, plugin-http | 0 | 0 | - |
| lib/web-clipper | 1 | 56 | 0 | - | 0 | 0 | - |
| lib/web-search | 5 | 1093 | 2 | plugin-http, plugin-store | 0 | 0 | - |
| lib/wiki | 21 | 5937 | 10 | plugin-store, plugin-fs | 0 | 1 | - |
| stores | 39 | 15718 | 20 | api/path, plugin-fs, plugin-store, api/event, api/app, plugin-global-shortcut, plugin-os, api/core, plugin-updater, plugin-http | 4 | 5 | - |
| types | 5 | 834 | 0 | - | 0 | 0 | - |

## 2. Tauri 包使用汇总

| 模块 | 引用文件数 | 涉及目录数 |
|---|---:|---:|
| @tauri-apps/plugin-store | 192 | 41 |
| @tauri-apps/plugin-fs | 143 | 37 |
| @tauri-apps/api/core | 79 | 29 |
| @tauri-apps/api/path | 61 | 20 |
| @tauri-apps/plugin-dialog | 42 | 23 |
| @tauri-apps/plugin-os | 40 | 21 |
| @tauri-apps/plugin-http | 31 | 10 |
| @tauri-apps/plugin-opener | 28 | 16 |
| @tauri-apps/api/event | 20 | 13 |
| @tauri-apps/api/window | 19 | 13 |
| @tauri-apps/plugin-clipboard-manager | 9 | 8 |
| tauri-plugin-clipboard-api | 8 | 4 |
| @tauri-apps/api/app | 7 | 6 |
| @tauri-apps/plugin-process | 6 | 4 |
| @tauri-apps/api/webviewWindow | 4 | 3 |
| @tauri-apps/plugin-shell | 4 | 4 |
| @tauri-apps/plugin-notification | 3 | 3 |
| @tauri-apps/api/image | 2 | 2 |
| @tauri-apps/plugin-sql | 2 | 2 |
| @tauri-apps/plugin-autostart | 1 | 1 |
| @tauri-apps/plugin-global-shortcut | 1 | 1 |
| @tauri-apps/plugin-updater | 1 | 1 |

## 3. 各目录详情

### app/(root files)

- 文件 6，行 286，用 Tauri 的文件 2
- `plugin-store`（2 文件）：Store(2)
- plugin-store 文件名：`store.json`
- Next 特性（文件数）：next/dynamic(1), next/script(1), next/navigation(2)

### app/core/(root files)

- 文件 1，行 557，用 Tauri 的文件 1
- `plugin-store`（1 文件）：Store(1)
- `api/window`（1 文件）：getCurrentWindow(1)
- `api/core`（1 文件）：invoke(1)
- invoke 命令：`drain_pending_plugin_install_requests`×1, `drain_pending_open_files`×1, `update_tray_record_toolbar_config`×1
- plugin-store 文件名：`store.json`
- Tauri 事件名：`window-pin-changed`, `toolbar-shortcut-recording`, `desktop-screenshot-trigger`, `toolbar-shortcut-text`, `toolbar-shortcut-link`, `toolbar-shortcut-image`, `toolbar-shortcut-file`, `toolbar-shortcut-todo`, `editor-search-trigger`, `record-editor-save-requested`
- Next 特性（文件数）：next/navigation(1), next-intl(1)

### app/core/main/(root files)

- 文件 7，行 2355，用 Tauri 的文件 2
- `plugin-store`（2 文件）：Store(2)
- plugin-store 文件名：`store.json`
- 浏览器能力（文件数）：localStorage(1), HTML5 drag&drop(1), contentEditable(1)
- Next 特性（文件数）：next-intl(4), next/dynamic(2), next/navigation(2)

### app/core/main/canvas

- 文件 9，行 5791，用 Tauri 的文件 4
- `plugin-dialog`（2 文件）：open(2), save(1)
- `plugin-fs`（2 文件）：readTextFile(2), BaseDirectory(1), exists(1), mkdir(1), readFile(1), writeFile(1), writeTextFile(1)
- `plugin-store`（1 文件）：Store(1)
- `api/core`（1 文件）：convertFileSrc(1)
- `plugin-opener`（1 文件）：openUrl(1)
- plugin-store 文件名：`store.json`
- 浏览器能力（文件数）：localStorage(1), fetch(1), Pointer/Touch events(2), HTML5 drag&drop(3), Selection/Range API(1), contentEditable(1), IntersectionObserver(1)
- Next 特性（文件数）：next-intl(6), next-themes(1), next/image(2)

### app/core/main/chat

- 文件 77，行 14565，用 Tauri 的文件 10
- `plugin-fs`（6 文件）：BaseDirectory(4), exists(4), readTextFile(3), mkdir(3), readFile(2), writeFile(2), copyFile(1), stat(1), readDir(1), writeTextFile(1)
- `api/core`（1 文件）：invoke(1)
- `plugin-dialog`（1 文件）：open(1)
- `tauri-plugin-clipboard-api`（3 文件）：clear(2), hasText(2), readText(2), hasImage(1), readImageBase64(1), writeText(1)
- `api/event`（1 文件）：listen(1), UnlistenFn(1)
- `plugin-store`（4 文件）：Store(4)
- invoke 命令：`browser_get_content`×1
- plugin-store 文件名：`store.json`
- 浏览器能力（文件数）：env(safe-area-inset)(3), Selection/Range API(2), input[type=file]/FileReader(1), crypto_subtle(1), ResizeObserver(1), HTML5 drag&drop(2), MediaRecorder(1), AudioContext(1), Canvas 2D/OffscreenCanvas(1), Pointer/Touch events(2)
- Next 特性（文件数）：next-intl(56), next/dynamic(1), next/navigation(1)

### app/core/main/editor

- 文件 118，行 38710，用 Tauri 的文件 19
- `api/core`（2 文件）：invoke(1), (dynamic import)(1)
- `api/event`（2 文件）：listen(1), (dynamic import)(1)
- `plugin-opener`（3 文件）：openUrl(2), openPath(2), revealItemInDir(1)
- `plugin-store`（6 文件）：Store(5), (dynamic import)(1)
- `api/window`（2 文件）：getCurrentWindow(2)
- `plugin-os`（3 文件）：platform(2)
- `plugin-fs`（14 文件）：readFile(5), readTextFile(5), exists(3), writeTextFile(3), stat(2), BaseDirectory(2), readDir(1), writeFile(1), watch(1), (dynamic import)(1)
- `api/path`（7 文件）：join(5), appDataDir(5), (dynamic import)(1), dirname(1)
- `plugin-dialog`（4 文件）：open(3), save(1)
- `api/webviewWindow`（1 文件）：(dynamic import)(1)
- invoke 命令：`browser_set_visible`×1, `browser_history_state`×1, `browser_set_theme`×1, `browser_snapshot`×1, `browser_create`×1, `browser_close`×2, `browser_navigate`×1, `browser_set_bounds`×1, `browser_get_url`×1, `browser_history`×1
- 动态 invoke（命令名非字面量）：1 个文件
- plugin-store 文件名：`store.json`
- Tauri 事件名：`quickRecordTextHandler`, `editor-prepare-deactivate`, `sync-content-updated`, `editor-file-close`, `sync-push-started`, `sync-push-completed`, `sync-pulled`, `editor-undo-redo-changed`, `editor-agent-diff-stale`, `editor-agent-diff-clear`, `start-ai-streaming`, `update-ai-streaming-content`, `update-ai-thinking-content`, `ai-streaming-complete`, `accept-ai-suggestion`, `reject-ai-suggestion`, `abort-ai-streaming`, `show-ai-suggestion`, `insert-quote`, `editor-reload-from-disk`, `canvas-can-undo-redo`, `editor-can-undo-redo`
- 浏览器能力（文件数）：Pointer/Touch events(16), HTML5 drag&drop(3), ResizeObserver(12), contentEditable(11), matchMedia(1), Canvas 2D/OffscreenCanvas(2), navigator.clipboard(5), document.execCommand(1), input[type=file]/FileReader(1), fetch(1), BroadcastChannel/postMessage(2), env(safe-area-inset)(3), visualViewport/virtual keyboard(2), Selection/Range API(3), IntersectionObserver(1)
- Next 特性（文件数）：next/image(3), next-intl(50), next-themes(2), next/dynamic(3)

### app/core/main/file

- 文件 43，行 9593，用 Tauri 的文件 23
- `plugin-dialog`（6 文件）：confirm(2), open(2), ask(2)
- `api/path`（7 文件）：join(7), appDataDir(6)
- `plugin-clipboard-manager`（1 文件）：writeText(1)
- `plugin-fs`（12 文件）：exists(6), writeTextFile(5), BaseDirectory(4), mkdir(4), rename(3), readDir(3), readTextFile(3), remove(2), copyFile(2), writeFile(1), WriteFileOptions(1), watch(1), WatchEvent(1)
- `plugin-os`（4 文件）：platform(3)
- `plugin-opener`（3 文件）：openPath(3), revealItemInDir(1)
- `plugin-store`（5 文件）：Store(5)
- `plugin-shell`（1 文件）：open(1)
- `api/core`（2 文件）：invoke(2)
- invoke 命令：`move_paths_to_trash`×1, `import_notion_zip`×1
- plugin-store 文件名：`store.json`
- Tauri 事件名：`folderSelected`, `editor-disk-change`, `workspace-file-changed`
- 浏览器能力（文件数）：HTML5 drag&drop(5), ResizeObserver(1), Pointer/Touch events(2), Selection/Range API(1), matchMedia(1)
- Next 特性（文件数）：next-intl(28), next/navigation(1)

### app/core/main/mark

- 文件 49，行 11301，用 Tauri 的文件 13
- `tauri-plugin-clipboard-api`（3 文件）：hasText(3), readText(3), clear(1), hasImage(1), readImageBase64(1)
- `plugin-fs`（9 文件）：BaseDirectory(8), readFile(7), exists(6), mkdir(5), writeFile(5), remove(2), copyFile(1), readTextFile(1), writeTextFile(1)
- `api/event`（1 文件）：listen(1)
- `api/core`（3 文件）：invoke(3), convertFileSrc(1)
- `plugin-dialog`（5 文件）：open(3), confirm(2)
- `plugin-os`（1 文件）：platform(1)
- `plugin-store`（3 文件）：Store(3)
- `api/path`（3 文件）：appDataDir(3)
- `plugin-opener`（3 文件）：openPath(3), revealItemInDir(3), openUrl(1)
- `plugin-http`（1 文件）：fetch(1)
- invoke 命令：`take_android_markdown_files`×1, `pick_android_record_file`×1, `browser_get_content`×1, `cleanup_screenshot_cache`×1, `screenshot`×1, `pin_screenshot`×1
- plugin-store 文件名：`store.json`
- 浏览器能力（文件数）：fetch(1), input[type=file]/FileReader(2), navigator.clipboard(3), HTML5 drag&drop(1), env(safe-area-inset)(2), localStorage(1)
- Next 特性（文件数）：next/image(3), next-intl(37), next/navigation(5), next/dynamic(1)

### app/core/setting/(root files)

- 文件 3，行 274，用 Tauri 的文件 0

### app/core/setting/about

- 文件 3，行 624，用 Tauri 的文件 2
- `plugin-shell`（1 文件）：open(1)
- `plugin-process`（1 文件）：relaunch(1)
- 浏览器能力（文件数）：window.open/print(1)
- Next 特性（文件数）：next-intl(2), next/image(1)

### app/core/setting/ai

- 文件 7，行 2060，用 Tauri 的文件 4
- `plugin-store`（3 文件）：Store(3)
- `plugin-dialog`（1 文件）：confirm(1)
- `plugin-shell`（1 文件）：open(1)
- plugin-store 文件名：`store.json`
- Next 特性（文件数）：next-intl(7), next/image(1), next-themes(1)

### app/core/setting/audio

- 文件 2，行 149，用 Tauri 的文件 0
- Next 特性（文件数）：next-intl(2)

### app/core/setting/backup

- 文件 2，行 364，用 Tauri 的文件 1
- `plugin-process`（1 文件）：relaunch(1)
- `plugin-dialog`（1 文件）：message(1), open(1)
- `plugin-opener`（1 文件）：openPath(1)
- `plugin-store`（1 文件）：Store(1)
- plugin-store 文件名：`store.json`
- Next 特性（文件数）：next-intl(2)

### app/core/setting/canvas

- 文件 1，行 377，用 Tauri 的文件 0
- Next 特性（文件数）：next-intl(1)

### app/core/setting/components

- 文件 6，行 912，用 Tauri 的文件 1
- `plugin-store`（1 文件）：Store(1)
- plugin-store 文件名：`store.json`
- Next 特性（文件数）：next-intl(4), next/dynamic(1)

### app/core/setting/defaultModel

- 文件 2，行 48，用 Tauri 的文件 0
- Next 特性（文件数）：next-intl(2)

### app/core/setting/editor

- 文件 9，行 525，用 Tauri 的文件 0
- Next 特性（文件数）：next-intl(9)

### app/core/setting/file

- 文件 3，行 386，用 Tauri 的文件 1
- `plugin-dialog`（1 文件）：open(1)
- `plugin-fs`（1 文件）：BaseDirectory(1), exists(1), mkdir(1)
- `plugin-os`（1 文件）：platform(1)
- Next 特性（文件数）：next-intl(3)

### app/core/setting/general

- 文件 20，行 2660，用 Tauri 的文件 7
- `api/window`（2 文件）：getCurrentWindow(2)
- `plugin-dialog`（3 文件）：save(2), message(1), open(1)
- `plugin-fs`（3 文件）：BaseDirectory(2), exists(1), remove(1), copyFile(1), readTextFile(1), writeTextFile(1)
- `plugin-process`（2 文件）：exit(1), relaunch(1)
- `plugin-store`（3 文件）：Store(3)
- `api/core`（2 文件）：isTauri(2), invoke(1)
- `api/app`（1 文件）：getVersion(1)
- `plugin-clipboard-manager`（1 文件）：writeText(1)
- `plugin-os`（2 文件）：platform(2), arch(1), locale(1), version(1)
- `plugin-autostart`（1 文件）：disable(1), enable(1), isEnabled(1)
- `plugin-opener`（1 文件）：openUrl(1)
- `plugin-notification`（1 文件）：isPermissionGranted(1), requestPermission(1)
- invoke 命令：`get_system_media_permissions`×1, `request_screen_capture_permission`×1
- plugin-store 文件名：`store.json`
- 浏览器能力（文件数）：getUserMedia(1)
- Next 特性（文件数）：next-intl(18), next-themes(2)

### app/core/setting/imageHosting

- 文件 9，行 2371，用 Tauri 的文件 5
- `plugin-store`（5 文件）：Store(5)
- plugin-store 文件名：`store.json`
- Next 特性（文件数）：next-intl(7), next/navigation(1)

### app/core/setting/imageMethod

- 文件 3，行 110，用 Tauri 的文件 0
- Next 特性（文件数）：next-intl(3)

### app/core/setting/mcp

- 文件 8，行 2419，用 Tauri 的文件 2
- `api/core`（1 文件）：invoke(1)
- `plugin-clipboard-manager`（1 文件）：writeText(1)
- `api/event`（1 文件）：listen(1)
- invoke 命令：`get_local_mcp_status`×1, `set_local_mcp_enabled`×1, `get_or_create_local_mcp_connection`×1, `reset_local_mcp_access_token`×1, `set_local_mcp_port`×1, `set_local_mcp_host`×1
- Next 特性（文件数）：next-intl(8)

### app/core/setting/memories

- 文件 1，行 22，用 Tauri 的文件 0
- Next 特性（文件数）：next-intl(1)

### app/core/setting/plugins

- 文件 11，行 2689，用 Tauri 的文件 2
- `plugin-dialog`（1 文件）：-
- `plugin-fs`（1 文件）：writeTextFile(1)
- `plugin-opener`（1 文件）：openUrl(1)
- Next 特性（文件数）：next-intl(10)

### app/core/setting/prompt

- 文件 2，行 477，用 Tauri 的文件 0
- Next 特性（文件数）：next-intl(1)

### app/core/setting/rag

- 文件 3，行 356，用 Tauri 的文件 2
- `plugin-store`（2 文件）：Store(2)
- `plugin-dialog`（1 文件）：confirm(1)
- plugin-store 文件名：`store.json`
- Next 特性（文件数）：next-intl(3)

### app/core/setting/readAloud

- 文件 2，行 87，用 Tauri 的文件 0
- Next 特性（文件数）：next-intl(2)

### app/core/setting/record

- 文件 6，行 660，用 Tauri 的文件 1
- `api/core`（1 文件）：invoke(1)
- `plugin-opener`（1 文件）：openUrl(1)
- invoke 命令：`get_web_clipper_status`×1, `set_web_clipper_enabled`×1
- Next 特性（文件数）：next-intl(6)

### app/core/setting/shortcuts

- 文件 4，行 450，用 Tauri 的文件 0
- Next 特性（文件数）：next-intl(4)

### app/core/setting/skills

- 文件 9，行 968，用 Tauri 的文件 3
- `plugin-opener`（3 文件）：openUrl(2), openPath(1)
- `api/core`（1 文件）：invoke(1)
- `api/path`（1 文件）：appDataDir(1), join(1)
- `plugin-dialog`（1 文件）：open(1)
- `plugin-fs`（1 文件）：mkdir(1)
- invoke 命令：`import_skill`×1
- Next 特性（文件数）：next-intl(9)

### app/core/setting/sync

- 文件 20，行 5766，用 Tauri 的文件 10
- `plugin-dialog`（2 文件）：confirm(2), open(1)
- `plugin-store`（7 文件）：Store(7)
- `api/path`（3 文件）：appDataDir(2), join(2), (dynamic import)(1)
- `plugin-opener`（4 文件）：openPath(2), (dynamic import)(1), openUrl(1)
- `plugin-clipboard-manager`（2 文件）：writeText(2)
- `plugin-os`（1 文件）：platform(1)
- `plugin-fs`（1 文件）：exists(1), readFile(1)
- `api/core`（1 文件）：invoke(1)
- invoke 命令：`self_hosted_portable_path`×1, `self_hosted_atomic_write`×1
- plugin-store 文件名：`store.json`
- 浏览器能力（文件数）：env(safe-area-inset)(1)
- Next 特性（文件数）：next-intl(18), next/navigation(2), next/image(1)

### app/core/setting/template

- 文件 2，行 445，用 Tauri 的文件 1
- `plugin-dialog`（1 文件）：confirm(1)
- Next 特性（文件数）：next-intl(1)

### app/core/setting/webSearch

- 文件 1，行 562，用 Tauri 的文件 0
- Next 特性（文件数）：next-intl(1)

### app/editor-window

- 文件 1，行 316，用 Tauri 的文件 1
- `api/window`（1 文件）：getCurrentWindow(1)
- `api/event`（1 文件）：listen(1)
- `plugin-os`（1 文件）：platform(1)
- `plugin-fs`（1 文件）：readTextFile(1)
- `plugin-store`（1 文件）：Store(1)
- plugin-store 文件名：`store.json`
- Tauri 事件名：`editor-reload-from-disk`
- Next 特性（文件数）：next-intl(1)

### app/mobile/(root files)

- 文件 1，行 336，用 Tauri 的文件 1
- `plugin-os`（1 文件）：platform(1)
- Next 特性（文件数）：next/navigation(1), next/dynamic(1)

### app/mobile/canvas

- 文件 2，行 495，用 Tauri 的文件 1
- `plugin-store`（1 文件）：Store(1)
- plugin-store 文件名：`store.json`
- 浏览器能力（文件数）：env(safe-area-inset)(1)
- Next 特性（文件数）：next/navigation(2), next/dynamic(1), next-intl(2)

### app/mobile/chat

- 文件 12，行 861，用 Tauri 的文件 1
- `plugin-store`（1 文件）：Store(1)
- plugin-store 文件名：`store.json`
- 浏览器能力（文件数）：env(safe-area-inset)(1), Pointer/Touch events(1)
- Next 特性（文件数）：next/dynamic(2), next-intl(11)

### app/mobile/components

- 文件 4，行 577，用 Tauri 的文件 1
- `plugin-opener`（1 文件）：openUrl(1)
- `plugin-os`（1 文件）：platform(1)
- 浏览器能力（文件数）：env(safe-area-inset)(3), sessionStorage(1), Pointer/Touch events(1)
- Next 特性（文件数）：next/navigation(1), next-intl(1)

### app/mobile/record

- 文件 8，行 2187，用 Tauri 的文件 3
- `plugin-dialog`（2 文件）：confirm(2)
- `api/core`（1 文件）：invoke(1)
- `api/path`（1 文件）：appDataDir(1)
- `plugin-os`（1 文件）：platform(1)
- `plugin-opener`（1 文件）：openPath(1), openUrl(1)
- `plugin-fs`（1 文件）：BaseDirectory(1), readFile(1)
- `plugin-store`（1 文件）：Store(1)
- invoke 命令：`open_record_file`×1
- plugin-store 文件名：`store.json`
- 浏览器能力（文件数）：env(safe-area-inset)(2), navigator.clipboard(1), input[type=file]/FileReader(1), IntersectionObserver(1), Pointer/Touch events(1)
- Next 特性（文件数）：next/navigation(3), next-intl(6), next/dynamic(1)

### app/mobile/setting

- 文件 33，行 3616，用 Tauri 的文件 5
- `plugin-store`（5 文件）：Store(5)
- `plugin-os`（3 文件）：platform(3)
- `plugin-clipboard-manager`（1 文件）：writeText(1)
- `plugin-opener`（1 文件）：openUrl(1)
- `plugin-dialog`（2 文件）：confirm(2)
- plugin-store 文件名：`store.json`
- 浏览器能力（文件数）：sessionStorage(3), env(safe-area-inset)(1)
- Next 特性（文件数）：next/navigation(3), next-intl(14), next/image(1)

### app/mobile/writing

- 文件 9，行 2170，用 Tauri 的文件 1
- `plugin-fs`（1 文件）：BaseDirectory(1), copyFile(1), exists(1), mkdir(1), readDir(1), rename(1), stat(1), writeTextFile(1)
- `plugin-os`（1 文件）：platform(1)
- `plugin-store`（1 文件）：Store(1)
- plugin-store 文件名：`store.json`
- 浏览器能力（文件数）：HTML5 drag&drop(2), Pointer/Touch events(1), contentEditable(1)
- Next 特性（文件数）：next/navigation(2), next-intl(5)

### app/print

- 文件 1，行 77，用 Tauri 的文件 1
- `api/core`（1 文件）：invoke(1)
- `plugin-store`（1 文件）：Store(1)
- invoke 命令：`print_webview`×1

### app/quick-record

- 文件 1，行 253，用 Tauri 的文件 1
- `api/window`（1 文件）：getCurrentWindow(1)
- `plugin-store`（1 文件）：Store(1)
- `tauri-plugin-clipboard-api`（1 文件）：hasText(1), readText(1)
- plugin-store 文件名：`store.json`
- Tauri 事件名：`quick-record-open`
- 浏览器能力（文件数）：localStorage(1)
- Next 特性（文件数）：next-intl(1)

### app/screenshot

- 文件 1，行 671，用 Tauri 的文件 1
- `api/core`（1 文件）：convertFileSrc(1), invoke(1)
- `api/image`（1 文件）：Image(1)
- `api/window`（1 文件）：getCurrentWindow(1)
- `plugin-clipboard-manager`（1 文件）：writeImage(1)
- `plugin-dialog`（1 文件）：save(1)
- `plugin-fs`（1 文件）：writeFile(1)
- invoke 命令：`cancel_desktop_screenshot`×1, `pin_screenshot`×1, `complete_desktop_screenshot`×1, `set_desktop_screenshot_dialog_mode`×1, `fail_desktop_screenshot`×1, `get_desktop_screenshot`×1, `ready_desktop_screenshot`×1
- 浏览器能力（文件数）：Canvas 2D/OffscreenCanvas(1), ResizeObserver(1), Pointer/Touch events(1), contentEditable(1)
- Next 特性（文件数）：next-intl(1)

### app/screenshot-pin

- 文件 1，行 349，用 Tauri 的文件 1
- `api/core`（1 文件）：convertFileSrc(1), invoke(1)
- `api/event`（1 文件）：UnlistenFn(1)
- `api/image`（1 文件）：Image(1)
- `api/window`（1 文件）：currentMonitor(1), getCurrentWindow(1), LogicalSize(1), PhysicalPosition(1)
- `plugin-clipboard-manager`（1 文件）：writeImage(1)
- `plugin-dialog`（1 文件）：save(1)
- `plugin-fs`（1 文件）：writeFile(1)
- invoke 命令：`ready_pinned_screenshot`×1, `save_pinned_screenshot`×1, `read_pinned_screenshot`×1, `get_pinned_screenshot`×1
- 浏览器能力（文件数）：Pointer/Touch events(1)
- Next 特性（文件数）：next-intl(1)

### components/(root files)

- 文件 46，行 8140，用 Tauri 的文件 17
- `plugin-store`（7 文件）：Store(7)
- `api/core`（6 文件）：invoke(5), isTauri(1)
- `api/window`（5 文件）：getCurrentWindow(5)
- `plugin-fs`（4 文件）：BaseDirectory(2), readFile(2), exists(2), mkdir(1), writeFile(1), remove(1), writeTextFile(1)
- `api/event`（5 文件）：listen(4), UnlistenFn(1)
- `plugin-process`（2 文件）：exit(1), relaunch(1)
- `api/app`（1 文件）：getVersion(1)
- `api/path`（1 文件）：appConfigDir(1), appDataDir(1), join(1)
- `plugin-os`（2 文件）：platform(2), version(1)
- `plugin-opener`（2 文件）：openUrl(2), openPath(1), revealItemInDir(1)
- `plugin-dialog`（1 文件）：save(1)
- `plugin-shell`（1 文件）：open(1)
- invoke 命令：`remove_desktop_screenshot_result`×1, `fail_pinned_screenshot_record`×1, `drain_desktop_screenshot_results`×1, `delete_local_database`×1, `export_app_data`×1, `resolve_local_mcp_request`×1, `set_local_mcp_ready`×1, `set_mobile_system_bars`×1, `resolve_web_clipper_request`×1, `set_web_clipper_ready`×1
- 动态 invoke（命令名非字面量）：1 个文件
- plugin-store 文件名：`store.json`, `desktop-screenshot.json`
- Tauri 事件名：`close-behavior-requested`, `window-pin-changed`
- 浏览器能力（文件数）：Pointer/Touch events(3), env(safe-area-inset)(3), contentEditable(2), navigator.clipboard(2), localStorage(1), IntersectionObserver(2), Selection/Range API(1), ResizeObserver(2), visualViewport/virtual keyboard(1), matchMedia(1)
- Next 特性（文件数）：next/navigation(5), next/dynamic(1), next-intl(18), next/image(2), next-themes(2), next/link(1)

### components/activity

- 文件 5，行 504，用 Tauri 的文件 0
- 浏览器能力（文件数）：ResizeObserver(1)
- Next 特性（文件数）：next-intl(1)

### components/chat-ui

- 文件 12，行 1636，用 Tauri 的文件 3
- `api/window`（1 文件）：getCurrentWindow(1)
- `plugin-fs`（1 文件）：readTextFile(1), stat(1)
- `api/core`（1 文件）：convertFileSrc(1)
- `tauri-plugin-clipboard-api`（1 文件）：writeText(1)
- Tauri 事件名：`chat-schedule-tick`
- Next 特性（文件数）：next-intl(8), next/navigation(3)

### components/initial-setup

- 文件 9，行 968，用 Tauri 的文件 3
- `plugin-store`（2 文件）：Store(2)
- `plugin-os`（2 文件）：platform(2)
- `api/path`（1 文件）：appDataDir(1), join(1)
- `plugin-dialog`（1 文件）：open(1)
- `plugin-fs`（1 文件）：lstat(1), readDir(1)
- plugin-store 文件名：`store.json`
- 浏览器能力（文件数）：env(safe-area-inset)(1)
- Next 特性（文件数）：next/navigation(1), next/image(1), next/dynamic(1), next-intl(8)

### components/markdown

- 文件 6，行 583，用 Tauri 的文件 0
- Next 特性（文件数）：next-intl(1)

### components/memories

- 文件 5，行 712，用 Tauri 的文件 0
- 浏览器能力（文件数）：env(safe-area-inset)(2)
- Next 特性（文件数）：next-intl(5)

### components/plugins

- 文件 33，行 2502，用 Tauri 的文件 0
- 动态 invoke（命令名非字面量）：1 个文件
- 浏览器能力（文件数）：IntersectionObserver(2), Pointer/Touch events(2), contentEditable(1), BroadcastChannel/postMessage(2), HTML5 drag&drop(2)
- Next 特性（文件数）：next-intl(19), next-themes(1)

### components/providers

- 文件 2，行 72，用 Tauri 的文件 0
- 浏览器能力（文件数）：localStorage(1)
- Next 特性（文件数）：next-intl(2), next/dynamic(1), process.env(1)

### components/ui

- 文件 56，行 8178，用 Tauri 的文件 0
- 浏览器能力（文件数）：ResizeObserver(1), Pointer/Touch events(2), contentEditable(1)
- Next 特性（文件数）：next-intl(1), next-themes(1), next/navigation(1)

### components/wiki

- 文件 17，行 1473，用 Tauri 的文件 2
- `api/path`（1 文件）：join(1)
- `plugin-fs`（2 文件）：lstat(1), mkdir(1)
- Next 特性（文件数）：next-intl(10), next/navigation(4)

### config

- 文件 4，行 487，用 Tauri 的文件 0

### contexts

- 文件 1，行 69，用 Tauri 的文件 0

### db

- 文件 20，行 6352，用 Tauri 的文件 7
- `plugin-sql`（1 文件）：QueryResult(1), default:Database(1)
- `api/core`（3 文件）：invoke(3)
- `plugin-store`（3 文件）：Store(3)
- `plugin-fs`（3 文件）：exists(3), mkdir(3), BaseDirectory(2), remove(1), copyFile(1), lstat(1)
- `api/path`（1 文件）：appDataDir(1), join(1)
- invoke 命令：`execute_record_transaction`×1, `self_hosted_portable_path`×1, `read_vector_documents`×1, `write_vector_documents`×1, `search_vector_documents`×1
- plugin-store 文件名：`store.json`
- plugin-sql 库：`sqlite:note.db`

### hooks

- 文件 18，行 1394，用 Tauri 的文件 9
- `plugin-os`（3 文件）：platform(2), Platform(1)
- `plugin-store`（5 文件）：Store(5)
- `plugin-fs`（1 文件）：readFile(1)
- plugin-store 文件名：`store.json`, `self-hosted-sync-ui.json`
- 浏览器能力（文件数）：matchMedia(1), localStorage(1)
- Next 特性（文件数）：next-intl(2)

### i18n

- 文件 2，行 155，用 Tauri 的文件 0
- Next 特性（文件数）：next-intl(2), next/navigation(1)

### lib/(root files)

- 文件 91，行 12874，用 Tauri 的文件 41
- `plugin-store`（16 文件）：Store(14), (dynamic import)(2)
- `plugin-fs`（20 文件）：BaseDirectory(11), exists(8), readTextFile(7), readDir(5), stat(5), mkdir(4), writeFile(3), lstat(2), readFile(2), writeTextFile(2), DirEntry(2), FileInfo(1), copyFile(1), (dynamic import)(1), remove(1)
- `api/core`（13 文件）：invoke(12), transformCallback(1), convertFileSrc(1)
- `plugin-sql`（1 文件）：default:Database(1)
- `api/path`（10 文件）：join(7), appDataDir(4), basename(1), normalize(1), sep(1)
- `plugin-dialog`（1 文件）：save(1)
- `plugin-opener`（1 文件）：openPath(1)
- `plugin-os`（4 文件）：platform(4)
- `api/webviewWindow`（1 文件）：(dynamic import)(1)
- `api/app`（2 文件）：getVersion(2)
- `api/event`（2 文件）：emitTo(1), Event(1), EventCallback(1), EventName(1), EventTarget(1), UnlistenFn(1)
- `api/window`（1 文件）：getCurrentWindow(1)
- `plugin-notification`（1 文件）：isPermissionGranted(1)
- invoke 命令：`replace_bm25_source`×1, `begin_desktop_screenshot`×1, `open_developer_tools`×1, `close_developer_tools`×1, `is_developer_tools_open`×1, `parse_document`×1, `track_analytics_event`×1, `list_system_fonts`×1, `fuzzy_search`×1, `fuzzy_search_parallel`×1, `list_ocr_providers`×1, `run_ocr_provider`×1, `hide_quick_record_window`×1, `search_article_fuzzy`×1
- 动态 invoke（命令名非字面量）：2 个文件
- plugin-store 文件名：`store.json`
- plugin-sql 库：`sqlite:bm25.db`
- Tauri 事件名：`main`
- 浏览器能力（文件数）：crypto_subtle(3), AudioContext(1), speechSynthesis(1), input[type=file]/FileReader(2), Canvas 2D/OffscreenCanvas(3), fetch(1), contentEditable(1)
- Next 特性（文件数）：process.env(1)

### lib/activity

- 文件 4，行 244，用 Tauri 的文件 0

### lib/agent

- 文件 28，行 9169，用 Tauri 的文件 3
- `api/window`（1 文件）：getCurrentWindow(1)
- `api/core`（1 文件）：invoke(1)
- `plugin-notification`（1 文件）：isPermissionGranted(1)
- `plugin-fs`（1 文件）：exists(1), mkdir(1), readTextFile(1), writeTextFile(1)
- `plugin-store`（1 文件）：-
- 动态 invoke（命令名非字面量）：1 个文件
- plugin-store 文件名：`agent_debug_logs.json`
- 浏览器能力（文件数）：localStorage(1)
- Next 特性（文件数）：process.env(1)

### lib/agent/tools

- 文件 21，行 7539，用 Tauri 的文件 7
- `plugin-fs`（7 文件）：exists(5), readTextFile(3), mkdir(3), BaseDirectory(3), readDir(2), remove(2), copyFile(2), lstat(2), writeTextFile(1), rename(1), stat(1), open(1)
- `api/path`（4 文件）：join(2), appDataDir(2)
- `plugin-store`（1 文件）：Store(1)
- plugin-store 文件名：`store.json`
- Tauri 事件名：`editor-file-content-updated`, `external-content-update`, `editor-agent-file-lock`, `editor-file-path-changed`
- 浏览器能力（文件数）：input[type=file]/FileReader(1)

### lib/ai

- 文件 27，行 6218，用 Tauri 的文件 9
- `plugin-store`（8 文件）：Store(8)
- `api/core`（2 文件）：invoke(2), Channel(1)
- `plugin-os`（2 文件）：platform(2), locale(1)
- `plugin-http`（1 文件）：fetch(1)
- `plugin-fs`（1 文件）：readFile(1)
- invoke 命令：`get_app_storefront_country_code`×1, `cancel_ai_request`×1, `ai_json_request`×1, `ai_speech_stream`×1, `ai_binary_request`×1, `ai_multipart_request`×1, `ai_chat_completion_stream`×1, `ai_transcribe_append`×1, `ai_transcribe_stream`×1
- plugin-store 文件名：`store.json`
- 浏览器能力（文件数）：localStorage(1)
- Next 特性（文件数）：next-intl(1)

### lib/backup

- 文件 1，行 187，用 Tauri 的文件 1
- `api/core`（1 文件）：invoke(1)
- `plugin-store`（1 文件）：Store(1)
- invoke 命令：`create_managed_backup`×1, `list_managed_backups`×1, `restore_managed_backup`×1
- plugin-store 文件名：`store.json`

### lib/canvas

- 文件 13，行 1493，用 Tauri 的文件 1
- `api/path`（1 文件）：appDataDir(1), join(1)
- `plugin-fs`（1 文件）：exists(1), mkdir(1), remove(1), writeFile(1)
- 浏览器能力（文件数）：HTML5 drag&drop(1), Canvas 2D/OffscreenCanvas(1)

### lib/chat-schedule

- 文件 6，行 682，用 Tauri 的文件 2
- `api/path`（1 文件）：join(1)
- `plugin-fs`（1 文件）：lstat(1), mkdir(1), readDir(1), readTextFile(1), writeTextFile(1)
- `plugin-store`（1 文件）：Store(1)
- plugin-store 文件名：`chat-schedule-preferences.json`
- Tauri 事件名：`article-saved`

### lib/chat-ui

- 文件 15，行 1928，用 Tauri 的文件 2
- `plugin-fs`（2 文件）：readDir(1), lstat(1)
- 浏览器能力（文件数）：crypto_subtle(1)

### lib/config-center

- 文件 2，行 191，用 Tauri 的文件 1
- `plugin-http`（1 文件）：fetch(1)

### lib/context

- 文件 1，行 326，用 Tauri 的文件 0

### lib/diagnostics

- 文件 2，行 212，用 Tauri 的文件 0

### lib/imageHosting

- 文件 9，行 1659，用 Tauri 的文件 7
- `plugin-http`（5 文件）：fetch(5), Proxy(4)
- `plugin-store`（7 文件）：Store(7)
- `api/path`（1 文件）：appDataDir(1)
- `plugin-fs`（1 文件）：mkdir(1), exists(1), writeFile(1), remove(1)
- plugin-store 文件名：`store.json`
- 浏览器能力（文件数）：fetch(6), crypto_subtle(2)

### lib/local-mcp

- 文件 3，行 714，用 Tauri 的文件 1
- `plugin-fs`（1 文件）：exists(1), lstat(1), readDir(1), readTextFile(1)
- 浏览器能力（文件数）：crypto_subtle(1)

### lib/markdown

- 文件 3，行 592，用 Tauri 的文件 0
- 浏览器能力（文件数）：fetch(1)

### lib/mcp

- 文件 11，行 1403，用 Tauri 的文件 3
- `api/core`（2 文件）：invoke(2)
- `plugin-http`（1 文件）：fetch(1)
- `api/event`（1 文件）：listen(1)
- invoke 命令：`start_mcp_stdio_server`×1, `stop_mcp_server`×1, `send_mcp_notification`×1, `send_mcp_message`×1, `inspect_mcp_runtime`×1, `install_mcp_runtime`×1, `cancel_mcp_runtime_install`×1

### lib/memory

- 文件 5，行 653，用 Tauri 的文件 0

### lib/plugins

- 文件 32，行 8566，用 Tauri 的文件 6
- `api/app`（1 文件）：getVersion(1)
- `api/core`（2 文件）：invoke(2)
- `plugin-os`（2 文件）：platform(2)
- `api/path`（1 文件）：appDataDir(1), join(1)
- `plugin-dialog`（2 文件）：save(2)
- `plugin-fs`（2 文件）：writeFile(2)
- `plugin-clipboard-manager`（1 文件）：writeHtml(1), writeText(1)
- `api/window`（1 文件）：getCurrentWindow(1)
- `api/event`（1 文件）：listen(1), UnlistenFn(1)
- invoke 命令：`plugin_terminal_close`×1, `plugin_terminal_open`×1, `plugin_terminal_write`×1, `plugin_terminal_resize`×1
- 动态 invoke（命令名非字面量）：1 个文件
- Tauri 事件名：`editor-file-content-updated`, `editor-file-close`, `editor-file-path-changed`, `article-saved`, `editor-insert`
- 浏览器能力（文件数）：fetch(1), Selection/Range API(2), Canvas 2D/OffscreenCanvas(1), localStorage(2), BroadcastChannel/postMessage(4), navigator.clipboard(1), crypto_subtle(1)
- Next 特性（文件数）：next-intl(1)

### lib/self-hosted-sync

- 文件 38，行 14135，用 Tauri 的文件 21
- `api/path`（11 文件）：join(11), appDataDir(4), dirname(1)
- `plugin-fs`（12 文件）：readFile(9), exists(8), mkdir(6), readDir(5), readTextFile(5), writeFile(5), BaseDirectory(4), lstat(2), remove(1), rename(1), writeTextFile(1)
- `api/core`（16 文件）：invoke(16)
- `plugin-http`（1 文件）：fetch(1)
- `plugin-store`（12 文件）：Store(12)
- `api/event`（1 文件）：listen(1)
- `plugin-os`（1 文件）：platform(1)
- `plugin-opener`（1 文件）：openUrl(1)
- invoke 命令：`self_hosted_encrypt_bytes`×1, `self_hosted_decrypt_packed_bytes`×1, `self_hosted_atomic_write`×6, `self_hosted_sha256`×9, `self_hosted_portable_path`×10, `self_hosted_structured_object_id`×1, `self_hosted_encrypt`×3, `self_hosted_decrypt`×1, `self_hosted_decrypt_packed`×1, `self_hosted_move_path`×2, `self_hosted_delete_directory`×3, `self_hosted_delete_file`×3, `self_hosted_recover_file_journal`×1, `self_hosted_import_object_id`×1, `self_hosted_move_source_path`×1, `self_hosted_generate_workspace_key`×2, `self_hosted_secure_clear_session`×1, `self_hosted_secure_set`×1, `self_hosted_secure_get`×1, `self_hosted_secure_delete`×1, `self_hosted_secure_store_session`×1, `self_hosted_secure_retry_access`×1, `self_hosted_generate_device_key_pair`×1, `self_hosted_create_directory`×2, `self_hosted_flush_switch_data`×1
- plugin-store 文件名：`store.json`
- Tauri 事件名：`self-hosted-conflicts-changed`, `self-hosted-conflict-resolved`, `self-hosted-note-collaboration-reset`, `self-hosted-app-resumed`, `self-hosted-library-activity`, `sync-engine-completed`, `self-hosted-workspaces-discovered`, `self-hosted-binding-ready`, `editor-file-path-changed`, `sync-content-updated`, `editor-file-close`
- 浏览器能力（文件数）：crypto_subtle(3), fetch(1), localStorage(1), WebSocket(1)
- Next 特性（文件数）：process.env(1)

### lib/shortcut

- 文件 2，行 176，用 Tauri 的文件 2
- `api/core`（1 文件）：invoke(1)
- `api/window`（1 文件）：getCurrentWindow(1)
- `api/event`（1 文件）：emitTo(1)
- `api/webviewWindow`（2 文件）：WebviewWindow(1), getCurrentWebviewWindow(1)
- `plugin-store`（1 文件）：Store(1)
- invoke 命令：`remember_quick_record_foreground`×1
- plugin-store 文件名：`store.json`

### lib/skills

- 文件 13，行 3957，用 Tauri 的文件 8
- `api/core`（4 文件）：invoke(4)
- `plugin-fs`（3 文件）：BaseDirectory(3), readFile(2), readDir(2), exists(2), lstat(1), open(1), DirEntry(1), mkdir(1)
- `plugin-store`（3 文件）：Store(3)
- `api/path`（2 文件）：appDataDir(2)
- invoke 命令：`validate_skill_package`×1, `install_skill_package`×1, `search_remote_skills`×1, `inspect_remote_skill`×1, `install_remote_skill`×1, `cancel_remote_skill_download`×1, `inspect_skill_python`×1, `inspect_skill_environment`×1, `cancel_skill_script`×1, `uninstall_skill`×1
- 动态 invoke（命令名非字面量）：1 个文件
- plugin-store 文件名：`store.json`
- 浏览器能力（文件数）：crypto_subtle(2)

### lib/speech

- 文件 10，行 671，用 Tauri 的文件 0
- 浏览器能力（文件数）：SpeechRecognition(1), speechSynthesis(1), AudioContext(3), MediaRecorder(1)

### lib/sync

- 文件 67，行 28033，用 Tauri 的文件 49
- `plugin-store`（37 文件）：Store(37)
- `api/app`（1 文件）：-
- `plugin-http`（17 文件）：fetch(14), Proxy(13), ClientOptions(4)
- `plugin-fs`（16 文件）：readFile(13), exists(9), mkdir(8), BaseDirectory(7), writeFile(7), remove(5), readDir(3), lstat(3), writeTextFile(1), stat(1), (dynamic import)(1), readTextFile(1), rename(1)
- `api/core`（5 文件）：invoke(5)
- `plugin-os`（3 文件）：platform(3)
- `plugin-dialog`（1 文件）：confirm(1)
- `api/path`（3 文件）：join(2), dirname(2), appDataDir(1)
- invoke 命令：`snapshot_android_cloud_folder_path`×1, `move_android_cloud_folder_path`×1, `get_icloud_sync_folder`×1, `pick_ios_sync_folder`×1, `restore_ios_sync_folder`×1, `release_ios_sync_folder`×1, `pick_android_sync_folder`×1, `release_android_sync_folder`×1, `test_android_cloud_folder`×1, `test_cloud_folder_sync`×1, `write_android_cloud_folder_file`×1, `write_cloud_folder_sync_file`×1, `read_android_cloud_folder_file`×1, `read_cloud_folder_sync_file`×1, `delete_android_cloud_folder_file`×1, `delete_cloud_folder_sync_file`×1, `list_android_cloud_folder_files`×1, `list_cloud_folder_sync_files`×1, `migrate_workspace_to_cloud_folder`×1, `microsoft_oauth_request`×1, `set_android_secure_value`×1, `get_android_secure_value`×1, `delete_android_secure_value`×1, `self_hosted_move_source_path`×1, `self_hosted_portable_path`×1
- 动态 invoke（命令名非字面量）：2 个文件
- plugin-store 文件名：`store.json`, `onedrive_data_sync_recovery.json`, `sync_file_proofs.json`, `sync_remote_content_cache.json`, `sync_config.json`, `sync_logs.json`, `sync_timing_logs.json`, `workspace_path_moves.json`
- Tauri 事件名：`auto-data-sync-state-changed`, `workspace-file-changed`, `sync-pulled`, `sync-directory-completed`
- 浏览器能力（文件数）：fetch(16), crypto_subtle(11), input[type=file]/FileReader(2)
- Next 特性（文件数）：process.env(1)

### lib/web-capture

- 文件 4，行 1012，用 Tauri 的文件 2
- `plugin-fs`（1 文件）：BaseDirectory(1), mkdir(1), remove(1), writeFile(1)
- `plugin-http`（2 文件）：fetch(2)

### lib/web-clipper

- 文件 1，行 56，用 Tauri 的文件 0

### lib/web-search

- 文件 5，行 1093，用 Tauri 的文件 2
- `plugin-http`（1 文件）：fetch(1)
- `plugin-store`（1 文件）：Store(1)
- plugin-store 文件名：`store.json`

### lib/wiki

- 文件 21，行 5937，用 Tauri 的文件 10
- `plugin-store`（9 文件）：Store(9)
- `plugin-fs`（5 文件）：exists(4), readTextFile(3), readFile(3), stat(2), mkdir(1), remove(1), writeTextFile(1), lstat(1), FileInfo(1)
- plugin-store 文件名：`store.json`, `sync_config.json`
- 浏览器能力（文件数）：crypto_subtle(1)

### stores

- 文件 39，行 15718，用 Tauri 的文件 20
- `api/path`（1 文件）：join(1), appDataDir(1)
- `plugin-fs`（2 文件）：BaseDirectory(2), DirEntry(1), exists(1), mkdir(1), readDir(1), readTextFile(1), writeTextFile(1), stat(1), readFile(1), writeFile(1)
- `plugin-store`（19 文件）：Store(19)
- `api/event`（2 文件）：emit(2), listen(1)
- `api/app`（1 文件）：getVersion(1)
- `plugin-global-shortcut`（1 文件）：isRegistered(1), register(1), unregister(1)
- `plugin-os`（1 文件）：platform(1)
- `api/core`（2 文件）：invoke(2)
- `plugin-updater`（1 文件）：check(1), Update(1)
- `plugin-http`（1 文件）：fetch(1)
- invoke 命令：`self_hosted_recover_file_journal`×1, `self_hosted_pending_file_journal`×1, `self_hosted_flush_switch_data`×1, `get_desktop_update_target`×1
- plugin-store 文件名：`store.json`
- Tauri 事件名：`article-opened`, `editor-navigation-path-deleted`, `editor-navigation-path-moved`, `sync-directory-completed`, `editor-content-from-remote`, `editor-external-change-preserved`, `article-saved`, `editor-save-failed`, `editor-file-close`
- 浏览器能力（文件数）：MediaRecorder(1), getUserMedia(1), localStorage(2), SpeechRecognition(1), crypto_subtle(1)

### types

- 文件 5，行 834，用 Tauri 的文件 0

## 4. invoke 命令 → 使用文件

| 命令 | 使用文件数 | 首个使用位置 |
|---|---:|---|
| `ai_binary_request` | 1 | lib/ai/tauri-client.ts |
| `ai_chat_completion_stream` | 1 | lib/ai/tauri-client.ts |
| `ai_json_request` | 1 | lib/ai/tauri-client.ts |
| `ai_multipart_request` | 1 | lib/ai/tauri-client.ts |
| `ai_speech_stream` | 1 | lib/ai/tauri-client.ts |
| `ai_transcribe_append` | 1 | lib/ai/tauri-client.ts |
| `ai_transcribe_stream` | 1 | lib/ai/tauri-client.ts |
| `begin_desktop_screenshot` | 1 | lib/desktop-screenshot.ts |
| `browser_close` | 2 | app/core/main/editor/browser-panel.tsx |
| `browser_create` | 1 | app/core/main/editor/browser-panel.tsx |
| `browser_get_content` | 2 | app/core/main/chat/agent-session-context.ts |
| `browser_get_url` | 1 | app/core/main/editor/browser-panel.tsx |
| `browser_history` | 1 | app/core/main/editor/browser-panel.tsx |
| `browser_history_state` | 1 | app/core/main/editor/browser-panel.tsx |
| `browser_navigate` | 1 | app/core/main/editor/browser-panel.tsx |
| `browser_set_bounds` | 1 | app/core/main/editor/browser-panel.tsx |
| `browser_set_theme` | 1 | app/core/main/editor/browser-panel.tsx |
| `browser_set_visible` | 1 | app/core/main/editor/browser-panel.tsx |
| `browser_snapshot` | 1 | app/core/main/editor/browser-panel.tsx |
| `cancel_ai_request` | 1 | lib/ai/tauri-client.ts |
| `cancel_desktop_screenshot` | 1 | app/screenshot/page.tsx |
| `cancel_mcp_runtime_install` | 1 | lib/mcp/runtime-assistant.ts |
| `cancel_remote_skill_download` | 1 | lib/skills/remote.ts |
| `cancel_skill_script` | 1 | lib/skills/runtime.ts |
| `cleanup_screenshot_cache` | 1 | app/core/main/mark/control-scan.tsx |
| `close_developer_tools` | 1 | lib/developer-tools.ts |
| `complete_desktop_screenshot` | 1 | app/screenshot/page.tsx |
| `create_managed_backup` | 1 | lib/backup/managed-backup.ts |
| `delete_android_cloud_folder_file` | 1 | lib/sync/cloud-folder.ts |
| `delete_android_secure_value` | 1 | lib/sync/onedrive.ts |
| `delete_cloud_folder_sync_file` | 1 | lib/sync/cloud-folder.ts |
| `delete_local_database` | 1 | components/error-recovery.tsx |
| `drain_desktop_screenshot_results` | 1 | components/desktop-screenshot-bridge.tsx |
| `drain_pending_open_files` | 1 | app/core/layout.tsx |
| `drain_pending_plugin_install_requests` | 1 | app/core/layout.tsx |
| `execute_record_transaction` | 1 | db/index.ts |
| `export_app_data` | 1 | components/error-recovery.tsx |
| `fail_desktop_screenshot` | 1 | app/screenshot/page.tsx |
| `fail_pinned_screenshot_record` | 1 | components/desktop-screenshot-bridge.tsx |
| `fuzzy_search` | 1 | lib/fuzzy-search.ts |
| `fuzzy_search_parallel` | 1 | lib/fuzzy-search.ts |
| `get_android_secure_value` | 1 | lib/sync/onedrive.ts |
| `get_app_storefront_country_code` | 1 | lib/ai/storefront-policy.ts |
| `get_desktop_screenshot` | 1 | app/screenshot/page.tsx |
| `get_desktop_update_target` | 1 | stores/update.ts |
| `get_icloud_sync_folder` | 1 | lib/sync/cloud-folder.ts |
| `get_local_mcp_status` | 1 | app/core/setting/mcp/local-mcp-server.tsx |
| `get_or_create_local_mcp_connection` | 1 | app/core/setting/mcp/local-mcp-server.tsx |
| `get_pinned_screenshot` | 1 | app/screenshot-pin/page.tsx |
| `get_system_media_permissions` | 1 | app/core/setting/general/system-permissions.tsx |
| `get_web_clipper_status` | 1 | app/core/setting/record/web-clipper-settings.tsx |
| `hide_quick_record_window` | 1 | lib/quick-record-window.ts |
| `import_notion_zip` | 1 | app/core/main/file/use-markdown-import.ts |
| `import_skill` | 1 | app/core/setting/skills/components/skill-install-actions.tsx |
| `inspect_mcp_runtime` | 1 | lib/mcp/runtime-assistant.ts |
| `inspect_remote_skill` | 1 | lib/skills/remote.ts |
| `inspect_skill_environment` | 1 | lib/skills/runtime.ts |
| `inspect_skill_python` | 1 | lib/skills/runtime.ts |
| `install_mcp_runtime` | 1 | lib/mcp/runtime-assistant.ts |
| `install_remote_skill` | 1 | lib/skills/remote.ts |
| `install_skill_package` | 1 | lib/skills/creator.ts |
| `is_developer_tools_open` | 1 | lib/developer-tools.ts |
| `list_android_cloud_folder_files` | 1 | lib/sync/cloud-folder.ts |
| `list_cloud_folder_sync_files` | 1 | lib/sync/cloud-folder.ts |
| `list_managed_backups` | 1 | lib/backup/managed-backup.ts |
| `list_ocr_providers` | 1 | lib/ocr-packages.ts |
| `list_system_fonts` | 1 | lib/font-settings.ts |
| `microsoft_oauth_request` | 1 | lib/sync/onedrive.ts |
| `migrate_workspace_to_cloud_folder` | 1 | lib/sync/cloud-folder.ts |
| `move_android_cloud_folder_path` | 1 | lib/sync/cloud-folder-path-move.ts |
| `move_paths_to_trash` | 1 | app/core/main/file/system-trash.ts |
| `open_developer_tools` | 1 | lib/developer-tools.ts |
| `open_record_file` | 1 | app/mobile/record/mobile-record-detail.tsx |
| `parse_document` | 1 | lib/document-parser.ts |
| `pick_android_record_file` | 1 | app/core/main/mark/control-file.tsx |
| `pick_android_sync_folder` | 1 | lib/sync/cloud-folder.ts |
| `pick_ios_sync_folder` | 1 | lib/sync/cloud-folder.ts |
| `pin_screenshot` | 2 | app/core/main/mark/control-scan.tsx |
| `plugin_terminal_close` | 1 | lib/plugins/frame-capabilities.ts |
| `plugin_terminal_open` | 1 | lib/plugins/frame-capabilities.ts |
| `plugin_terminal_resize` | 1 | lib/plugins/frame-capabilities.ts |
| `plugin_terminal_write` | 1 | lib/plugins/frame-capabilities.ts |
| `print_webview` | 1 | app/print/page.tsx |
| `read_android_cloud_folder_file` | 1 | lib/sync/cloud-folder.ts |
| `read_cloud_folder_sync_file` | 1 | lib/sync/cloud-folder.ts |
| `read_pinned_screenshot` | 1 | app/screenshot-pin/page.tsx |
| `read_vector_documents` | 1 | db/vector.ts |
| `ready_desktop_screenshot` | 1 | app/screenshot/page.tsx |
| `ready_pinned_screenshot` | 1 | app/screenshot-pin/page.tsx |
| `release_android_sync_folder` | 1 | lib/sync/cloud-folder.ts |
| `release_ios_sync_folder` | 1 | lib/sync/cloud-folder.ts |
| `remember_quick_record_foreground` | 1 | lib/shortcut/quick-record-text.ts |
| `remove_desktop_screenshot_result` | 1 | components/desktop-screenshot-bridge.tsx |
| `replace_bm25_source` | 1 | lib/bm25-disk.ts |
| `request_screen_capture_permission` | 1 | app/core/setting/general/system-permissions.tsx |
| `reset_local_mcp_access_token` | 1 | app/core/setting/mcp/local-mcp-server.tsx |
| `resolve_local_mcp_request` | 1 | components/local-mcp-bridge.tsx |
| `resolve_web_clipper_request` | 1 | components/web-clipper-bridge.tsx |
| `restore_ios_sync_folder` | 1 | lib/sync/cloud-folder.ts |
| `restore_managed_backup` | 1 | lib/backup/managed-backup.ts |
| `run_ocr_provider` | 1 | lib/ocr-packages.ts |
| `save_pinned_screenshot` | 1 | app/screenshot-pin/page.tsx |
| `screenshot` | 1 | app/core/main/mark/control-scan.tsx |
| `search_article_fuzzy` | 1 | lib/rag.ts |
| `search_remote_skills` | 1 | lib/skills/remote.ts |
| `search_vector_documents` | 1 | db/vector.ts |
| `self_hosted_atomic_write` | 7 | app/core/setting/sync/self-hosted-workspaces.tsx |
| `self_hosted_create_directory` | 2 | lib/self-hosted-sync/runtime.ts |
| `self_hosted_decrypt` | 1 | lib/self-hosted-sync/crypto.ts |
| `self_hosted_decrypt_packed` | 1 | lib/self-hosted-sync/crypto.ts |
| `self_hosted_decrypt_packed_bytes` | 1 | lib/self-hosted-sync/blob.ts |
| `self_hosted_delete_directory` | 3 | lib/self-hosted-sync/files.ts |
| `self_hosted_delete_file` | 3 | lib/self-hosted-sync/files.ts |
| `self_hosted_encrypt` | 3 | lib/self-hosted-sync/crypto.ts |
| `self_hosted_encrypt_bytes` | 1 | lib/self-hosted-sync/blob.ts |
| `self_hosted_flush_switch_data` | 2 | lib/self-hosted-sync/switch-backup.ts |
| `self_hosted_generate_device_key_pair` | 1 | lib/self-hosted-sync/profile.ts |
| `self_hosted_generate_workspace_key` | 2 | lib/self-hosted-sync/profile.ts |
| `self_hosted_import_object_id` | 1 | lib/self-hosted-sync/outbox.ts |
| `self_hosted_move_path` | 2 | lib/self-hosted-sync/files.ts |
| `self_hosted_move_source_path` | 2 | lib/self-hosted-sync/path-move.ts |
| `self_hosted_pending_file_journal` | 1 | stores/sync-platform-switch.ts |
| `self_hosted_portable_path` | 13 | app/core/setting/sync/self-hosted-workspaces.tsx |
| `self_hosted_recover_file_journal` | 2 | lib/self-hosted-sync/lifecycle.ts |
| `self_hosted_secure_clear_session` | 1 | lib/self-hosted-sync/profile.ts |
| `self_hosted_secure_delete` | 1 | lib/self-hosted-sync/profile.ts |
| `self_hosted_secure_get` | 1 | lib/self-hosted-sync/profile.ts |
| `self_hosted_secure_retry_access` | 1 | lib/self-hosted-sync/profile.ts |
| `self_hosted_secure_set` | 1 | lib/self-hosted-sync/profile.ts |
| `self_hosted_secure_store_session` | 1 | lib/self-hosted-sync/profile.ts |
| `self_hosted_sha256` | 9 | lib/self-hosted-sync/collaboration.ts |
| `self_hosted_structured_object_id` | 1 | lib/self-hosted-sync/crypto.ts |
| `send_mcp_message` | 1 | lib/mcp/client.ts |
| `send_mcp_notification` | 1 | lib/mcp/client.ts |
| `set_android_secure_value` | 1 | lib/sync/onedrive.ts |
| `set_desktop_screenshot_dialog_mode` | 1 | app/screenshot/page.tsx |
| `set_local_mcp_enabled` | 1 | app/core/setting/mcp/local-mcp-server.tsx |
| `set_local_mcp_host` | 1 | app/core/setting/mcp/local-mcp-server.tsx |
| `set_local_mcp_port` | 1 | app/core/setting/mcp/local-mcp-server.tsx |
| `set_local_mcp_ready` | 1 | components/local-mcp-bridge.tsx |
| `set_mobile_system_bars` | 1 | components/mobile-statusbar.tsx |
| `set_web_clipper_enabled` | 1 | app/core/setting/record/web-clipper-settings.tsx |
| `set_web_clipper_ready` | 1 | components/web-clipper-bridge.tsx |
| `snapshot_android_cloud_folder_path` | 1 | lib/sync/cloud-folder-path-move.ts |
| `start_mcp_stdio_server` | 1 | lib/mcp/client.ts |
| `stop_mcp_server` | 1 | lib/mcp/client.ts |
| `take_android_markdown_files` | 1 | app/core/main/mark/control-file.tsx |
| `test_android_cloud_folder` | 1 | lib/sync/cloud-folder.ts |
| `test_cloud_folder_sync` | 1 | lib/sync/cloud-folder.ts |
| `track_analytics_event` | 1 | lib/event-report.ts |
| `uninstall_skill` | 1 | lib/skills/uninstall.ts |
| `update_tray_record_toolbar_config` | 1 | app/core/layout.tsx |
| `validate_skill_package` | 1 | lib/skills/creator.ts |
| `write_android_cloud_folder_file` | 1 | lib/sync/cloud-folder.ts |
| `write_cloud_folder_sync_file` | 1 | lib/sync/cloud-folder.ts |
| `write_vector_documents` | 1 | db/vector.ts |
