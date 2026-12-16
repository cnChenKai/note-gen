// 生成「原生桥接命令白名单草案」：docs/audit/command-whitelist.md / .json
// 输入: docs/audit/frontend-deps.json（前端 invoke 命令及使用文件）、upstream/src-tauri/src/{lib,main}.rs（命令注册与 cfg）
// 用法: node tools/audit/scan-frontend.mjs && node tools/audit/gen-whitelist.mjs
// 分类规则写在本文件的 RULES 里（人工判定，依据见 docs/ARCHITECTURE.md 条目 9 与 docs/audit/rust-modules.md）。
// 注意: "移动入口是否注册"为启发式（按行跟踪 #[cfg(...)]），以人工复核为准。
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const fe = JSON.parse(fs.readFileSync(path.join(root, 'docs/audit/frontend-deps.json'), 'utf8'));
const libRs = fs.readFileSync(path.join(root, 'upstream/src-tauri/src/lib.rs'), 'utf8');
const mainRs = fs.readFileSync(path.join(root, 'upstream/src-tauri/src/main.rs'), 'utf8');

// 解析 generate_handler![ ... ]，记录每个命令前最近一条 #[cfg(...)]
function handlers(src) {
  const m = src.match(/generate_handler!\s*\[([\s\S]*?)\n\s*\]\s*\)/);
  const out = new Map();
  if (!m) return out;
  let cfg = '';
  for (const raw of m[1].split('\n')) {
    const line = raw.trim();
    if (!line) continue;
    const c = line.match(/^#\[cfg\((.*)\)\]$/);
    if (c) { cfg = c[1]; continue; }
    for (const name of line.replace(/\/\/.*$/, '').split(',').map(s => s.trim()).filter(Boolean)) {
      const id = name.split('::').pop();
      if (/^[a-z_0-9]+$/.test(id)) { out.set(id, cfg); }
    }
    if (!line.startsWith('#')) cfg = cfg && line.endsWith(',') ? '' : cfg;
  }
  return out;
}
const hLib = handlers(libRs);
const hMain = handlers(mainRs);

// [正则, 分类, 阶段, 访问类别, 说明]
// 阶段: P1=首版 P2=应该有 P3=可延后 NO=不做；访问类别: fs/db/net/secret/ui/sys/compute/none
const RULES = [
  [/^(browser_|begin_desktop_screenshot|cancel_desktop_screenshot|complete_desktop_screenshot|fail_desktop_screenshot|fail_pinned_screenshot_record|get_desktop_screenshot|ready_desktop_screenshot|ready_pinned_screenshot|drain_desktop_screenshot_results|remove_desktop_screenshot_result|set_desktop_screenshot_dialog_mode|screenshot$|pin_screenshot|get_pinned_screenshot|read_pinned_screenshot|save_pinned_screenshot|cleanup_screenshot_cache)/, 'desktop-only', 'NO', 'sys', '桌面截图/内嵌浏览器，上游移动入口不注册'],
  [/^(plugin_terminal_|run_skill_|inspect_skill_python|install_skill_python|install_skill_node|inspect_skill_environment|cancel_skill_script|start_mcp_stdio_server|stop_mcp_server|send_mcp_|inspect_mcp_runtime|install_mcp_runtime|cancel_mcp_runtime_install)/, 'desktop-only', 'NO', 'sys', '子进程/终端/脚本运行，鸿蒙无通用子进程（官方文档只有应用自带 Native 子进程，见 capi-nativechildprocess-development-guideline）'],
  [/local_mcp|web_clipper|resolve_local_mcp_request/, 'desktop-only', 'NO', 'net', '本机 HTTP 服务（供外部客户端连入）'],
  [/^(update_tray_record_toolbar_config|hide_quick_record_window|remember_quick_record_foreground|get_desktop_update_target|open_developer_tools|close_developer_tools|is_developer_tools_open|drain_pending_plugin_install_requests)$/, 'desktop-only', 'NO', 'ui', '托盘/快速记录窗/更新器/开发者工具/深链安装'],
  [/^(plugin_install_market|plugin_import_local|plugin_uninstall|plugin_rollback|plugin_confirm_activation|plugin_fetch_market|plugin_fetch_market_statistics|plugin_development_revision)$/, 'deferred', 'NO', 'net', '插件市场安装类命令：上游移动入口不注册'],
  [/^plugin(_|$)/, 'plugin-host', 'P3', 'fs', '插件宿主（工作区笔记/存储/资源读取）：首版可延后'],
  [/^(get_android_secure_value|set_android_secure_value|delete_android_secure_value|pick_android_|take_android_|list_android_|write_android_|read_android_|delete_android_|move_android_|snapshot_android_|test_android_|release_android_|get_ios_|set_ios_|pick_ios_|restore_ios_|release_ios_|get_icloud_sync_folder|get_app_storefront_country_code|get_system_media_permissions|request_screen_capture_permission|open_record_file)/, 'other-os', 'P2', 'sys', 'Android/iOS 专属；需要鸿蒙对应物（Picker/Asset/权限）时以同名接口另行实现'],
  [/^self_hosted_secure_/, 'secret', 'P3', 'secret', '同步凭据安全存储：鸿蒙需 Asset Store Kit / HUKS 实现（官方文档未核对）'],
  [/^self_hosted_(encrypt|decrypt|sha256|generate_|derive_|wrap_|unwrap_|import_object_id|structured_object_id|portable_path|move_source_path)/, 'core-compute', 'P3', 'compute', '自托管加密/ID 计算：纯计算，Rust 核心原样复用，字节兼容'],
  [/^self_hosted_(atomic_write|delete_|create_directory|move_path|pending_file_journal|recover_file_journal|flush_switch_data)/, 'core-fs', 'P3', 'fs', '自托管文件日志与原子写：需限定在工作区根内'],
  [/^(ai_|cancel_ai_request)/, 'net-ai', 'P1', 'net', 'AI 请求代理：目的地为用户配置的模型服务地址'],
  [/^(microsoft_oauth_request|track_analytics_event)$/, 'net-misc', 'NO', 'net', 'OAuth 回调需另设计；统计上报指向上游服务器，不带入本项目'],
  [/^(search_remote_skills|inspect_remote_skill|install_remote_skill|cancel_remote_skill_download|import_skill|install_skill_package|uninstall_skill|validate_skill_package)$/, 'skills', 'P3', 'net', 'Skills 安装/校验（不含脚本运行）'],
  [/^(fuzzy_search|fuzzy_search_parallel)$/, 'core-compute', 'P3', 'compute', '仅 main.rs（桌面）注册，lib.rs（移动）没有；前端 lib/fuzzy-search.ts 调用，移动端上游如何回退未读，需核对（rust-modules.md §3）'],
  [/^(search_article_fuzzy|replace_bm25_source|read_vector_documents|write_vector_documents|search_vector_documents)/, 'core-compute', 'P1', 'db', '检索：Rust 核心实现，读写 note.db/bm25.db'],
  [/^(execute_record_transaction|create_managed_backup|list_managed_backups|restore_managed_backup|export_app_data|import_app_data|import_app_data_from_file|delete_local_database)$/, 'core-db', 'P1', 'db', '数据库事务/备份/还原：Rust 核心实现'],
  [/^(import_notion_zip|parse_document)$/, 'core-compute', 'P3', 'fs', '导入/文档解析'],
  [/^(list_cloud_folder_sync_files|read_cloud_folder_sync_file|write_cloud_folder_sync_file|delete_cloud_folder_sync_file|test_cloud_folder_sync|migrate_workspace_to_cloud_folder)$/, 'core-fs', 'P3', 'fs', '云盘文件夹同步：依赖用户授权目录'],
  [/^drain_pending_open_files$/, 'host-sys', 'P2', 'sys', '外部「用本应用打开」文件入口：鸿蒙需 Want 接收（官方文档未核对）；lib.rs 未注册'],
  [/^(list_ocr_providers|run_ocr_provider)$/, 'host-ocr', 'P2', 'compute', 'OCR：鸿蒙宿主注册系统文字识别提供者'],
  [/^(list_system_fonts|set_mobile_system_bars|get_device_id|move_paths_to_trash|print_webview)$/, 'host-sys', 'P1', 'sys', '系统信息/系统栏/打印/外部打开：宿主 ArkTS 实现'],
];

