# 键值存储与浏览器存储扫描（自动生成）

由 `tools/audit/scan-storage.mjs` 生成。启发式扫描，归属与键需人工复核（见脚本头部限制说明）。

## 1. plugin-store 文件（TS 侧 `Store.load(...)`）

| 文件名 | 出现次数 | 位置(前 8) |
|---|---|---|
| `store.json` | 578 | src/app/core/layout.tsx:201<br>src/app/core/layout.tsx:221<br>src/app/core/layout.tsx:339<br>src/app/core/main/canvas/canvas-sidebar.tsx:321<br>src/app/core/main/canvas/canvas-sidebar.tsx:369<br>src/app/core/main/chat/clipboard-listener.tsx:17<br>src/app/core/main/chat/clipboard-monitor.tsx:22<br>src/app/core/main/chat/clipboard-monitor.tsx:40<br>… |
| `editor-windows.json` | 6 | src/lib/editor-windows.ts:71<br>src/lib/editor-windows.ts:88<br>src/lib/editor-windows.ts:106<br>src/lib/editor-windows.ts:137<br>src/lib/editor-windows.ts:174<br>src/lib/editor-windows.ts:227 |
| `sponsored-model-usage.json` | 4 | src/hooks/use-notegen-limited-usage.ts:28<br>src/lib/ai/sponsored-model-limits.ts:54<br>src/lib/ai/sponsored-model-limits.ts:104<br>src/lib/ai/sponsored-model-limits.ts:135 |
| `sync_config.json` | 4 | src/lib/sync/sync-manager.ts:108<br>src/lib/sync/sync-manager.ts:132<br>src/lib/wiki/pending-uploads.ts:101<br>src/lib/wiki/sync.ts:121 |
| `initial-setup.json` | 3 | src/lib/initial-setup.ts:44<br>src/lib/initial-setup.ts:49<br>src/lib/initial-setup.ts:71 |
| `onedrive_pending_uploads.json` | 3 | src/lib/sync/onedrive.ts:947<br>src/lib/sync/onedrive.ts:963<br>src/lib/sync/onedrive.ts:1003 |
| `sync_logs.json` | 3 | src/lib/sync/sync-manager.ts:745<br>src/lib/sync/sync-manager.ts:772<br>src/lib/sync/sync-manager.ts:785 |
| `desktop-screenshot.json` | 2 | src/components/desktop-screenshot-bridge.tsx:38<br>src/components/desktop-screenshot-bridge.tsx:55 |
| `onedrive_data_sync_recovery.json` | 2 | src/lib/sync/auto-data-sync-queue.ts:1820<br>src/lib/sync/auto-data-sync-queue.ts:1825 |
| `print-export.json` | 2 | src/app/core/main/editor/markdown/markdown-export.ts:602<br>src/app/print/page.tsx:49 |
| `sync_file_proofs.json` | 2 | src/lib/sync/file-sync-proof.ts:45<br>src/lib/sync/file-sync-proof.ts:59 |
| `sync_remote_content_cache.json` | 2 | src/lib/sync/remote-content-cache.ts:62<br>src/lib/sync/remote-content-cache.ts:132 |
| `agent_debug_logs.json` | 1 | src/lib/agent/debug-log.ts:38 |
| `app-lock.json` | 1 | src/lib/app-lock.ts:16 |
| `browser.json` | 1 | src/stores/browser.ts:34 |
| `chat-schedule-preferences.json` | 1 | src/lib/chat-schedule/preferences.ts:24 |
| `cloud_folder_file_tree_cache.json` | 1 | src/lib/sync/cloud-folder-tree-cache.ts:19 |
| `self-hosted-sync-ui.json` | 1 | src/hooks/use-self-hosted-sync-status.ts:41 |
| `sync_timing_logs.json` | 1 | src/lib/sync/sync-timing.ts:16 |
| `workspace_path_moves.json` | 1 | src/lib/sync/workspace-path-moves.ts:402 |

## 2. plugin-store 键（共 293 个不同键，1350 处调用）

