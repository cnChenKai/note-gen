#!/usr/bin/env node
// 前端依赖扫描：按功能目录统计 文件数/行数、@tauri-apps/* 用法、浏览器能力、Next 特性。
// 用法: node tools/audit/scan-frontend.mjs [upstreamSrcDir]
// 输出: docs/audit/frontend-deps.json  docs/audit/frontend-deps.md
// 仅用 Node 标准库；只读上游 src/，只写 docs/audit/。
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, '..', '..');
const SRC = path.resolve(process.argv[2] || path.join(root, 'upstream', 'src'));
const OUT = path.join(root, 'docs', 'audit');

// ---- 分组：决定一个文件属于哪个"功能目录" ----
// 规则：app/core/main|setting 取 4 级；app/core/其它、app/mobile 取 3 级；app/其它 取 2 级；
// lib/*、components/* 取 2 级（lib/agent/tools 单独成组）；其余顶层目录取 1 级。
function groupOf(rel) {
  const parts = rel.split('/');
  const dir = parts.slice(0, -1); // 目录部分
  const take = (n) => {
    if (dir.length === 0) return '(src root)';
    if (dir.length <= n) return dir.join('/') + (dir.length < n ? '' : '');
    return dir.slice(0, n).join('/');
  };
  if (dir[0] === 'app') {
    if (dir[1] === 'core' && (dir[2] === 'main' || dir[2] === 'setting')) {
      // core/main/<x>/** ; core/main 根文件单独成组
      if (dir.length === 3) return `app/core/${dir[2]}/(root files)`;
      return dir.slice(0, 4).join('/');
    }
    if (dir[1] === 'core') return dir.length <= 2 ? 'app/core/(root files)' : dir.slice(0, 3).join('/');
    if (dir[1] === 'mobile') return dir.length <= 2 ? 'app/mobile/(root files)' : dir.slice(0, 3).join('/');
    return dir.length <= 1 ? 'app/(root files)' : dir.slice(0, 2).join('/');
  }
  if (dir[0] === 'lib') {
    if (dir.length === 1) return 'lib/(root files)';
    if (dir[1] === 'agent' && dir[2] === 'tools') return 'lib/agent/tools';
    return dir.slice(0, 2).join('/');
  }
  if (dir[0] === 'components') return dir.length === 1 ? 'components/(root files)' : dir.slice(0, 2).join('/');
  return take(1);
}

function walk(d, out = []) {
  for (const e of fs.readdirSync(d, { withFileTypes: true })) {
    const f = path.join(d, e.name);
    if (e.isDirectory()) walk(f, out);
    else if (/\.(ts|tsx)$/.test(e.name) && !e.name.endsWith('.d.ts')) out.push(f);
  }
  return out;
}

