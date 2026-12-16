# 原生桥接命令白名单草案（由 tools/audit/gen-whitelist.mjs 生成）

前端用到的自定义 invoke 命令共 156 个。阶段统计：NO=64，P1=23，P2=25，P3=44。
阶段：P1 首版必须；P2 应该有；P3 可延后；NO 不做（桌面专属/无对应）；P? 未分类。
**不在本表**：plugin_* 约 28 个插件宿主命令（plugins.rs）由前端用拼接名调用，静态扫描抓不到；它们属 P3（见 docs/audit/rust-modules.md §5）。官方 Tauri 插件命令（plugin:fs|* 等）另表，见 ARCHITECTURE.md 条目 9。
"移动入口注册"= 在 upstream/src-tauri/src/lib.rs 的 generate_handler 里且没有被 `not(any(android,ios))` 排除（启发式）。

| 命令 | 分类 | 阶段 | 访问类别 | lib.rs(移动入口) | main.rs(桌面) | 前端使用文件数 | 说明 |
|---|---|---|---|---|---|---|---|
| `begin_desktop_screenshot` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `browser_close` | desktop-only | NO | sys | 否 | 是 | 2 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `browser_create` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `browser_get_content` | desktop-only | NO | sys | 否 | 是 | 2 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `browser_get_url` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `browser_history` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `browser_history_state` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `browser_navigate` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `browser_set_bounds` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `browser_set_theme` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `browser_set_visible` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `browser_snapshot` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `cancel_desktop_screenshot` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `cancel_mcp_runtime_install` | desktop-only | NO | sys | 是 | 是 | 1 | 子进程/终端/脚本运行，鸿蒙无通用子进程（官方文档只有应用自带 Native 子进程，见 capi-nativechildprocess-development-guideline） |
| `cancel_skill_script` | desktop-only | NO | sys | 被 cfg 排除 | 是 | 1 | 子进程/终端/脚本运行，鸿蒙无通用子进程（官方文档只有应用自带 Native 子进程，见 capi-nativechildprocess-development-guideline） |
| `cleanup_screenshot_cache` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `close_developer_tools` | desktop-only | NO | ui | 被 cfg 排除 | 是 | 1 | 托盘/快速记录窗/更新器/开发者工具/深链安装 |
| `complete_desktop_screenshot` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `drain_desktop_screenshot_results` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `drain_pending_plugin_install_requests` | desktop-only | NO | ui | 否 | 是 | 1 | 托盘/快速记录窗/更新器/开发者工具/深链安装 |
| `fail_desktop_screenshot` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `fail_pinned_screenshot_record` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `get_desktop_screenshot` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `get_desktop_update_target` | desktop-only | NO | ui | 否 | 是 | 1 | 托盘/快速记录窗/更新器/开发者工具/深链安装 |
| `get_local_mcp_status` | desktop-only | NO | net | 否 | 是 | 1 | 本机 HTTP 服务（供外部客户端连入） |
| `get_or_create_local_mcp_connection` | desktop-only | NO | net | 否 | 是 | 1 | 本机 HTTP 服务（供外部客户端连入） |
| `get_pinned_screenshot` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `get_web_clipper_status` | desktop-only | NO | net | 否 | 是 | 1 | 本机 HTTP 服务（供外部客户端连入） |
| `hide_quick_record_window` | desktop-only | NO | ui | 否 | 是 | 1 | 托盘/快速记录窗/更新器/开发者工具/深链安装 |
| `inspect_mcp_runtime` | desktop-only | NO | sys | 是 | 是 | 1 | 子进程/终端/脚本运行，鸿蒙无通用子进程（官方文档只有应用自带 Native 子进程，见 capi-nativechildprocess-development-guideline） |
| `inspect_skill_environment` | desktop-only | NO | sys | 被 cfg 排除 | 是 | 1 | 子进程/终端/脚本运行，鸿蒙无通用子进程（官方文档只有应用自带 Native 子进程，见 capi-nativechildprocess-development-guideline） |
| `inspect_skill_python` | desktop-only | NO | sys | 被 cfg 排除 | 是 | 1 | 子进程/终端/脚本运行，鸿蒙无通用子进程（官方文档只有应用自带 Native 子进程，见 capi-nativechildprocess-development-guideline） |
| `install_mcp_runtime` | desktop-only | NO | sys | 是 | 是 | 1 | 子进程/终端/脚本运行，鸿蒙无通用子进程（官方文档只有应用自带 Native 子进程，见 capi-nativechildprocess-development-guideline） |
| `is_developer_tools_open` | desktop-only | NO | ui | 被 cfg 排除 | 是 | 1 | 托盘/快速记录窗/更新器/开发者工具/深链安装 |
| `open_developer_tools` | desktop-only | NO | ui | 被 cfg 排除 | 是 | 1 | 托盘/快速记录窗/更新器/开发者工具/深链安装 |
| `pin_screenshot` | desktop-only | NO | sys | 否 | 是 | 2 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `plugin_terminal_close` | desktop-only | NO | sys | 被 cfg 排除 | 是 | 1 | 子进程/终端/脚本运行，鸿蒙无通用子进程（官方文档只有应用自带 Native 子进程，见 capi-nativechildprocess-development-guideline） |
| `plugin_terminal_open` | desktop-only | NO | sys | 被 cfg 排除 | 是 | 1 | 子进程/终端/脚本运行，鸿蒙无通用子进程（官方文档只有应用自带 Native 子进程，见 capi-nativechildprocess-development-guideline） |
| `plugin_terminal_resize` | desktop-only | NO | sys | 被 cfg 排除 | 是 | 1 | 子进程/终端/脚本运行，鸿蒙无通用子进程（官方文档只有应用自带 Native 子进程，见 capi-nativechildprocess-development-guideline） |
| `plugin_terminal_write` | desktop-only | NO | sys | 被 cfg 排除 | 是 | 1 | 子进程/终端/脚本运行，鸿蒙无通用子进程（官方文档只有应用自带 Native 子进程，见 capi-nativechildprocess-development-guideline） |
| `read_pinned_screenshot` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `ready_desktop_screenshot` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `ready_pinned_screenshot` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `remember_quick_record_foreground` | desktop-only | NO | ui | 否 | 是 | 1 | 托盘/快速记录窗/更新器/开发者工具/深链安装 |
| `remove_desktop_screenshot_result` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `reset_local_mcp_access_token` | desktop-only | NO | net | 否 | 是 | 1 | 本机 HTTP 服务（供外部客户端连入） |
| `resolve_local_mcp_request` | desktop-only | NO | net | 否 | 是 | 1 | 本机 HTTP 服务（供外部客户端连入） |
| `resolve_web_clipper_request` | desktop-only | NO | net | 否 | 是 | 1 | 本机 HTTP 服务（供外部客户端连入） |
| `save_pinned_screenshot` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `screenshot` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `send_mcp_message` | desktop-only | NO | sys | 是 | 是 | 1 | 子进程/终端/脚本运行，鸿蒙无通用子进程（官方文档只有应用自带 Native 子进程，见 capi-nativechildprocess-development-guideline） |
| `send_mcp_notification` | desktop-only | NO | sys | 是 | 是 | 1 | 子进程/终端/脚本运行，鸿蒙无通用子进程（官方文档只有应用自带 Native 子进程，见 capi-nativechildprocess-development-guideline） |
| `set_desktop_screenshot_dialog_mode` | desktop-only | NO | sys | 否 | 是 | 1 | 桌面截图/内嵌浏览器，上游移动入口不注册 |
| `set_local_mcp_enabled` | desktop-only | NO | net | 否 | 是 | 1 | 本机 HTTP 服务（供外部客户端连入） |
| `set_local_mcp_host` | desktop-only | NO | net | 否 | 是 | 1 | 本机 HTTP 服务（供外部客户端连入） |
| `set_local_mcp_port` | desktop-only | NO | net | 否 | 是 | 1 | 本机 HTTP 服务（供外部客户端连入） |
| `set_local_mcp_ready` | desktop-only | NO | net | 否 | 是 | 1 | 本机 HTTP 服务（供外部客户端连入） |
| `set_web_clipper_enabled` | desktop-only | NO | net | 否 | 是 | 1 | 本机 HTTP 服务（供外部客户端连入） |
| `set_web_clipper_ready` | desktop-only | NO | net | 否 | 是 | 1 | 本机 HTTP 服务（供外部客户端连入） |
| `start_mcp_stdio_server` | desktop-only | NO | sys | 是 | 是 | 1 | 子进程/终端/脚本运行，鸿蒙无通用子进程（官方文档只有应用自带 Native 子进程，见 capi-nativechildprocess-development-guideline） |
| `stop_mcp_server` | desktop-only | NO | sys | 是 | 是 | 1 | 子进程/终端/脚本运行，鸿蒙无通用子进程（官方文档只有应用自带 Native 子进程，见 capi-nativechildprocess-development-guideline） |
| `update_tray_record_toolbar_config` | desktop-only | NO | ui | 否 | 是 | 1 | 托盘/快速记录窗/更新器/开发者工具/深链安装 |
| `microsoft_oauth_request` | net-misc | NO | net | 是 | 否 | 1 | OAuth 回调需另设计；统计上报指向上游服务器，不带入本项目 |
| `track_analytics_event` | net-misc | NO | net | 是 | 是 | 1 | OAuth 回调需另设计；统计上报指向上游服务器，不带入本项目 |
| `read_vector_documents` | core-compute | P1 | db | 是 | 是 | 1 | 检索：Rust 核心实现，读写 note.db/bm25.db |
| `replace_bm25_source` | core-compute | P1 | db | 是 | 是 | 1 | 检索：Rust 核心实现，读写 note.db/bm25.db |
| `search_article_fuzzy` | core-compute | P1 | db | 是 | 是 | 1 | 检索：Rust 核心实现，读写 note.db/bm25.db |
| `search_vector_documents` | core-compute | P1 | db | 是 | 是 | 1 | 检索：Rust 核心实现，读写 note.db/bm25.db |
| `write_vector_documents` | core-compute | P1 | db | 是 | 是 | 1 | 检索：Rust 核心实现，读写 note.db/bm25.db |
| `create_managed_backup` | core-db | P1 | db | 是 | 是 | 1 | 数据库事务/备份/还原：Rust 核心实现 |
| `delete_local_database` | core-db | P1 | db | 是 | 是 | 1 | 数据库事务/备份/还原：Rust 核心实现 |
| `execute_record_transaction` | core-db | P1 | db | 是 | 是 | 1 | 数据库事务/备份/还原：Rust 核心实现 |
| `export_app_data` | core-db | P1 | db | 是 | 是 | 1 | 数据库事务/备份/还原：Rust 核心实现 |
| `list_managed_backups` | core-db | P1 | db | 是 | 是 | 1 | 数据库事务/备份/还原：Rust 核心实现 |
| `restore_managed_backup` | core-db | P1 | db | 是 | 是 | 1 | 数据库事务/备份/还原：Rust 核心实现 |
| `list_system_fonts` | host-sys | P1 | sys | 是 | 是 | 1 | 系统信息/系统栏/打印/外部打开：宿主 ArkTS 实现 |
| `move_paths_to_trash` | host-sys | P1 | sys | 是 | 是 | 1 | 系统信息/系统栏/打印/外部打开：宿主 ArkTS 实现 |
| `print_webview` | host-sys | P1 | sys | 是 | 是 | 1 | 系统信息/系统栏/打印/外部打开：宿主 ArkTS 实现 |
| `set_mobile_system_bars` | host-sys | P1 | sys | 是 | 否 | 1 | 系统信息/系统栏/打印/外部打开：宿主 ArkTS 实现 |
| `ai_binary_request` | net-ai | P1 | net | 是 | 是 | 1 | AI 请求代理：目的地为用户配置的模型服务地址 |
| `ai_chat_completion_stream` | net-ai | P1 | net | 是 | 是 | 1 | AI 请求代理：目的地为用户配置的模型服务地址 |
| `ai_json_request` | net-ai | P1 | net | 是 | 是 | 1 | AI 请求代理：目的地为用户配置的模型服务地址 |
| `ai_multipart_request` | net-ai | P1 | net | 是 | 是 | 1 | AI 请求代理：目的地为用户配置的模型服务地址 |
| `ai_speech_stream` | net-ai | P1 | net | 是 | 是 | 1 | AI 请求代理：目的地为用户配置的模型服务地址 |
| `ai_transcribe_append` | net-ai | P1 | net | 是 | 是 | 1 | AI 请求代理：目的地为用户配置的模型服务地址 |
| `ai_transcribe_stream` | net-ai | P1 | net | 是 | 是 | 1 | AI 请求代理：目的地为用户配置的模型服务地址 |
| `cancel_ai_request` | net-ai | P1 | net | 是 | 是 | 1 | AI 请求代理：目的地为用户配置的模型服务地址 |
| `list_ocr_providers` | host-ocr | P2 | compute | 是 | 是 | 1 | OCR：鸿蒙宿主注册系统文字识别提供者 |
| `run_ocr_provider` | host-ocr | P2 | compute | 是 | 是 | 1 | OCR：鸿蒙宿主注册系统文字识别提供者 |
| `drain_pending_open_files` | host-sys | P2 | sys | 否 | 是 | 1 | 外部「用本应用打开」文件入口：鸿蒙需 Want 接收（官方文档未核对）；lib.rs 未注册 |
| `delete_android_cloud_folder_file` | other-os | P2 | sys | 是 | 否 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `delete_android_secure_value` | other-os | P2 | sys | 是 | 否 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `get_android_secure_value` | other-os | P2 | sys | 是 | 否 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `get_app_storefront_country_code` | other-os | P2 | sys | 是 | 是 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `get_icloud_sync_folder` | other-os | P2 | sys | 是 | 是 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `get_system_media_permissions` | other-os | P2 | sys | 是 | 是 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `list_android_cloud_folder_files` | other-os | P2 | sys | 是 | 否 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `move_android_cloud_folder_path` | other-os | P2 | sys | 是 | 否 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `open_record_file` | other-os | P2 | sys | 是 | 否 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `pick_android_record_file` | other-os | P2 | sys | 是 | 否 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `pick_android_sync_folder` | other-os | P2 | sys | 是 | 否 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `pick_ios_sync_folder` | other-os | P2 | sys | 是 | 否 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `read_android_cloud_folder_file` | other-os | P2 | sys | 是 | 否 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `release_android_sync_folder` | other-os | P2 | sys | 是 | 否 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `release_ios_sync_folder` | other-os | P2 | sys | 是 | 否 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `request_screen_capture_permission` | other-os | P2 | sys | 是 | 是 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `restore_ios_sync_folder` | other-os | P2 | sys | 是 | 否 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `set_android_secure_value` | other-os | P2 | sys | 是 | 否 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `snapshot_android_cloud_folder_path` | other-os | P2 | sys | 是 | 否 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `take_android_markdown_files` | other-os | P2 | sys | 是 | 否 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `test_android_cloud_folder` | other-os | P2 | sys | 是 | 否 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `write_android_cloud_folder_file` | other-os | P2 | sys | 是 | 否 | 1 | Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现 |
| `fuzzy_search` | core-compute | P3 | compute | 否 | 是 | 1 | 仅 main.rs（桌面）注册，lib.rs（移动）没有；前端 lib/fuzzy-search.ts 调用，移动端上游如何回退未读，需核对（rust-modules.md §3） |
| `fuzzy_search_parallel` | core-compute | P3 | compute | 否 | 是 | 1 | 仅 main.rs（桌面）注册，lib.rs（移动）没有；前端 lib/fuzzy-search.ts 调用，移动端上游如何回退未读，需核对（rust-modules.md §3） |
| `import_notion_zip` | core-compute | P3 | fs | 是 | 是 | 1 | 导入/文档解析 |
| `parse_document` | core-compute | P3 | fs | 是 | 是 | 1 | 导入/文档解析 |
| `self_hosted_decrypt` | core-compute | P3 | compute | 是 | 是 | 1 | 自托管加密/ID 计算：纯计算，Rust 核心原样复用，字节兼容 |
| `self_hosted_decrypt_packed` | core-compute | P3 | compute | 是 | 是 | 1 | 自托管加密/ID 计算：纯计算，Rust 核心原样复用，字节兼容 |
| `self_hosted_decrypt_packed_bytes` | core-compute | P3 | compute | 是 | 是 | 1 | 自托管加密/ID 计算：纯计算，Rust 核心原样复用，字节兼容 |
| `self_hosted_encrypt` | core-compute | P3 | compute | 是 | 是 | 3 | 自托管加密/ID 计算：纯计算，Rust 核心原样复用，字节兼容 |
| `self_hosted_encrypt_bytes` | core-compute | P3 | compute | 是 | 是 | 1 | 自托管加密/ID 计算：纯计算，Rust 核心原样复用，字节兼容 |
| `self_hosted_generate_device_key_pair` | core-compute | P3 | compute | 是 | 是 | 1 | 自托管加密/ID 计算：纯计算，Rust 核心原样复用，字节兼容 |
| `self_hosted_generate_workspace_key` | core-compute | P3 | compute | 是 | 是 | 2 | 自托管加密/ID 计算：纯计算，Rust 核心原样复用，字节兼容 |
| `self_hosted_import_object_id` | core-compute | P3 | compute | 是 | 是 | 1 | 自托管加密/ID 计算：纯计算，Rust 核心原样复用，字节兼容 |
| `self_hosted_move_source_path` | core-compute | P3 | compute | 是 | 是 | 2 | 自托管加密/ID 计算：纯计算，Rust 核心原样复用，字节兼容 |
| `self_hosted_portable_path` | core-compute | P3 | compute | 是 | 是 | 13 | 自托管加密/ID 计算：纯计算，Rust 核心原样复用，字节兼容 |
| `self_hosted_sha256` | core-compute | P3 | compute | 是 | 是 | 9 | 自托管加密/ID 计算：纯计算，Rust 核心原样复用，字节兼容 |
| `self_hosted_structured_object_id` | core-compute | P3 | compute | 是 | 是 | 1 | 自托管加密/ID 计算：纯计算，Rust 核心原样复用，字节兼容 |
| `delete_cloud_folder_sync_file` | core-fs | P3 | fs | 是 | 是 | 1 | 云盘文件夹同步：依赖用户授权目录 |
| `list_cloud_folder_sync_files` | core-fs | P3 | fs | 是 | 是 | 1 | 云盘文件夹同步：依赖用户授权目录 |
| `migrate_workspace_to_cloud_folder` | core-fs | P3 | fs | 是 | 是 | 1 | 云盘文件夹同步：依赖用户授权目录 |
| `read_cloud_folder_sync_file` | core-fs | P3 | fs | 是 | 是 | 1 | 云盘文件夹同步：依赖用户授权目录 |
| `self_hosted_atomic_write` | core-fs | P3 | fs | 是 | 是 | 7 | 自托管文件日志与原子写：需限定在工作区根内 |
| `self_hosted_create_directory` | core-fs | P3 | fs | 是 | 是 | 2 | 自托管文件日志与原子写：需限定在工作区根内 |
| `self_hosted_delete_directory` | core-fs | P3 | fs | 是 | 是 | 3 | 自托管文件日志与原子写：需限定在工作区根内 |
| `self_hosted_delete_file` | core-fs | P3 | fs | 是 | 是 | 3 | 自托管文件日志与原子写：需限定在工作区根内 |
| `self_hosted_flush_switch_data` | core-fs | P3 | fs | 是 | 是 | 2 | 自托管文件日志与原子写：需限定在工作区根内 |
| `self_hosted_move_path` | core-fs | P3 | fs | 是 | 是 | 2 | 自托管文件日志与原子写：需限定在工作区根内 |
| `self_hosted_pending_file_journal` | core-fs | P3 | fs | 是 | 是 | 1 | 自托管文件日志与原子写：需限定在工作区根内 |
| `self_hosted_recover_file_journal` | core-fs | P3 | fs | 是 | 是 | 2 | 自托管文件日志与原子写：需限定在工作区根内 |
| `test_cloud_folder_sync` | core-fs | P3 | fs | 是 | 是 | 1 | 云盘文件夹同步：依赖用户授权目录 |
| `write_cloud_folder_sync_file` | core-fs | P3 | fs | 是 | 是 | 1 | 云盘文件夹同步：依赖用户授权目录 |
| `self_hosted_secure_clear_session` | secret | P3 | secret | 是 | 是 | 1 | 同步凭据安全存储：鸿蒙需 Asset Store Kit / HUKS 实现（官方文档未核对） |
| `self_hosted_secure_delete` | secret | P3 | secret | 是 | 是 | 1 | 同步凭据安全存储：鸿蒙需 Asset Store Kit / HUKS 实现（官方文档未核对） |
| `self_hosted_secure_get` | secret | P3 | secret | 是 | 是 | 1 | 同步凭据安全存储：鸿蒙需 Asset Store Kit / HUKS 实现（官方文档未核对） |
| `self_hosted_secure_retry_access` | secret | P3 | secret | 是 | 是 | 1 | 同步凭据安全存储：鸿蒙需 Asset Store Kit / HUKS 实现（官方文档未核对） |
| `self_hosted_secure_set` | secret | P3 | secret | 是 | 是 | 1 | 同步凭据安全存储：鸿蒙需 Asset Store Kit / HUKS 实现（官方文档未核对） |
| `self_hosted_secure_store_session` | secret | P3 | secret | 是 | 是 | 1 | 同步凭据安全存储：鸿蒙需 Asset Store Kit / HUKS 实现（官方文档未核对） |
| `cancel_remote_skill_download` | skills | P3 | net | 是 | 是 | 1 | Skills 安装/校验（不含脚本运行） |
| `import_skill` | skills | P3 | net | 是 | 是 | 1 | Skills 安装/校验（不含脚本运行） |
| `inspect_remote_skill` | skills | P3 | net | 是 | 是 | 1 | Skills 安装/校验（不含脚本运行） |
| `install_remote_skill` | skills | P3 | net | 是 | 是 | 1 | Skills 安装/校验（不含脚本运行） |
| `install_skill_package` | skills | P3 | net | 是 | 是 | 1 | Skills 安装/校验（不含脚本运行） |
| `search_remote_skills` | skills | P3 | net | 是 | 是 | 1 | Skills 安装/校验（不含脚本运行） |
| `uninstall_skill` | skills | P3 | net | 是 | 是 | 1 | Skills 安装/校验（不含脚本运行） |
| `validate_skill_package` | skills | P3 | net | 是 | 是 | 1 | Skills 安装/校验（不含脚本运行） |