| 键 | 操作 | 同文件加载的 store | 位置(前 3) |
|---|---|---|---|
| `<dynamic activeFilePathKey>` | get | store.json | src/stores/article.ts:3348 |
| `<dynamic await>` | get/set | store.json, onedrive_data_sync_recovery.json | src/lib/sync/auto-data-sync-queue.ts:218<br>src/lib/sync/auto-data-sync-queue.ts:227<br>src/lib/sync/auto-data-sync-queue.ts:634<br>…共 26 处 |
| `<dynamic baseKey>` | get | store.json, onedrive_data_sync_recovery.json | src/lib/sync/auto-data-sync-queue.ts:221 |
| `<dynamic baselineKey>` | set | store.json, onedrive_data_sync_recovery.json | src/lib/sync/auto-data-sync-queue.ts:644 |
| `<dynamic cacheKey>` | get/set | ? | src/lib/context/loader.ts:151<br>src/lib/context/loader.ts:243<br>src/lib/plugins/code-block-renderers.ts:193<br>…共 4 处 |
| `<dynamic choiceKey>` | set/get/delete | store.json | src/lib/self-hosted-sync/initial-library-choice.ts:35<br>src/lib/self-hosted-sync/initial-library-choice.ts:37<br>src/lib/self-hosted-sync/initial-library-choice.ts:40 |
| `<dynamic config.tokenKey>` | get/set | store.json | src/app/core/setting/sync/components/sync-platform-card.tsx:43<br>src/app/core/setting/sync/components/sync-platform-card.tsx:62 |
| `<dynamic connectionKey>` | set/delete/get | store.json | src/lib/sync/gitea-connection.ts:71<br>src/lib/sync/gitea-connection.ts:77<br>src/lib/sync/gitea-connection.ts:78<br>…共 8 处 |
| `<dynamic context.key>` | get/set | store.json, workspace_path_moves.json | src/lib/sync/workspace-path-moves.ts:162<br>src/lib/sync/workspace-path-moves.ts:183<br>src/lib/sync/workspace-path-moves.ts:200<br>…共 10 处 |
| `<dynamic dirtyKey>` | get/set | store.json, onedrive_data_sync_recovery.json | src/lib/sync/auto-data-sync-queue.ts:639<br>src/lib/sync/auto-data-sync-queue.ts:640 |
| `<dynamic documentKey>` | set/delete | print-export.json | src/app/core/main/editor/markdown/markdown-export.ts:603<br>src/app/core/main/editor/markdown/markdown-export.ts:618 |
| `<dynamic field>` | get/set | store.json | src/stores/setting.ts:916<br>src/stores/setting.ts:918 |
| `<dynamic first>` | get/delete | ? | src/lib/plugins/code-block-renderers.ts:211<br>src/lib/plugins/code-block-renderers.ts:212 |
| `<dynamic getCacheStoreKey>` | get/set | cloud_folder_file_tree_cache.json | src/lib/sync/cloud-folder-tree-cache.ts:47<br>src/lib/sync/cloud-folder-tree-cache.ts:60 |
| `<dynamic id>` | get/delete/set | editor-windows.json | src/lib/editor-windows.ts:72<br>src/lib/editor-windows.ts:89<br>src/lib/editor-windows.ts:197<br>…共 4 处 |
| `<dynamic identity>` | get/delete/set | store.json, onedrive_pending_uploads.json | src/lib/sync/onedrive.ts:949<br>src/lib/sync/onedrive.ts:958<br>src/lib/sync/onedrive.ts:1007<br>…共 4 处 |
| `<dynamic key>` | set/get/delete | store.json, print-export.json, sponsored-model-usage.json, onedrive_data_sync_recovery.json, sync_file_proofs.json | src/app/core/main/editor/markdown/use-desktop-editor-outline.ts:20<br>src/app/core/main/editor/markdown/use-desktop-editor-outline.ts:29<br>src/app/core/main/file/file-manager.tsx:639<br>…共 53 处 |
| `<dynamic LEGACY_REPO_KEYS>` | get | store.json | src/lib/sync/workspace-repos.ts:30 |
| `<dynamic modelType>` | get | store.json | src/lib/ai/utils.ts:66 |
| `<dynamic name>` | get/set | store.json | src/lib/sync/path-move-metadata.ts:188<br>src/lib/sync/path-move-metadata.ts:232<br>src/lib/sync/path-move-metadata.ts:249 |
| `<dynamic pathOrSha>` | get/set | store.json | src/lib/sync/git-platform-path-move.ts:249<br>src/lib/sync/git-platform-path-move.ts:286 |
| `<dynamic pendingSetupKey>` | get | store.json | src/hooks/use-pending-self-hosted-setup.ts:28 |
| `<dynamic platform>` | get | store.json | src/lib/sync/provider-status.ts:38 |
| `<dynamic session.id>` | delete | editor-windows.json | src/lib/editor-windows.ts:114 |
| `<dynamic sessionId>` | get/set/delete | desktop-screenshot.json | src/components/desktop-screenshot-bridge.tsx:39<br>src/components/desktop-screenshot-bridge.tsx:47<br>src/components/desktop-screenshot-bridge.tsx:56 |
| `<dynamic storageKey>` | set | store.json | src/stores/ragSettings.ts:135 |
| `<dynamic storeKey>` | get/set | store.json | src/app/core/setting/components/model-select.tsx:188<br>src/app/core/setting/components/model-select.tsx:202<br>src/app/core/setting/components/model-select.tsx:215<br>…共 9 处 |
| `<dynamic successKey>` | get/set | self-hosted-sync-ui.json, store.json | src/hooks/use-self-hosted-sync-status.ts:122<br>src/hooks/use-self-hosted-sync-status.ts:133 |
| `<dynamic tag.id>` | get | store.json, onedrive_data_sync_recovery.json | src/lib/sync/auto-data-sync-queue.ts:2358 |
| `<dynamic TOKEN_KEYS>` | get | store.json | src/lib/sync/repository-check.ts:112 |
| `<dynamic tokenKey>` | get/set | store.json | src/hooks/use-sync-settings.ts:84<br>src/hooks/use-sync-settings.ts:115<br>src/hooks/use-sync-settings.ts:127<br>…共 4 处 |
| `<template ${await getConversationTagIdsKey(store, platform)}:identity>` | get | store.json | src/lib/sync/conversation-sync.ts:187 |
| `<template ${key}:identity>` | set/get | store.json | src/lib/sync/conversation-sync.ts:173<br>src/lib/sync/conversation-sync.ts:1610<br>src/lib/tag-sync.ts:128<br>…共 4 处 |
| `<template ${platform}Branch>` | get | store.json | src/lib/sync/platform-switch-plan.ts:378 |
| `<template ${platform}CustomUrl>` | get | store.json | src/lib/sync/platform-switch-plan.ts:377<br>src/lib/sync/repository-check.ts:114 |
| `<template ${platform}InstanceType>` | get | store.json | src/lib/sync/platform-switch-plan.ts:377<br>src/lib/sync/repository-check.ts:113 |
| `<template ${platform}SyncConfig>` | get | store.json | src/lib/sync/platform-switch-plan.ts:382<br>src/lib/sync/provider-status.ts:74 |
| `<template ${platform}Username>` | get | store.json | src/lib/sync/platform-switch-plan.ts:376<br>src/lib/sync/platform-switch-plan.ts:389 |
| `<template ${provider}AccessToken>` | get | store.json | src/lib/sync/git-platform-path-move.ts:111 |
| `<template ${provider}Branch>` | get | store.json | src/lib/sync/git-platform-path-move.ts:127<br>src/lib/wiki/context.ts:108 |
| `<template ${provider}CustomUrl>` | get | store.json | src/lib/wiki/context.ts:108 |
| `<template ${provider}Username>` | get | store.json | src/lib/sync/git-platform-path-move.ts:110<br>src/lib/wiki/context.ts:107 |
| `<template gitlab_${dataRepo}_project_id>` | get | store.json | src/lib/sync/platform-switch-plan.ts:378 |
| `<template gitlab_${name}_project_id>` | set | store.json | src/lib/sync/gitlab.ts:594<br>src/lib/sync/gitlab.ts:665 |
| `<template gitlab_${repo}_project_id>` | get | store.json, onedrive_data_sync_recovery.json, sync_config.json, sync_logs.json | src/app/core/main/editor/markdown/sync/history-sheet.tsx:130<br>src/lib/sync/auto-data-sync-queue.ts:1410<br>src/lib/sync/folder-sync.ts:406<br>…共 12 处 |
| `<template gitlab_${workspaceRepo}_project_id>` | get | store.json | src/lib/sync/platform-switch-plan.ts:378 |
| `accessToken` | get | store.json, onedrive_data_sync_recovery.json, sync_config.json, sync_logs.json | src/app/mobile/setting/components/mobile-me-page.tsx:176<br>src/lib/skills/remote.ts:73<br>src/lib/sync/auto-data-sync-queue.ts:1395<br>…共 23 处 |
| `activeFilePath` | set/get | store.json | src/app/core/main/chat/message-control/note-output.tsx:59<br>src/components/error-recovery.tsx:120<br>src/stores/article.ts:846<br>…共 5 处 |
| `activeOcrProviderId` | get/set | store.json | src/lib/ocr-packages.ts:28<br>src/lib/ocr-packages.ts:48 |
| `activeTabId` | set/get | store.json | src/components/error-recovery.tsx:119<br>src/components/error-recovery.tsx:173<br>src/stores/article.ts:843<br>…共 5 处 |
| `agentCorePromptVersion` | set | store.json | src/lib/ai/utils.ts:56<br>src/stores/setting.ts:933<br>src/stores/setting.ts:1181 |
| `agentPermissionMode` | set | store.json | src/stores/setting.ts:1189 |
| `agentSystemPromptExtension` | get/set | store.json | src/lib/ai/utils.ts:44<br>src/lib/ai/utils.ts:55<br>src/stores/setting.ts:634<br>…共 6 处 |
| `aiModelList` | set/get | store.json | src/app/core/setting/ai/ai-settings.tsx:311<br>src/app/core/setting/ai/ai-settings.tsx:339<br>src/app/core/setting/ai/ai-settings.tsx:342<br>…共 19 处 |
| `apiKey` | get | store.json | src/lib/ai/utils.ts:409 |
| `app-language` | get | store.json | src/lib/wiki/settings.ts:68 |
| `appFontFamily` | set | store.json | src/stores/setting.ts:1018 |
| `assetsPath` | get/set | store.json | src/lib/image-handler.ts:140<br>src/stores/setting.ts:1675 |
| `audioModel` | set | store.json | src/stores/setting.ts:1125 |
| `autoConversationSyncEnabled` | get/set | store.json | src/stores/setting.ts:659<br>src/stores/setting.ts:661<br>src/stores/setting.ts:1303 |
| `autoConversationTitle` | set | store.json | src/stores/setting.ts:1155 |
| `autoDataSyncEnabled` | get/set | store.json, onedrive_data_sync_recovery.json | src/lib/sync/auto-data-sync-queue.ts:1373<br>src/stores/setting.ts:652<br>src/stores/setting.ts:1278<br>…共 5 处 |
| `autoLinkOpenContent` | set | store.json | src/stores/setting.ts:1148 |
| `autoPullOnOpen` | get/set | store.json, sync_config.json, sync_logs.json | src/lib/sync/sync-manager.ts:116<br>src/lib/wiki/sync.ts:122<br>src/stores/setting.ts:1331 |
| `autoReadClipboard` | get/set | store.json | src/app/core/main/mark/control-link.tsx:72<br>src/app/core/main/mark/control-link.tsx:88<br>src/app/core/main/mark/control-text.tsx:114<br>…共 6 处 |
| `autoRecordSyncEnabled` | get/set | store.json | src/stores/setting.ts:653<br>src/stores/setting.ts:654<br>src/stores/setting.ts:1277 |
| `autoSettingsSyncEnabled` | get/set | store.json | src/stores/setting.ts:656<br>src/stores/setting.ts:657<br>src/stores/setting.ts:1290 |
| `autostartMinimized` | set | store.json | src/stores/setting.ts:1034 |
| `autoSync` | get/set | store.json, sync_config.json | src/lib/wiki/pending-uploads.ts:103<br>src/lib/wiki/sync.ts:122<br>src/stores/setting.ts:1270 |
| `autoVectorEnabled` | get/set | store.json | src/lib/knowledge-index.ts:35<br>src/lib/wiki/settings.ts:47<br>src/lib/wiki/settings.ts:112<br>…共 5 处 |
| `baseURL` | get | store.json | src/lib/ai/utils.ts:408 |
| `bookmarks` | set/get | browser.json | src/stores/browser.ts:61<br>src/stores/browser.ts:84 |
| `canvasDefaultZoom` | get/set | store.json | src/stores/setting.ts:765<br>src/stores/setting.ts:768<br>src/stores/setting.ts:2079 |
| `canvasGridGap` | get/set | store.json | src/stores/setting.ts:758<br>src/stores/setting.ts:761<br>src/stores/setting.ts:2070 |
| `canvasGridStyle` | get/set | store.json | src/stores/setting.ts:751<br>src/stores/setting.ts:754<br>src/stores/setting.ts:2061 |
| `canvasGridVisible` | set | store.json | src/stores/setting.ts:2036 |
| `canvasInsertBehavior` | get/set | store.json | src/stores/setting.ts:803<br>src/stores/setting.ts:806<br>src/stores/setting.ts:2115 |
| `canvasManagerSortMode` | get/set | store.json | src/stores/setting.ts:784<br>src/stores/setting.ts:792<br>src/stores/setting.ts:2097 |
| `canvasManagerViewMode` | get/set | store.json | src/stores/setting.ts:772<br>src/stores/setting.ts:780<br>src/stores/setting.ts:2088 |
| `canvasMinimapVisible` | set | store.json | src/stores/setting.ts:2052 |
| `canvasSnapToGrid` | set | store.json | src/stores/setting.ts:2044 |
| `canvasSyncVersions` | set | store.json | src/lib/sync/canvas-sync.ts:457<br>src/lib/sync/canvas-sync.ts:495<br>src/lib/sync/canvas-sync.ts:552<br>…共 4 处 |
| `canvasWheelBehavior` | get/set | store.json | src/stores/setting.ts:796<br>src/stores/setting.ts:799<br>src/stores/setting.ts:2106 |
| `centeredContent` | get | store.json | src/stores/setting.ts:667 |
| `centerPanelVisible` | set/get | store.json | src/stores/sidebar.ts:147<br>src/stores/sidebar.ts:171<br>src/stores/sidebar.ts:211 |
| `clipboardMonitor` | get/set | store.json | src/app/core/main/chat/clipboard-listener.tsx:18<br>src/app/core/main/chat/clipboard-monitor.tsx:23<br>src/app/core/main/chat/clipboard-monitor.tsx:41 |
| `clipboardMonitorEnabled` | get/set | store.json | src/app/mobile/chat/components/clipboard-toggle.tsx:18<br>src/app/mobile/chat/components/clipboard-toggle.tsx:31 |
| `closeBehavior` | set | store.json | src/stores/setting.ts:1026 |
| `cloudFolderSyncConfig` | get/set/delete | store.json, onedrive_data_sync_recovery.json, sync_config.json, sync_logs.json, workspace_path_moves.json | src/app/core/main/file/file-tree-action-policy.ts:108<br>src/app/core/main/file/folder-item/delete-folder-utils.ts:338<br>src/app/core/main/file/use-file-deletion.ts:77<br>…共 75 处 |
| `cloudinaryImageConfig` | get | store.json | src/lib/imageHosting/index.ts:74<br>src/lib/imageHosting/remote-services.ts:272 |
| `collapsibleList` | get | store.json | src/stores/article.ts:3341 |
| `commitModel` | set | store.json | src/stores/setting.ts:1091 |
| `completionModel` | set | store.json | src/stores/setting.ts:1077 |
| `config` | get/set | store.json, sync_config.json, sync_logs.json | src/lib/sync/sync-manager.ts:109<br>src/lib/sync/sync-manager.ts:133 |
| `contentTextScale` | set | store.json | src/stores/setting.ts:1714 |
| `conversationSyncInitialized` | get/set | store.json | src/db/index.ts:183<br>src/db/index.ts:184 |
| `credential` | get/set | app-lock.json | src/lib/app-lock.ts:25<br>src/lib/app-lock.ts:71<br>src/lib/app-lock.ts:77<br>…共 4 处 |
| `currentPage` | set/get | store.json | src/app/core/layout.tsx:202<br>src/app/core/layout.tsx:340<br>src/app/core/main/page.tsx:316<br>…共 13 处 |
| `currentPromptId` | get/set | store.json | src/lib/ai/utils.ts:23<br>src/stores/prompt.ts:46<br>src/stores/prompt.ts:56<br>…共 4 处 |
| `currentTagId` | set/get | store.json | src/app/core/main/mark/control-text.tsx:178<br>src/db/tags.ts:71<br>src/db/tags.ts:206<br>…共 8 处 |
| `customCss` | get/set | store.json | src/components/custom-css-controller.tsx:21<br>src/stores/setting.ts:1835 |
| `customHttpImageConfig` | get | store.json | src/lib/imageHosting/index.ts:70<br>src/lib/imageHosting/remote-services.ts:217 |
| `customThemeColors` | set | store.json | src/app/core/setting/general/interface-settings/custom-theme.tsx:74<br>src/app/core/setting/general/interface-settings/custom-theme.tsx:151<br>src/app/mobile/setting/pages/theme/page.tsx:342<br>…共 6 处 |
| `defaults` | get/set | chat-schedule-preferences.json | src/lib/chat-schedule/preferences.ts:25<br>src/lib/chat-schedule/preferences.ts:51 |
| `developerMode` | get/set | store.json | src/app/editor-window/page.tsx:136<br>src/stores/setting.ts:1042 |
| `deviceId` | get/set | store.json | src/lib/sync/conflict-resolution.ts:27<br>src/lib/sync/conflict-resolution.ts:32 |
| `dictationMode` | get/set | store.json | src/stores/setting.ts:875<br>src/stores/setting.ts:1164 |
| `editorContentWidth` | get/set | store.json | src/stores/setting.ts:665<br>src/stores/setting.ts:668<br>src/stores/setting.ts:676<br>…共 4 处 |
| `editorLineHeight` | get/set | store.json | src/stores/setting.ts:681<br>src/stores/setting.ts:684<br>src/stores/setting.ts:1993 |
| `editorModel` | set | store.json | src/stores/setting.ts:1063 |
| `editorShortcuts` | set/get | store.json | src/stores/editor-shortcut.ts:25<br>src/stores/editor-shortcut.ts:34<br>src/stores/editor-shortcut.ts:38 |
| `editorSourceWrap` | set | store.json | src/stores/setting.ts:1969 |
| `editorViewMode` | get/set | store.json | src/stores/setting.ts:688<br>src/stores/setting.ts:691<br>src/stores/setting.ts:2005 |
| `editorWorkspaceLayout:main` | get/set/delete | store.json | src/app/core/main/editor/editor-layout.tsx:457<br>src/app/core/main/editor/editor-layout.tsx:507<br>src/components/error-recovery.tsx:122<br>…共 5 处 |
| `embeddingModel` | get/set | store.json | src/app/core/setting/rag/model-setting.tsx:21<br>src/lib/ai/embedding.ts:35<br>src/lib/rag-sync.ts:191<br>…共 8 处 |
| `enableImageRecognition` | set | store.json | src/stores/setting.ts:1693 |
| `enableOutline` | set | store.json | src/stores/setting.ts:2013 |
| `entries` | set/get | agent_debug_logs.json, sync_remote_content_cache.json, sync_timing_logs.json | src/lib/agent/debug-log.ts:39<br>src/lib/sync/remote-content-cache.ts:133<br>src/lib/sync/remote-content-cache.ts:144<br>…共 5 处 |
| `excludeSensitiveConfig` | get/set | store.json, onedrive_data_sync_recovery.json | src/lib/self-hosted-sync/outbox.ts:887<br>src/lib/self-hosted-sync/structured.ts:317<br>src/lib/self-hosted-sync/switch-apply.ts:423<br>…共 11 处 |
| `fileLocks` | set | store.json | src/lib/sync/conflict-resolution.ts:64<br>src/lib/sync/conflict-resolution.ts:110<br>src/lib/sync/conflict-resolution.ts:129<br>…共 4 处 |
| `fileManagerTextSize` | set | store.json | src/stores/setting.ts:1723 |
| `fileSidebarVisible` | set/get | store.json | src/stores/sidebar.ts:81<br>src/stores/sidebar.ts:81<br>src/stores/sidebar.ts:86 |
| `fixedRecordTagId` | get/set | store.json | src/stores/setting.ts:730<br>src/stores/setting.ts:733<br>src/stores/setting.ts:1917 |
| `giteaAutoSync` | set | store.json | src/stores/setting.ts:1543 |
| `giteeAccessToken` | get/set | store.json, onedrive_data_sync_recovery.json, sync_config.json, sync_logs.json | src/app/mobile/setting/components/mobile-me-page.tsx:216<br>src/lib/skills/remote.ts:75<br>src/lib/sync/auto-data-sync-queue.ts:1401<br>…共 19 处 |
| `giteeAutoSync` | set | store.json | src/stores/setting.ts:1465 |
| `giteeUsername` | get/set | store.json, onedrive_data_sync_recovery.json, sync_config.json, sync_logs.json | src/app/core/main/editor/markdown/sync/history-sheet.tsx:127<br>src/lib/sync/auto-data-sync-queue.ts:1402<br>src/lib/sync/folder-sync.ts:306<br>…共 11 处 |
| `githubCustomImageRepo` | get/set | store.json | src/lib/sync/repo-utils.ts:24<br>src/stores/setting.ts:1864 |
| `githubImageAccessToken` | get/set | store.json | src/app/core/setting/imageHosting/github.tsx:89<br>src/app/core/setting/imageHosting/github.tsx:156<br>src/components/app-sidebar.tsx:48<br>…共 9 处 |
| `githubImageUsername` | get/set | store.json | src/components/app-sidebar.tsx:47<br>src/lib/imageHosting/github.ts:57<br>src/lib/imageHosting/github.ts:93<br>…共 6 处 |
| `githubReleasesCache` | get/set | store.json | src/lib/sync/github.ts:570<br>src/lib/sync/github.ts:607 |
| `githubUsername` | get/set | store.json, onedrive_data_sync_recovery.json, sync_config.json, sync_logs.json | src/app/core/main/editor/markdown/sync/history-sheet.tsx:124<br>src/lib/sync/auto-data-sync-queue.ts:1396<br>src/lib/sync/folder-sync.ts:196<br>…共 16 处 |
| `gitlabAccessToken` | set/get | store.json, onedrive_data_sync_recovery.json, sync_config.json, sync_logs.json | src/app/core/setting/sync/gitlab-sync.tsx:32<br>src/app/core/setting/sync/gitlab-sync.tsx:50<br>src/app/mobile/setting/components/mobile-me-page.tsx:250<br>…共 13 处 |
| `gitlabAutoSync` | set | store.json | src/stores/setting.ts:1493 |
| `gitlabBranch` | get | store.json | src/lib/sync/auto-sync.ts:67<br>src/lib/sync/folder-sync.ts:405 |
| `gitlabCustomUrl` | get/set | store.json, sync_config.json, sync_logs.json | src/app/core/setting/sync/gitlab-sync.tsx:49<br>src/lib/sync/git-platform-path-move.ts:119<br>src/lib/sync/gitlab.ts:59<br>…共 6 处 |
| `gitlabInstanceType` | get/set | store.json, sync_config.json, sync_logs.json | src/app/core/setting/sync/gitlab-sync.tsx:48<br>src/lib/sync/git-platform-path-move.ts:117<br>src/lib/sync/gitlab.ts:56<br>…共 6 处 |
| `gitlabUsername` | get/set | store.json, onedrive_data_sync_recovery.json, sync_config.json, sync_logs.json | src/lib/sync/auto-data-sync-queue.ts:1408<br>src/lib/sync/gitlab.ts:190<br>src/lib/sync/gitlab.ts:538<br>…共 7 处 |
| `globalSearchFilter` | get/set | store.json | src/components/search-dialog.tsx:507<br>src/components/search-dialog.tsx:519 |
| `history` | set/get | browser.json | src/stores/browser.ts:60<br>src/stores/browser.ts:83 |
| `html2md` | get/set | store.json | src/stores/article.ts:2009<br>src/stores/article.ts:2015 |
| `ignoredVersion` | set/get | store.json | src/stores/update.ts:120<br>src/stores/update.ts:126<br>src/stores/update.ts:174 |
| `imageKitImageConfig` | get | store.json | src/lib/imageHosting/index.ts:78<br>src/lib/imageHosting/remote-services.ts:314 |
| `imageMethodModel` | set | store.json | src/stores/setting.ts:1118 |
| `initialSetupDismissed` | set | initial-setup.json, store.json | src/lib/initial-setup.ts:68 |
| `iosWorkspaceFolderAccess` | get/set | store.json | src/lib/sync/cloud-folder.ts:110<br>src/lib/sync/cloud-folder.ts:115<br>src/lib/sync/cloud-folder.ts:121<br>…共 6 处 |
| `iosWorkspaceFolderAccessHistory` | set | store.json | src/lib/sync/cloud-folder.ts:123<br>src/lib/sync/cloud-folder.ts:138<br>src/lib/sync/cloud-folder.ts:156 |
| `isRagEnabled` | get | store.json | src/lib/rag-agent-policy.ts:33<br>src/lib/wiki/settings.ts:41<br>src/stores/ragSettings.ts:78 |
| `jsdelivr` | get/set | store.json | src/lib/imageHosting/github.ts:146<br>src/stores/setting.ts:1249 |
| `lastDownloadedRagSnapshot` | set/get | store.json | src/lib/rag-sync.ts:239<br>src/lib/rag-sync.ts:284 |
| `lastOrganizeTemplateId` | get/set | store.json | src/app/core/main/mark/organize-notes.tsx:232<br>src/app/core/main/mark/organize-notes.tsx:248 |
| `lastRecordPage` | delete | store.json | src/app/not-found.tsx:20 |
| `lastRecordTagId` | get/set | store.json | src/stores/setting.ts:737<br>src/stores/setting.ts:740<br>src/stores/setting.ts:1926 |
| `lastRestoreTimes` | set | store.json | src/lib/sync/conflict-resolution.ts:390 |
| `lastSettingPage` | delete/set | store.json | src/app/not-found.tsx:19<br>src/stores/setting.ts:1347 |
| `lastSyncTimes` | set | store.json | src/lib/sync/conflict-resolution.ts:366 |
| `lastVectorProcessTime` | delete/set/get | store.json | src/app/core/setting/rag/settings.tsx:92<br>src/app/core/setting/rag/settings.tsx:110<br>src/lib/rag-sync.ts:238<br>…共 6 处 |
| `learnedContextWindows` | get/set | store.json | src/lib/ai/model-capacity.ts:82<br>src/lib/ai/model-capacity.ts:191<br>src/lib/ai/model-capacity.ts:197 |
| `leftSidebarTab` | set/get | store.json | src/stores/sidebar.ts:115<br>src/stores/sidebar.ts:205<br>src/stores/sidebar.ts:213<br>…共 4 处 |
| `leftSidebarVisible` | set/get | store.json | src/stores/sidebar.ts:114<br>src/stores/sidebar.ts:135<br>src/stores/sidebar.ts:210 |
| `localDataResetRequested` | set/delete | initial-setup.json, store.json | src/lib/initial-setup.ts:50<br>src/lib/initial-setup.ts:54 |
| `locale` | get | store.json | src/app/core/main/mark/organize-notes.tsx:662 |
| `logs` | get/set | store.json, sync_config.json, sync_logs.json | src/lib/sync/sync-manager.ts:746<br>src/lib/sync/sync-manager.ts:761<br>src/lib/sync/sync-manager.ts:773<br>…共 4 处 |
| `lskyImageConfig` | get | store.json | src/lib/imageHosting/index.ts:62<br>src/lib/imageHosting/remote-services.ts:107 |
| `mainImageHosting` | get/set | store.json | src/lib/imageHosting/index.ts:96<br>src/lib/imageHosting/index.ts:98<br>src/lib/imageHosting/index.ts:109<br>…共 8 处 |
| `mainStatusBarOrder` | get/set | store.json | src/app/core/main/status-bar-order.tsx:93<br>src/app/core/main/status-bar-order.tsx:124 |
| `managedBackupDirectory` | get/set | store.json | src/lib/backup/managed-backup.ts:52<br>src/lib/backup/managed-backup.ts:64 |
| `managedBackupLastError` | get/set | store.json | src/lib/backup/managed-backup.ts:56<br>src/lib/backup/managed-backup.ts:69<br>src/lib/backup/managed-backup.ts:80 |
| `managedBackupLastSuccessAt` | get/set | store.json | src/lib/backup/managed-backup.ts:55<br>src/lib/backup/managed-backup.ts:68<br>src/lib/backup/managed-backup.ts:78 |
| `managedBackupRetention` | get/set | store.json | src/lib/backup/managed-backup.ts:54<br>src/lib/backup/managed-backup.ts:66 |
| `managedBackupSchedule` | get/set | store.json | src/lib/backup/managed-backup.ts:53<br>src/lib/backup/managed-backup.ts:65 |
| `markDescModel` | set | store.json | src/stores/setting.ts:1084 |
| `mcp.selectedServerIds` | set/get | store.json | src/stores/mcp.ts:67<br>src/stores/mcp.ts:99<br>src/stores/mcp.ts:111<br>…共 6 处 |
| `mcp.servers` | set/get | store.json | src/stores/mcp.ts:47<br>src/stores/mcp.ts:57<br>src/stores/mcp.ts:66<br>…共 6 处 |
| `memorySyncInitialized` | get/set | store.json | src/db/memories.ts:250<br>src/db/memories.ts:252 |
| `newTabSectionVisibility` | get/set | store.json | src/app/core/main/editor/empty-state.tsx:206<br>src/app/core/main/editor/empty-state.tsx:227<br>src/app/core/main/editor/empty-state.tsx:237 |
| `note_locale` | get/set | store.json | src/stores/chat.ts:458<br>src/stores/chat.ts:464 |
| `noteGenDefaultModelsCache` | get/set | store.json | src/lib/ai/notegen-default-models-runtime.ts:160<br>src/lib/ai/notegen-default-models-runtime.ts:165 |
| `noteGenModelPolicyCache` | set/get | store.json | src/lib/ai/notegen-model-policy.ts:86<br>src/lib/ai/notegen-model-policy.ts:96 |
| `noteSidebarVisible` | set/get | store.json | src/stores/sidebar.ts:94<br>src/stores/sidebar.ts:94<br>src/stores/sidebar.ts:99 |
| `oneDriveAuthTokens` | delete/set/get | store.json, onedrive_pending_uploads.json | src/lib/sync/onedrive.ts:487<br>src/lib/sync/onedrive.ts:489<br>src/lib/sync/onedrive.ts:505<br>…共 5 处 |
| `openTabs` | set/get | store.json | src/components/error-recovery.tsx:118<br>src/components/error-recovery.tsx:172<br>src/stores/article.ts:840<br>…共 5 处 |
| `outlinePlacement` | get/set | store.json | src/stores/setting.ts:702<br>src/stores/setting.ts:705<br>src/stores/setting.ts:2022 |
| `outlinePosition` | get/set | store.json | src/stores/setting.ts:695<br>src/stores/setting.ts:698<br>src/stores/setting.ts:2028 |
| `pendingOneDriveConfig` | get/delete/set | store.json | src/app/mobile/setting/pages/sync/android-cloud-folder-sync.tsx:139<br>src/app/mobile/setting/pages/sync/android-cloud-folder-sync.tsx:272<br>src/app/mobile/setting/pages/sync/android-cloud-folder-sync.tsx:342<br>…共 4 处 |
| `pendingRecordAssetRemoteDeletions` | get/set | store.json | src/lib/sync/record-assets.ts:86<br>src/lib/sync/record-assets.ts:87<br>src/lib/sync/record-assets.ts:93<br>…共 4 处 |
| `picgo` | get/set | store.json | src/app/core/setting/imageHosting/picgo.tsx:34<br>src/app/core/setting/imageHosting/picgo.tsx:56<br>src/app/core/setting/imageHosting/picgo.tsx:67<br>…共 7 处 |
| `pin` | get/set | store.json | src/app/core/layout.tsx:222<br>src/app/core/layout.tsx:226<br>src/components/pin-toggle.tsx:20<br>…共 4 处 |
| `placeholderModel` | set | store.json | src/stores/setting.ts:1070 |
| `platformSwitchRecovery` | get/set/delete | store.json, onedrive_data_sync_recovery.json, sync_config.json, sync_logs.json, workspace_path_moves.json | src/app/core/main/file/use-file-deletion.ts:88<br>src/app/core/setting/general/config-file-actions.tsx:43<br>src/lib/managed-workspace.ts:79<br>…共 64 处 |
| `pluginStatusBarOrder` | get | store.json | src/app/core/main/status-bar-order.tsx:98 |
| `primaryBackupMethod` | get/set | store.json, onedrive_data_sync_recovery.json, sync_config.json, sync_logs.json | src/app/core/main/editor/markdown/sync/history-sheet.tsx:62<br>src/app/core/main/editor/markdown/sync/sync-button.tsx:276<br>src/app/core/main/file/file-tree-action-policy.ts:82<br>…共 72 处 |
| `primaryModel` | set/get | store.json | src/app/core/main/chat/model-selection.ts:99<br>src/components/initial-setup/model-step.tsx:71<br>src/lib/web-search/settings.ts:209<br>…共 7 处 |
| `promptList` | get/set | store.json | src/stores/prompt.ts:36<br>src/stores/prompt.ts:42<br>src/stores/prompt.ts:63 |
| `providerTemplatesCache` | get/set | store.json | src/lib/ai/provider-templates-runtime.ts:143<br>src/lib/ai/provider-templates-runtime.ts:189<br>src/lib/ai/provider-templates-runtime.ts:195 |
| `proxy` | set/get | store.json, workspace_path_moves.json | src/app/core/setting/general/advanced-settings.tsx:118<br>src/app/core/setting/general/advanced-settings.tsx:129<br>src/lib/ai/tauri-client.ts:308<br>…共 49 处 |
| `proxyCustomURL` | set/get | store.json | src/app/core/setting/general/advanced-settings.tsx:115<br>src/app/core/setting/general/advanced-settings.tsx:131 |
| `qiniuImageConfig` | get | store.json | src/lib/imageHosting/china-object-services.ts:79<br>src/lib/imageHosting/index.ts:82 |
| `ragAgentStrategy` | get/set | store.json | src/lib/rag-agent-policy.ts:37<br>src/stores/ragSettings.ts:80<br>src/stores/ragSettings.ts:197 |
| `ragAutomaticSearchEnabled` | get/set | store.json | src/lib/rag-agent-policy.ts:32<br>src/lib/wiki/settings.ts:40<br>src/stores/ragSettings.ts:77<br>…共 4 处 |
| `ragBm25Weight` | get | store.json | src/lib/rag.ts:914 |
| `ragChunkOverlap` | get/set | store.json | src/lib/bm25-sources.ts:56<br>src/lib/rag-sync.ts:194<br>src/lib/rag.ts:478<br>…共 6 处 |
| `ragChunkSize` | get/set | store.json | src/lib/bm25-sources.ts:56<br>src/lib/rag-sync.ts:193<br>src/lib/rag.ts:477<br>…共 5 处 |
| `ragEnabledSourceTypes` | get/set | store.json | src/lib/knowledge-settings.ts:21<br>src/stores/ragSettings.ts:90<br>src/stores/ragSettings.ts:204 |
| `ragEnableQueryExpansion` | get | store.json | src/lib/rag.ts:928 |
| `ragExcludedPaths` | get/set | store.json | src/lib/agent/tools/note-tools.ts:832<br>src/lib/bm25-sources.ts:56<br>src/lib/knowledge-search.ts:207<br>…共 8 处 |
| `ragFuzzyWeight` | get | store.json | src/lib/rag.ts:912 |
| `ragGlobalSemanticSearchEnabled` | get/set | store.json | src/components/search-dialog.tsx:326<br>src/lib/knowledge-settings.ts:23<br>src/lib/wiki/settings.ts:46<br>…共 8 处 |
| `ragIndexNeedsRebuild` | get/set | store.json | src/stores/ragSettings.ts:93<br>src/stores/ragSettings.ts:151<br>src/stores/ragSettings.ts:178<br>…共 5 处 |
| `ragKnowledgeIndexPaused` | get/set | store.json | src/lib/knowledge-settings.ts:27<br>src/lib/rag.ts:667<br>src/stores/ragSettings.ts:92<br>…共 4 处 |
| `ragMaxQueryVariations` | get | store.json | src/lib/rag.ts:929 |
| `ragRerankThreshold` | get/set | store.json | src/lib/rag.ts:909<br>src/stores/ragSettings.ts:88<br>src/stores/ragSettings.ts:171<br>…共 4 处 |
| `ragResultCount` | get/set | store.json | src/lib/knowledge-search.ts:204<br>src/lib/knowledge-search.ts:470<br>src/lib/rag.ts:907<br>…共 6 处 |
| `ragSimilarityThreshold` | get/set | store.json | src/lib/knowledge-search.ts:205<br>src/lib/rag.ts:908<br>src/stores/ragSettings.ts:87<br>…共 5 处 |
| `ragStructuredKnowledgeConsent` | set/get | store.json | src/app/core/setting/rag/settings.tsx:103<br>src/lib/knowledge-index.ts:40<br>src/lib/knowledge-index.ts:231<br>…共 5 处 |
| `ragVectorWeight` | get | store.json | src/lib/rag.ts:913 |
| `ragWindowSize` | get | store.json | src/lib/rag.ts:1028 |
| `recommendedSkillsCache` | get/set | store.json | src/lib/skills/recommendations.ts:102<br>src/lib/skills/recommendations.ts:117 |
| `recordCompletionBehavior` | get/set | store.json | src/stores/setting.ts:744<br>src/stores/setting.ts:747<br>src/stores/setting.ts:1935 |
| `recordFilters` | set/get | store.json | src/stores/mark.ts:69<br>src/stores/mark.ts:424 |
| `recordFilterTags` | get/set | store.json | src/stores/mark.ts:396<br>src/stores/mark.ts:410 |
| `recordSaveTargetMode` | get/set | store.json | src/stores/setting.ts:723<br>src/stores/setting.ts:726<br>src/stores/setting.ts:1908 |
| `recordSortMode` | get/set | store.json | src/stores/setting.ts:716<br>src/stores/setting.ts:719<br>src/stores/setting.ts:1899 |
| `recordTextSize` | set | store.json | src/stores/setting.ts:1732 |
| `recordToolbarConfig` | set | store.json | src/stores/setting.ts:1881 |
| `recordViewMode` | get/set | store.json | src/stores/setting.ts:709<br>src/stores/setting.ts:712<br>src/stores/setting.ts:1890 |
| `rememberUntil` | get/set | app-lock.json | src/lib/app-lock.ts:38<br>src/lib/app-lock.ts:44<br>src/lib/app-lock.ts:45<br>…共 7 处 |
| `remoteSkills.searchCache` | set | store.json | src/lib/skills/remote.ts:114 |
| `rerankingModel` | get/set | store.json | src/app/core/setting/rag/model-setting.tsx:22<br>src/lib/ai/embedding.ts:88<br>src/stores/setting.ts:1111 |
| `rightSidebarVisible` | set/get | store.json | src/stores/sidebar.ts:196<br>src/stores/sidebar.ts:212 |
| `s3Config` | get/set | store.json | src/app/core/setting/imageHosting/s3.tsx:77<br>src/lib/imageHosting/index.ts:53<br>src/lib/imageHosting/s3.ts:258<br>…共 5 处 |
| `s3SyncConfig` | get/set | store.json, onedrive_data_sync_recovery.json, sync_config.json, sync_logs.json, workspace_path_moves.json | src/app/core/main/editor/markdown/sync/sync-button.tsx:370<br>src/app/core/main/file/file-tree-action-policy.ts:92<br>src/app/core/main/file/folder-item/delete-folder-utils.ts:321<br>…共 43 处 |
| `searchEngine` | set/get | browser.json | src/stores/browser.ts:62<br>src/stores/browser.ts:85 |
| `selfHostedConnectionReviewProfileId` | get/set/delete | store.json, self-hosted-sync-ui.json | src/app/core/setting/sync/self-hosted-sync.tsx:245<br>src/app/core/setting/sync/self-hosted-sync.tsx:1022<br>src/hooks/use-self-hosted-sync-status.ts:43<br>…共 15 处 |
| `selfHostedDeferredSetupProfileId` | set/get | store.json | src/app/core/setting/sync/self-hosted-sync.tsx:174<br>src/app/core/setting/sync/self-hosted-sync.tsx:272 |
| `selfHostedDeferredWorkspacePaths` | get/set | store.json | src/lib/self-hosted-sync/workspaces.ts:462<br>src/lib/self-hosted-sync/workspaces.ts:464 |
| `selfHostedDeviceId` | get/set | store.json | src/lib/self-hosted-sync/profile.ts:844<br>src/lib/self-hosted-sync/profile.ts:849<br>src/lib/self-hosted-sync/profile.ts:865<br>…共 4 处 |
| `selfHostedExperimentalAcknowledged` | get/set | store.json | src/app/core/setting/sync/self-hosted-sync.tsx:233<br>src/app/core/setting/sync/self-hosted-sync.tsx:591 |
| `selfHostedExperimentalNoticeDismissed` | get/set | store.json | src/app/core/setting/sync/self-hosted-sync.tsx:234<br>src/app/core/setting/sync/self-hosted-sync.tsx:602 |
| `selfHostedServerUrlDraft` | get | store.json | src/app/core/setting/sync/self-hosted-sync.tsx:271 |
| `selfHostedServiceSource` | get | store.json | src/app/core/setting/sync/self-hosted-sync.tsx:271 |
| `shortcuts` | get/set | store.json | src/stores/shortcut.ts:68<br>src/stores/shortcut.ts:100<br>src/stores/shortcut.ts:132<br>…共 4 处 |
| `showAssetsFolders` | get/set | store.json | src/stores/article.ts:2087<br>src/stores/article.ts:2093 |
| `showCloudFiles` | get/set | store.json | src/stores/article.ts:2021<br>src/stores/article.ts:2082 |
| `showEditorStats` | set | store.json | src/stores/setting.ts:1943 |
| `showEditorUndoRedo` | set | store.json | src/stores/setting.ts:1953 |
| `showKnowledgeBaseStatus` | get/set | store.json | src/stores/article.ts:2109<br>src/stores/article.ts:2115 |
| `showMobileEditorToolbar` | set | store.json | src/stores/setting.ts:1977 |
| `showSourceLineNumbers` | set | store.json | src/stores/setting.ts:1961 |
| `skills.autoMatch` | get/set | store.json | src/stores/skills.ts:85<br>src/stores/skills.ts:115<br>src/stores/skills.ts:137 |
| `skills.enabled` | get/set | store.json | src/stores/skills.ts:84<br>src/stores/skills.ts:114<br>src/stores/skills.ts:129 |
| `skills.enabledSkills` | set | store.json | src/stores/skills.ts:180 |
| `smms` | get/set | store.json | src/app/core/setting/imageHosting/smms.tsx:37<br>src/app/core/setting/imageHosting/smms.tsx:60<br>src/app/core/setting/imageHosting/smms.tsx:71<br>…共 6 处 |
| `sortDirection` | get/set | store.json | src/stores/article.ts:1270<br>src/stores/article.ts:1324 |
| `sortType` | get/set | store.json | src/stores/article.ts:1269<br>src/stores/article.ts:1310 |
| `speechToTextMode` | get/set | store.json | src/stores/setting.ts:876<br>src/stores/setting.ts:1172 |
| `state` | get/set | initial-setup.json, store.json | src/lib/initial-setup.ts:45<br>src/lib/initial-setup.ts:72 |
| `sttModel` | set | store.json | src/stores/setting.ts:1132 |
| `syncedFileShas` | set/get | store.json | src/app/core/main/file/use-file-deletion.ts:254<br>src/lib/sync/auto-sync.ts:102<br>src/lib/sync/path-move-metadata.ts:218<br>…共 5 处 |
| `syncStaticAssets` | get/set | store.json | src/stores/article.ts:2098<br>src/stores/article.ts:2104 |
| `systemPrompt` | get | store.json | src/lib/ai/utils.ts:49<br>src/stores/setting.ts:926 |
| `systemProxy` | set/get | store.json | src/app/core/setting/general/advanced-settings.tsx:119<br>src/app/core/setting/general/advanced-settings.tsx:130<br>src/lib/ai/tauri-client.ts:309 |
| `templateList` | get/set | store.json | src/app/core/main/mark/organize-notes.tsx:229<br>src/stores/setting.ts:1215 |
| `textToSpeechMode` | get/set | store.json | src/stores/setting.ts:872<br>src/stores/setting.ts:1140 |
| `tokenUsage` | get/set | sponsored-model-usage.json | src/lib/ai/sponsored-model-limits.ts:55<br>src/lib/ai/sponsored-model-limits.ts:105<br>src/lib/ai/sponsored-model-limits.ts:106 |
| `uiScale` | set | store.json | src/stores/setting.ts:1702 |
| `upyunImageConfig` | get | store.json | src/lib/imageHosting/china-object-services.ts:150<br>src/lib/imageHosting/index.ts:86 |
| `useImageRepo` | get/set | store.json | src/lib/imageHosting/index.ts:94<br>src/lib/imageHosting/index.ts:108<br>src/stores/setting.ts:815<br>…共 4 处 |
| `username` | get | store.json | src/lib/sync/conflict-resolution.ts:44 |
| `vectorAutoCalcDisabled` | get/set | store.json | src/app/core/main/file/vector-knowledge-menu.tsx:32<br>src/app/core/main/file/vector-knowledge-menu.tsx:93<br>src/app/core/main/file/vector-knowledge-menu.tsx:106<br>…共 4 处 |
| `vectorExcludedFiles` | get/set | store.json | src/app/core/main/file/vector-knowledge-menu.tsx:33<br>src/app/core/main/file/vector-knowledge-menu.tsx:112<br>src/app/core/main/file/vector-knowledge-menu.tsx:129<br>…共 6 处 |
| `webdavImageConfig` | get | store.json | src/lib/imageHosting/index.ts:66<br>src/lib/imageHosting/remote-services.ts:159 |
| `webdavSyncConfig` | get/set | store.json, onedrive_data_sync_recovery.json, sync_config.json, sync_logs.json, workspace_path_moves.json | src/app/core/main/file/file-tree-action-policy.ts:100<br>src/app/core/main/file/folder-item/delete-folder-utils.ts:346<br>src/app/core/setting/sync/webdav-sync.tsx:37<br>…共 42 处 |
| `webSearch.apiKey` | get | store.json | src/lib/web-search/settings.ts:158 |
| `webSearch.apiKeys` | set/get | store.json | src/lib/web-search/settings.ts:132<br>src/lib/web-search/settings.ts:157 |
| `webSearch.basicEnabled` | set/get | store.json | src/lib/web-search/settings.ts:130<br>src/lib/web-search/settings.ts:155 |
| `webSearch.enabled` | set/get | store.json | src/lib/web-search/settings.ts:124<br>src/lib/web-search/settings.ts:152 |
| `webSearch.nativeEnabled` | set/get | store.json | src/lib/web-search/settings.ts:128<br>src/lib/web-search/settings.ts:153 |
| `webSearch.provider` | set/get | store.json | src/lib/web-search/settings.ts:131<br>src/lib/web-search/settings.ts:156 |
| `webSearch.providerOrder` | set/get | store.json | src/lib/web-search/settings.ts:133<br>src/lib/web-search/settings.ts:159 |
| `webSearch.thirdPartyEnabled` | set/get | store.json | src/lib/web-search/settings.ts:129<br>src/lib/web-search/settings.ts:154 |
| `wikiDefaultEnabled` | get/set | store.json | src/lib/wiki/settings.ts:34<br>src/lib/wiki/settings.ts:43<br>src/lib/wiki/settings.ts:62<br>…共 4 处 |
| `wikiDeviceId` | get/set | store.json | src/lib/wiki/context.ts:76<br>src/lib/wiki/context.ts:82 |
| `wikiGeneratedNotes` | set | store.json | src/lib/wiki/migration.ts:31<br>src/lib/wiki/settings.ts:173<br>src/lib/wiki/settings.ts:315 |
| `wikiLastContextsByWorkspace` | set | store.json | src/lib/wiki/migration.ts:45 |
| `wikiModel` | get | store.json | src/lib/wiki/settings.ts:14 |
| `wikiPreferencesInitialized` | get/set | store.json | src/lib/wiki/settings.ts:32<br>src/lib/wiki/settings.ts:49 |
| `wikiSemanticSearchEnabled` | get/set | store.json | src/lib/knowledge-settings.ts:25<br>src/lib/rag.ts:79<br>src/lib/wiki/settings.ts:33<br>…共 8 处 |
| `wikiSettingsByContext` | set | store.json | src/lib/wiki/migration.ts:28<br>src/lib/wiki/settings.ts:19<br>src/lib/wiki/settings.ts:105 |
| `wikiWorkspaceModelsInitialized` | get/set | store.json | src/lib/wiki/settings.ts:13<br>src/lib/wiki/settings.ts:23 |
| `workspaceHistory` | set | store.json | src/stores/setting.ts:1436<br>src/stores/setting.ts:1443<br>src/stores/setting.ts:1449 |
| `workspacePath` | get/set | store.json, onedrive_data_sync_recovery.json, workspace_path_moves.json | src/app/core/setting/backup/backup-settings.tsx:175<br>src/lib/backup/managed-backup.ts:101<br>src/lib/managed-workspace.ts:68<br>…共 18 处 |
| `workspaceSyncRepos` | set/get | store.json | src/lib/managed-workspace.ts:77<br>src/lib/sync/workspace-repos.ts:38<br>src/lib/sync/workspace-repos.ts:65<br>…共 5 处 |