// ---- 浏览器能力 ----
const BROWSER = {
  'navigator.clipboard': /navigator\.clipboard/,
  MediaRecorder: /\bMediaRecorder\b/,
  getUserMedia: /\bgetUserMedia\b/,
  getDisplayMedia: /\bgetDisplayMedia\b/,
  Worker: /\bnew\s+(Shared)?Worker\s*\(/,
  WebAssembly: /\bWebAssembly\b/,
  SharedArrayBuffer: /\bSharedArrayBuffer\b/,
  Notification: /\bnew\s+Notification\s*\(|Notification\.requestPermission/,
  IndexedDB: /\bindexedDB\b|\bIDBDatabase\b/,
  localStorage: /\blocalStorage\b/,
  sessionStorage: /\bsessionStorage\b/,
  'File System Access': /showOpenFilePicker|showSaveFilePicker|showDirectoryPicker|FileSystemFileHandle/,
  'input[type=file]/FileReader': /type=["']file["']|\bFileReader\b/,
  SpeechRecognition: /SpeechRecognition|webkitSpeechRecognition/,
  speechSynthesis: /speechSynthesis|SpeechSynthesisUtterance/,
  AudioContext: /\b(webkit)?AudioContext\b|new Audio\(/,
  'Canvas 2D/OffscreenCanvas': /getContext\(\s*['"]2d['"]|OffscreenCanvas/,
  WebGL: /getContext\(\s*['"](webgl2?|experimental-webgl)['"]/,
  fetch: /\bfetch\s*\(/,
  WebSocket: /\bnew\s+WebSocket\s*\(/,
  EventSource: /\bEventSource\b/,
  crypto_subtle: /crypto\.subtle/,
  ResizeObserver: /\bResizeObserver\b/,
  IntersectionObserver: /\bIntersectionObserver\b/,
  'Pointer/Touch events': /onTouch(Start|Move|End)|touchstart|touchmove|PointerEvent|onPointer(Down|Move|Up)|setPointerCapture/,
  'HTML5 drag&drop': /onDragStart|onDrop\b|dataTransfer|\bdragover\b/,
  'Selection/Range API': /getSelection\s*\(|createRange\s*\(/,
  'visualViewport/virtual keyboard': /visualViewport|virtualKeyboard/,
  'window.open/print': /window\.open\(|window\.print\(/,
  'BroadcastChannel/postMessage': /BroadcastChannel|\.postMessage\(/,
  'Intl/ServiceWorker': /serviceWorker/,
  'matchMedia': /matchMedia/,
  'env(safe-area-inset)': /safe-area-inset/,
  'screen.orientation/wakeLock': /screen\.orientation|wakeLock/,
  'document.execCommand': /execCommand\(/,
  'contentEditable': /contentEditable|contenteditable/i,
};

// ---- Next 特性 ----
const NEXT = {
  'next/navigation': /from\s+['"]next\/navigation['"]/,
  'next/link': /from\s+['"]next\/link['"]/,
  'next/image': /from\s+['"]next\/image['"]/,
  'next/dynamic': /from\s+['"]next\/dynamic['"]/,
  'next/script': /from\s+['"]next\/script['"]/,
  'next/headers|server': /from\s+['"]next\/(headers|server)['"]/,
  'next-intl': /from\s+['"]next-intl(\/[a-z-]+)?['"]/,
  'next-themes': /from\s+['"]next-themes['"]/,
  "'use server'": /['"]use server['"]/,
  "'use client'": /['"]use client['"]/,
  'process.env': /process\.env\.[A-Z_]+/,
};

const TAURI_RE = /@tauri-apps\/(api(?:\/[\w-]+)?|plugin-[\w-]+)|tauri-plugin-[\w-]+-api/g;

function parseNames(spec) {
  return spec
    .replace(/\btype\s+/g, '')
    .split(',')
    .map((s) => s.trim().split(/\s+as\s+/)[0].trim())
    .filter((s) => s && /^[\w$*]+$/.test(s));
}

function analyze(text) {
  const res = { tauri: {}, invoke: [], invokeDynamic: 0, stores: [], sql: [], events: [], browser: [], next: [] };
  // 静态 import
  const impRe = /import\s+(?:type\s+)?(?:([\w$]+)\s*,?\s*)?(?:\{([^}]*)\}|\*\s+as\s+([\w$]+))?\s*from\s*['"](@tauri-apps\/[\w\/-]+|tauri-plugin-[\w-]+-api)['"]/g;
  let m;
  while ((m = impRe.exec(text))) {
    const mod = m[4];
    const set = (res.tauri[mod] ||= new Set());
    if (m[2]) parseNames(m[2]).forEach((n) => set.add(n));
    if (m[1]) set.add('default:' + m[1]);
    if (m[3]) set.add('*');
  }
  // 动态 import
  const dynRe = /(?:\{([^}]*)\}\s*=\s*)?(?:await\s+)?import\(\s*['"](@tauri-apps\/[\w\/-]+|tauri-plugin-[\w-]+-api)['"]\s*\)/g;
  while ((m = dynRe.exec(text))) {
    const set = (res.tauri[m[2]] ||= new Set());
    if (m[1]) parseNames(m[1]).forEach((n) => set.add(n));
    else set.add('(dynamic import)');
  }
  // 兜底：出现但未被上面捕获的模块名
  for (const mm of text.matchAll(TAURI_RE)) {
    const mod = mm[0];
    res.tauri[mod] ||= new Set();
  }
  // invoke('cmd') / invoke<T>('cmd') / invoke(`cmd`)
  const invRe = /\binvoke(?:<[^()]*?>)?\(\s*(['"`])([\w:-]+)\1/g;
  const seen = new Set();
  while ((m = invRe.exec(text))) seen.add(m[2]);
  res.invoke = [...seen];
  const allInv = (text.match(/\binvoke(?:<[^()]*?>)?\(/g) || []).length;
  res.invokeDynamic = Math.max(0, allInv - (text.match(invRe) || []).length);
  // plugin-store 文件名
  const stRe = /(?:Store\.load|\bload|new Store|getStore|createStore)\(\s*['"]([\w./-]+\.(?:json|dat|db))['"]/g;
  while ((m = stRe.exec(text))) res.stores.push(m[1]);
  // plugin-sql
  const sqlRe = /Database\.load\(\s*['"]([^'"]+)['"]/g;
  while ((m = sqlRe.exec(text))) res.sql.push(m[1]);
  // 事件 listen/emit
  const evRe = /\b(?:listen|once|emitTo|emit)\(\s*['"]([\w:.-]+)['"]/g;
  if (Object.keys(res.tauri).some((k) => k.startsWith('@tauri-apps/api')))
    while ((m = evRe.exec(text))) res.events.push(m[1]);
  for (const [k, re] of Object.entries(BROWSER)) if (re.test(text)) res.browser.push(k);
  for (const [k, re] of Object.entries(NEXT)) if (re.test(text)) res.next.push(k);
  return res;
}

// ---- 汇总 ----
const files = walk(SRC);
const groups = new Map();
const g = (name) =>
  groups.get(name) ||
  groups.set(name, {
    group: name, files: 0, lines: 0, tauriFiles: 0,
    tauri: {}, invoke: {}, invokeDynamicFiles: 0, stores: {}, sql: {}, events: {},
    browser: {}, next: {}, apiRoutes: [], dynamicRouteDirs: [],
  }).get(name);

for (const f of files) {
  const rel = path.relative(SRC, f).split(path.sep).join('/');
  const text = fs.readFileSync(f, 'utf8');
  const lines = text.split('\n').length;
  const G = g(groupOf(rel));
  G.files++; G.lines += lines;
  const a = analyze(text);
  if (Object.keys(a.tauri).length) G.tauriFiles++;
  for (const [mod, set] of Object.entries(a.tauri)) {
    const t = (G.tauri[mod] ||= { files: 0, apis: {} });
    t.files++;
    for (const n of set) t.apis[n] = (t.apis[n] || 0) + 1;
  }
  for (const c of a.invoke) (G.invoke[c] ||= []).push(rel);
  if (a.invokeDynamic) G.invokeDynamicFiles++;
  for (const s of a.stores) (G.stores[s] ||= []).push(rel);
  for (const s of a.sql) (G.sql[s] ||= []).push(rel);
  for (const s of a.events) (G.events[s] ||= []).push(rel);
  for (const b of a.browser) G.browser[b] = (G.browser[b] || 0) + 1;
  for (const n of a.next) G.next[n] = (G.next[n] || 0) + 1;
  if (/(^|\/)api\/.*route\.tsx?$/.test(rel) || /(^|\/)route\.tsx?$/.test(rel)) G.apiRoutes.push(rel);
  if (/\[[^\]]+\]/.test(rel)) G.dynamicRouteDirs.push(rel);
}

const list = [...groups.values()].sort((a, b) => a.group.localeCompare(b.group));
// invoke 清单交叉汇总（命令 -> 文件）
const invokeAll = {};
for (const G of list) for (const [c, fl] of Object.entries(G.invoke)) for (const f of fl) ((invokeAll[c] ||= { files: [] }).files.push(`${G.group}::${f}`));
const totals = {
  files: list.reduce((s, x) => s + x.files, 0),
  lines: list.reduce((s, x) => s + x.lines, 0),
  tauriFiles: list.reduce((s, x) => s + x.tauriFiles, 0),
  invokeCommands: Object.keys(invokeAll).length,
};
const pluginUsage = {};
for (const G of list) for (const [mod, t] of Object.entries(G.tauri)) {
  const p = (pluginUsage[mod] ||= { files: 0, groups: [] });
  p.files += t.files; p.groups.push(G.group);
}

const json = {
  generatedBy: 'tools/audit/scan-frontend.mjs',
  srcDir: path.relative(root, SRC).split(path.sep).join('/'),
  totals, pluginUsage, invokeCommands: invokeAll,
  groups: list.map((G) => ({
    ...G,
    tauri: Object.fromEntries(Object.entries(G.tauri).map(([k, v]) => [k, { files: v.files, apis: v.apis }])),
    invoke: Object.fromEntries(Object.entries(G.invoke).map(([k, v]) => [k, v.length])),
    stores: Object.fromEntries(Object.entries(G.stores).map(([k, v]) => [k, v.length])),
    sql: Object.fromEntries(Object.entries(G.sql).map(([k, v]) => [k, v.length])),
    events: Object.fromEntries(Object.entries(G.events).map(([k, v]) => [k, v.length])),
  })),
};
fs.mkdirSync(OUT, { recursive: true });
fs.writeFileSync(path.join(OUT, 'frontend-deps.json'), JSON.stringify(json, null, 2));

// ---- Markdown ----
const short = (m) => m.replace('@tauri-apps/', '');
const L = [];
L.push('# 前端依赖扫描结果（自动生成）', '');
L.push(`由 \`tools/audit/scan-frontend.mjs\` 生成，源目录 \`${json.srcDir}\`。重跑：\`node tools/audit/scan-frontend.mjs\`。`, '');
L.push(`总计：${totals.files} 个 TS/TSX 文件，${totals.lines} 行；${totals.tauriFiles} 个文件直接引用 Tauri 包；静态可识别的 \`invoke\` 命令 ${totals.invokeCommands} 个（动态拼接命令名的文件见各组"动态 invoke"）。`, '');
L.push('局限：正则扫描，不做 AST；通过封装函数间接调用 Tauri 的地方，只在封装所在目录计数；注释中的字符串可能误报。', '');
L.push('## 1. 目录概览', '', '| 目录 | 文件 | 行 | 用 Tauri 的文件 | Tauri 模块 | invoke 命令数 | 浏览器能力数 | Next 特性 |', '|---|---:|---:|---:|---|---:|---:|---|');
for (const G of list) {
  const nx = Object.keys(G.next).filter((k) => !['\'use client\'', 'process.env'].includes(k));
  L.push(`| ${G.group} | ${G.files} | ${G.lines} | ${G.tauriFiles} | ${Object.keys(G.tauri).map(short).join(', ') || '-'} | ${Object.keys(G.invoke).length} | ${Object.keys(G.browser).length} | ${nx.join(', ') || '-'} |`);
}
L.push('', '## 2. Tauri 包使用汇总', '', '| 模块 | 引用文件数 | 涉及目录数 |', '|---|---:|---:|');
for (const [k, v] of Object.entries(pluginUsage).sort((a, b) => b[1].files - a[1].files)) L.push(`| ${k} | ${v.files} | ${v.groups.length} |`);
L.push('', '## 3. 各目录详情', '');
for (const G of list) {
  L.push(`### ${G.group}`, '', `- 文件 ${G.files}，行 ${G.lines}，用 Tauri 的文件 ${G.tauriFiles}`);
  for (const [mod, t] of Object.entries(G.tauri)) {
    const apis = Object.entries(t.apis).sort((a, b) => b[1] - a[1]).map(([n, c]) => `${n}(${c})`).join(', ');
    L.push(`- \`${short(mod)}\`（${t.files} 文件）：${apis || '-'}`);
  }
  const inv = Object.entries(G.invoke);
  if (inv.length) L.push(`- invoke 命令：${inv.map(([c, f]) => `\`${c}\`×${f.length}`).join(', ')}`);
  if (G.invokeDynamicFiles) L.push(`- 动态 invoke（命令名非字面量）：${G.invokeDynamicFiles} 个文件`);
  if (Object.keys(G.stores).length) L.push(`- plugin-store 文件名：${Object.keys(G.stores).map((s) => `\`${s}\``).join(', ')}`);
  if (Object.keys(G.sql).length) L.push(`- plugin-sql 库：${Object.keys(G.sql).map((s) => `\`${s}\``).join(', ')}`);
  const ev = Object.entries(G.events);
  if (ev.length) L.push(`- Tauri 事件名：${ev.map(([e]) => `\`${e}\``).join(', ')}`);
  const br = Object.entries(G.browser).filter(([k]) => !['fetch', 'matchMedia', 'ResizeObserver', 'IntersectionObserver'].includes(k) || true);
  if (br.length) L.push(`- 浏览器能力（文件数）：${br.map(([k, c]) => `${k}(${c})`).join(', ')}`);
  const nx = Object.entries(G.next).filter(([k]) => k !== "'use client'");
  if (nx.length) L.push(`- Next 特性（文件数）：${nx.map(([k, c]) => `${k}(${c})`).join(', ')}`);
  if (G.apiRoutes.length) L.push(`- **API 路由（静态导出不可用）**：${G.apiRoutes.join(', ')}`);
  if (G.dynamicRouteDirs.length) L.push(`- **动态路由目录**：${G.dynamicRouteDirs.join(', ')}`);
  L.push('');
}
L.push('## 4. invoke 命令 → 使用文件', '', '| 命令 | 使用文件数 | 首个使用位置 |', '|---|---:|---|');
for (const [c, v] of Object.entries(invokeAll).sort()) L.push(`| \`${c}\` | ${v.files.length} | ${v.files[0].split('::')[1]} |`);
L.push('');
fs.writeFileSync(path.join(OUT, 'frontend-deps.md'), L.join('\n'));
console.log(`scanned ${totals.files} files, ${totals.lines} lines, ${list.length} groups, ${totals.invokeCommands} invoke commands`);