const rows = [];
for (const [name, info] of Object.entries(fe.invokeCommands)) {
  const rule = RULES.find(r => r[0].test(name));
  const [, cls, phase, acc, why] = rule ?? [null, '未分类', 'P?', '?', '需人工判定'];
  const inLib = hLib.has(name), inMain = hMain.has(name);
  const libCfg = hLib.get(name) ?? '';
  const mobileRegistered = inLib && !/not\(any\(target_os\s*=\s*"android",\s*target_os\s*=\s*"ios"\)\)/.test(libCfg);
  const files = Array.isArray(info) ? info : (info?.files ?? []);
  rows.push({ name, cls, phase, access: acc, why, registeredInLibRs: inLib, registeredInMobileEntry: mobileRegistered, libCfg, registeredInMainRs: inMain, usedByFiles: files.length, sampleFiles: files.slice(0, 2) });
}
rows.sort((a, b) => a.phase.localeCompare(b.phase) || a.cls.localeCompare(b.cls) || a.name.localeCompare(b.name));

const stat = {};
for (const r of rows) stat[r.phase] = (stat[r.phase] ?? 0) + 1;
const md = [
  '# 原生桥接命令白名单草案（由 tools/audit/gen-whitelist.mjs 生成）', '',
  `前端用到的自定义 invoke 命令共 ${rows.length} 个。阶段统计：${Object.entries(stat).map(([k, v]) => `${k}=${v}`).join('，')}。`,
  '阶段：P1 首版必须；P2 应该有；P3 可延后；NO 不做（桌面专属/无对应）；P? 未分类。','**不在本表**：plugin_* 约 28 个插件宿主命令（plugins.rs）由前端用拼接名调用，静态扫描抓不到；它们属 P3（见 docs/audit/rust-modules.md §5）。官方 Tauri 插件命令（plugin:fs|* 等）另表，见 ARCHITECTURE.md 条目 9。',
  '"移动入口注册"= 在 upstream/src-tauri/src/lib.rs 的 generate_handler 里且没有被 `not(any(android,ios))` 排除（启发式）。', '',
  '| 命令 | 分类 | 阶段 | 访问类别 | lib.rs(移动入口) | main.rs(桌面) | 前端使用文件数 | 说明 |', '|---|---|---|---|---|---|---|---|',
  ...rows.map(r => `| \`${r.name}\` | ${r.cls} | ${r.phase} | ${r.access} | ${r.registeredInMobileEntry ? '是' : (r.registeredInLibRs ? '被 cfg 排除' : '否')} | ${r.registeredInMainRs ? '是' : '否'} | ${r.usedByFiles} | ${r.why} |`), '',
];
fs.writeFileSync(path.join(root, 'docs/audit/command-whitelist.md'), md.join('\n'), 'utf8');
fs.writeFileSync(path.join(root, 'docs/audit/command-whitelist.json'), JSON.stringify(rows, null, 2), 'utf8');
console.log(stat, 'total', rows.length, 'unclassified', rows.filter(r => r.cls === '未分类').map(r => r.name).join(','));