## 3. 浏览器存储（localStorage / sessionStorage / indexedDB / cookie）

| API | 操作 | 键 | 位置 | 代码行 |
|---|---|---|---|---|
| localStorage | getItem | `canvas-custom-components` | src/app/core/main/canvas/canvas-editor.tsx:532 | `const saved = JSON.parse(localStorage.getItem(CUSTOM_COMPONENTS_KEY) \|\| '[]')` |
| localStorage | setItem | `canvas-custom-components` | src/app/core/main/canvas/canvas-editor.tsx:1606 | `localStorage.setItem(CUSTOM_COMPONENTS_KEY, JSON.stringify(next))` |
| localStorage | setItem | `canvas-custom-components` | src/app/core/main/canvas/canvas-editor.tsx:1614 | `localStorage.setItem(CUSTOM_COMPONENTS_KEY, JSON.stringify(next))` |
| localStorage | getItem | `notegen-record-tag-layout` | src/app/core/main/mark/tag-manage.tsx:57 | `const saved = JSON.parse(localStorage.getItem('notegen-record-tag-layout') \|\| 'null') as Layout \| null` |
| localStorage | setItem | `notegen-record-tag-layout` | src/app/core/main/mark/tag-manage.tsx:334 | `localStorage.setItem('notegen-record-tag-layout', JSON.stringify(layout))` |
| localStorage | setItem | `notegen-record-tag-layout` | src/app/core/main/mark/tag-manage.tsx:355 | `localStorage.setItem('notegen-record-tag-layout', JSON.stringify(layout))` |
| localStorage | setItem | `react-resizable-panels:main-layout:${layoutKey}` | src/app/core/main/page.tsx:26 | `localStorage.setItem(`react-resizable-panels:main-layout:${layoutKey}`, JSON.stringify(sizes))` |
| localStorage | getItem | `<dynamic storageKey>` | src/app/core/main/page.tsx:31 | `const layout = localStorage.getItem(storageKey);` |
| localStorage | removeItem | `<dynamic storageKey>` | src/app/core/main/page.tsx:43 | `localStorage.removeItem(storageKey);` |
| sessionStorage | getItem | `mobile-me-restore-open` | src/app/mobile/components/mobile-me-sheet.tsx:145 | `if (window.sessionStorage.getItem(MOBILE_ME_RESTORE_OPEN_KEY) !== "true") {` |
| sessionStorage | getItem | `mobile-me-restore-open-instant` | src/app/mobile/components/mobile-me-sheet.tsx:150 | `window.sessionStorage.getItem(MOBILE_ME_RESTORE_INSTANT_KEY) === "true"` |
| sessionStorage | removeItem | `mobile-me-restore-open` | src/app/mobile/components/mobile-me-sheet.tsx:152 | `window.sessionStorage.removeItem(MOBILE_ME_RESTORE_OPEN_KEY)` |
| sessionStorage | removeItem | `mobile-me-restore-open-instant` | src/app/mobile/components/mobile-me-sheet.tsx:153 | `window.sessionStorage.removeItem(MOBILE_ME_RESTORE_INSTANT_KEY)` |
| sessionStorage | removeItem | `mobile-me-return-url` | src/app/mobile/components/mobile-me-sheet.tsx:154 | `window.sessionStorage.removeItem('mobile-me-return-url')` |
| sessionStorage | setItem | `mobile-me-return-url` | src/app/mobile/components/mobile-me-sheet.tsx:204 | `window.sessionStorage.setItem('mobile-me-return-url', window.location.pathname + window.location.search)` |
| sessionStorage | setItem | `mobile-me-restore-open` | src/app/mobile/components/mobile-me-sheet.tsx:205 | `window.sessionStorage.setItem(MOBILE_ME_RESTORE_OPEN_KEY, 'true')` |
| sessionStorage | getItem | `mobile-me-scroll-top` | src/app/mobile/setting/components/mobile-me-page.tsx:400 | `const savedScrollTop = window.sessionStorage.getItem(MOBILE_ME_SCROLL_KEY)` |
| sessionStorage | setItem | `mobile-me-scroll-top` | src/app/mobile/setting/components/mobile-me-page.tsx:505 | `window.sessionStorage.setItem(MOBILE_ME_SCROLL_KEY, String(event.currentTarget.scrollTop))` |
| sessionStorage | setItem | `mobile-me-scroll-top` | src/app/mobile/setting/components/setting-tab.tsx:104 | `window.sessionStorage.setItem(MOBILE_ME_SCROLL_KEY, String(mePage.scrollTop))` |
| sessionStorage | setItem | `mobile-me-restore-open` | src/app/mobile/setting/components/setting-tab.tsx:107 | `window.sessionStorage.setItem('mobile-me-restore-open', 'true')` |
| sessionStorage | getItem | `mobile-me-return-url` | src/app/mobile/setting/pages/layout.tsx:28 | `const returnUrl = window.sessionStorage.getItem('mobile-me-return-url')` |
| sessionStorage | getItem | `mobile-me-restore-open` | src/app/mobile/setting/pages/layout.tsx:29 | `const restoreSheet = window.sessionStorage.getItem('mobile-me-restore-open') === 'true'` |
| sessionStorage | setItem | `mobile-me-restore-open-instant` | src/app/mobile/setting/pages/layout.tsx:31 | `window.sessionStorage.setItem('mobile-me-restore-open-instant', 'true')` |
| localStorage | setItem | `quick-record-draft` | src/app/quick-record/page.tsx:41 | `localStorage.setItem(DRAFT_KEY, JSON.stringify({` |
| localStorage | getItem | `quick-record-draft` | src/app/quick-record/page.tsx:100 | `const draft = JSON.parse(localStorage.getItem(DRAFT_KEY) \|\| 'null')` |
| localStorage | removeItem | `<dynamic key>` | src/components/error-recovery.tsx:227 | `window.localStorage.removeItem(key)` |
| localStorage | length | `` | src/components/error-recovery.tsx:229 | `for (let index = window.localStorage.length - 1; index >= 0; index -= 1) {` |
| localStorage | key | `<dynamic index>` | src/components/error-recovery.tsx:230 | `const key = window.localStorage.key(index)` |
| localStorage | removeItem | `<dynamic key>` | src/components/error-recovery.tsx:232 | `window.localStorage.removeItem(key)` |
| localStorage | getItem | `app-language` | src/components/providers/NextIntlProvider.tsx:26 | `const savedLocale = normalizeLocale(localStorage.getItem(LANGUAGE_STORAGE_KEY))` |
| cookie | set | `` | src/components/ui/sidebar.tsx:85 | `document.cookie = `${SIDEBAR_COOKIE_NAME}=${openState}; path=/; max-age=${SIDEBAR_COOKIE_MAX_AGE}`` |
| localStorage | getItem | `app-language` | src/hooks/useI18n.ts:15 | `const refresh = () => setCurrentLocale(normalizeLocale(localStorage.getItem(LANGUAGE_STORAGE_KEY)));` |
| localStorage | setItem | `app-language` | src/hooks/useI18n.ts:24 | `localStorage.setItem(LANGUAGE_STORAGE_KEY, nextLocale);` |
| localStorage | getItem | `notegen.agent.debug` | src/lib/agent/debug-log.ts:27 | `const setting = window.localStorage?.getItem('notegen.agent.debug')` |
| localStorage | getItem | `app-language` | src/lib/ai/utils.ts:266 | `locale = normalizeLocale(typeof window === 'undefined' ? null : localStorage.getItem(LANGUAGE_STORAGE_KEY))` |
| localStorage | getItem | `notegen:code-block-renderers` | src/lib/plugins/code-block-renderers.ts:22 | `const raw = localStorage.getItem(PREFERENCE_KEY) ?? '{}'` |
| localStorage | setItem | `notegen:code-block-renderers` | src/lib/plugins/code-block-renderers.ts:44 | `try { localStorage.setItem(PREFERENCE_KEY, JSON.stringify(bounded)) } catch { /* In-memory fallback. */ }` |
| localStorage | getItem | `plugin-theme` | src/lib/plugins/resources.ts:18 | `usePluginResources.setState({ selectedTheme: localStorage.getItem(THEME_KEY) ?? '' })` |
| localStorage | setItem | `plugin-theme` | src/lib/plugins/resources.ts:44 | `localStorage.setItem(THEME_KEY, key)` |
| localStorage | getItem | `plugin-theme` | src/lib/plugins/resources.ts:64 | `selectedTheme: localStorage.getItem(THEME_KEY) ?? '',` |
| localStorage | getItem | `<dynamic key>` | src/lib/self-hosted-sync/login-history.ts:16 | `const raw = localStorage.getItem(key)` |
| localStorage | setItem | `<dynamic key>` | src/lib/self-hosted-sync/login-history.ts:54 | `localStorage.setItem(key, JSON.stringify([` |
| localStorage | getItem | `canvas-manager-view-mode` | src/stores/setting.ts:774 | `? window.localStorage.getItem('canvas-manager-view-mode')` |
| localStorage | getItem | `canvas-manager-sort-mode` | src/stores/setting.ts:786 | `? window.localStorage.getItem('canvas-manager-sort-mode')` |
| localStorage | getItem | `leftSidebarVisible` | src/stores/sidebar.ts:55 | `const leftState = localStorage.getItem('leftSidebarVisible')` |
| localStorage | getItem | `centerPanelVisible` | src/stores/sidebar.ts:56 | `const centerState = localStorage.getItem('centerPanelVisible')` |
| localStorage | getItem | `rightSidebarVisible` | src/stores/sidebar.ts:57 | `const rightState = localStorage.getItem('rightSidebarVisible')` |
| localStorage | getItem | `leftSidebarTab` | src/stores/sidebar.ts:58 | `const leftTab = localStorage.getItem('leftSidebarTab')` |
| localStorage | setItem | `leftSidebarTab` | src/stores/sidebar.ts:61 | `localStorage.setItem('leftSidebarTab', normalizedLeftTab)` |
| localStorage | setItem | `leftSidebarVisible` | src/stores/sidebar.ts:111 | `localStorage.setItem('leftSidebarVisible', 'true')` |
| localStorage | setItem | `leftSidebarTab` | src/stores/sidebar.ts:112 | `localStorage.setItem('leftSidebarTab', leftSidebarTab)` |
| localStorage | setItem | `leftSidebarVisible` | src/stores/sidebar.ts:133 | `localStorage.setItem('leftSidebarVisible', String(newState))` |
| localStorage | setItem | `centerPanelVisible` | src/stores/sidebar.ts:145 | `localStorage.setItem('centerPanelVisible', 'true')` |
| localStorage | setItem | `centerPanelVisible` | src/stores/sidebar.ts:169 | `localStorage.setItem('centerPanelVisible', String(newState))` |
| localStorage | setItem | `rightSidebarVisible` | src/stores/sidebar.ts:194 | `localStorage.setItem('rightSidebarVisible', String(newState))` |
| localStorage | setItem | `leftSidebarTab` | src/stores/sidebar.ts:203 | `localStorage.setItem('leftSidebarTab', normalizedTab)` |
| localStorage | setItem | `leftSidebarVisible` | src/stores/sidebar.ts:217 | `localStorage.setItem('leftSidebarVisible', String(leftState))` |
| localStorage | setItem | `centerPanelVisible` | src/stores/sidebar.ts:221 | `localStorage.setItem('centerPanelVisible', String(centerState))` |
| localStorage | setItem | `rightSidebarVisible` | src/stores/sidebar.ts:225 | `localStorage.setItem('rightSidebarVisible', String(rightState))` |
| localStorage | setItem | `leftSidebarTab` | src/stores/sidebar.ts:230 | `localStorage.setItem('leftSidebarTab', leftTab)` |
