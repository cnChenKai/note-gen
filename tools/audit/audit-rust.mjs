#!/usr/bin/env node
// audit-rust.mjs — NoteGen src-tauri 依赖在 linux-ohos 目标上的静态审计（离线，仅标准库，Node >= 22）
//
// 用法（在仓库根目录）:
//   node tools/audit/audit-rust.mjs
// 输入:  upstream/src-tauri/Cargo.toml, Cargo.lock, src/**/*.rs, vendor/*/Cargo.toml
// 输出:  docs/audit/rust-deps.json, docs/audit/rust-deps.md
//
// 目标 cfg 取值（依据 rustc_target 的 aarch64_unknown_linux_ohos.rs + base/linux_ohos.rs + base/linux.rs）:
//   target_os="linux" target_env="ohos" target_family="unix"(unix) target_vendor="unknown" target_arch="aarch64"
//   target_pointer_width="64" target_endian="little"
// 脚本不联网。crate 源码级结论在 docs/audit/rust-crates.md 手写。
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const TAURI = path.join(ROOT, 'upstream', 'src-tauri');
const OUT = path.join(ROOT, 'docs', 'audit');

const TARGETS = {
  ohos: { target_os: 'linux', target_env: 'ohos', target_family: 'unix', target_vendor: 'unknown', target_arch: 'aarch64', target_pointer_width: '64', target_endian: 'little', _flags: ['unix'] },
  android: { target_os: 'android', target_env: '', target_family: 'unix', target_vendor: 'unknown', target_arch: 'aarch64', _flags: ['unix'] },
  linux: { target_os: 'linux', target_env: 'gnu', target_family: 'unix', target_vendor: 'unknown', target_arch: 'x86_64', _flags: ['unix'] },
  windows: { target_os: 'windows', target_env: 'msvc', target_family: 'windows', target_vendor: 'pc', target_arch: 'x86_64', _flags: ['windows'] },
  macos: { target_os: 'macos', target_env: '', target_family: 'unix', target_vendor: 'apple', target_arch: 'aarch64', _flags: ['unix'] },
  ios: { target_os: 'ios', target_env: '', target_family: 'unix', target_vendor: 'apple', target_arch: 'aarch64', _flags: ['unix'] },
};

// ---------- cfg 解析/求值 ----------
function parseCfg(s) {
  let i = 0;
  const ws = () => { while (/\s/.test(s[i] ?? '')) i++; };
  const ident = () => { ws(); const m = /^[A-Za-z_][A-Za-z0-9_]*/.exec(s.slice(i)); if (!m) throw new Error('cfg parse @' + i + ' in ' + s); i += m[0].length; return m[0]; };
  function expr() {
    const name = ident(); ws();
    if (s[i] === '(') {
      i++; const args = [];
      for (;;) { ws(); if (s[i] === ')') { i++; break; } args.push(expr()); ws(); if (s[i] === ',') i++; }
      return { op: name, args };
    }
    if (s[i] === '=') { i++; ws(); const m = /^"([^"]*)"/.exec(s.slice(i)); i += m[0].length; return { key: name, val: m[1] }; }
    return { flag: name };
  }
  return expr();
}
function evalCfg(n, t) {
  if (n.op === 'any') return n.args.some((a) => evalCfg(a, t));
  if (n.op === 'all') return n.args.every((a) => evalCfg(a, t));
  if (n.op === 'not') return !evalCfg(n.args[0], t);
  if (n.flag) return t._flags.includes(n.flag);
  return t[n.key] === n.val;
}
function evalSection(cond, t) {
  if (cond === null) return true;
  const m = /^cfg\((.*)\)$/s.exec(cond.trim());
  if (!m) return null; // 具体 triple 名，不求值
  return evalCfg(parseCfg(m[1]), t);
}

// ---------- 最小 TOML（够解析 Cargo.toml） ----------
function splitDots(s) {
  const parts = []; let cur = ''; let q = null;
  for (const c of s) {
    if (q) { if (c === q) q = null; else cur += c; continue; }
    if (c === '"' || c === "'") { q = c; continue; }
    if (c === '.') { parts.push(cur.trim()); cur = ''; continue; }
    cur += c;
  }
  parts.push(cur.trim()); return parts;
}
function stripComment(l) { let q = null; for (let i = 0; i < l.length; i++) { const c = l[i]; if (q) { if (c === q) q = null; } else if (c === '"' || c === "'") q = c; else if (c === '#') return l.slice(0, i); } return l; }
function parseValue(v) {
  v = v.trim(); let i = 0;
  function val() {
    while (/\s/.test(v[i] ?? '')) i++;
    const c = v[i];
    if (c === '"' || c === "'") { const e = v.indexOf(c, i + 1); const r = v.slice(i + 1, e); i = e + 1; return r; }
    if (c === '[') { i++; const a = []; for (;;) { while (/[\s,]/.test(v[i] ?? '')) i++; if (v[i] === ']') { i++; break; } a.push(val()); } return a; }
    if (c === '{') { i++; const o = {}; for (;;) { while (/[\s,]/.test(v[i] ?? '')) i++; if (v[i] === '}') { i++; break; } const m = /^[A-Za-z0-9_\-"']+/.exec(v.slice(i)); i += m[0].length; while (/[\s=]/.test(v[i])) i++; o[m[0].replace(/["']/g, '')] = val(); } return o; }
    const m = /^[^,\]\}\s]+/.exec(v.slice(i)); i += m[0].length;
    return m[0] === 'true' ? true : m[0] === 'false' ? false : isNaN(Number(m[0])) ? m[0] : Number(m[0]);
  }
  return val();
}
function parseToml(text) {
  const lines = text.split(/\r?\n/); const root = {}; let cur = root;
  for (let k = 0; k < lines.length; k++) {
    let l = stripComment(lines[k]).trim(); if (!l) continue;
    let m;
    if ((m = /^\[\[(.+)\]\]$/.exec(l))) { let o = root; const p = splitDots(m[1]); p.forEach((s, j) => { if (j === p.length - 1) { (o[s] ??= []).push(cur = {}); } else o = o[s] ??= {}; }); continue; }
    if ((m = /^\[(.+)\]$/.exec(l))) { cur = root; for (const s of splitDots(m[1])) cur = cur[s] ??= {}; continue; }
    const eq = l.indexOf('='); if (eq < 0) continue;
    const key = l.slice(0, eq).trim().replace(/^["']|["']$/g, ''); let rest = l.slice(eq + 1);
    const bal = (s) => (s.match(/[\[{]/g) || []).length - (s.match(/[\]}]/g) || []).length;
    while (bal(rest) > 0 && k + 1 < lines.length) rest += ' ' + stripComment(lines[++k]);
    cur[key] = parseValue(rest);
  }
  return root;
}

// ---------- Cargo.toml 依赖收集 ----------
function normDep(name, spec) {
  const d = typeof spec === 'string' ? { version: spec } : { ...spec };
  return { name: d.package ?? name, alias: name, version: d.version ?? null, features: d.features ?? [], defaultFeatures: d['default-features'] !== false, path: d.path ?? null, optional: !!d.optional };
}
const cargo = parseToml(fs.readFileSync(path.join(TAURI, 'Cargo.toml'), 'utf8'));
const segments = []; // {cond, kind, deps[]}
const addSeg = (cond, kind, tbl) => segments.push({ cond, kind, deps: Object.entries(tbl).map(([n, s]) => normDep(n, s)) });
for (const kind of ['dependencies', 'build-dependencies', 'dev-dependencies']) if (cargo[kind]) addSeg(null, kind, cargo[kind]);
for (const [cond, body] of Object.entries(cargo.target ?? {})) {
  for (const kind of ['dependencies', 'build-dependencies', 'dev-dependencies']) if (body[kind]) addSeg(cond, kind, body[kind]);
}
const patch = Object.entries(cargo.patch ?? {}).flatMap(([reg, t]) => Object.entries(t).map(([n, s]) => ({ registry: reg, name: n, ...(typeof s === 'string' ? { version: s } : s) })));

// ---------- 源码使用扫描 ----------
function walk(dir, ext, acc = []) { for (const e of fs.readdirSync(dir, { withFileTypes: true })) { const p = path.join(dir, e.name); if (e.isDirectory()) walk(p, ext, acc); else if (p.endsWith(ext)) acc.push(p); } return acc; }
const rsFiles = walk(path.join(TAURI, 'src'), '.rs');
const rsText = new Map(rsFiles.map((f) => [path.relative(TAURI, f).replaceAll('\\', '/'), fs.readFileSync(f, 'utf8')]));
const buildRs = path.join(TAURI, 'build.rs'); if (fs.existsSync(buildRs)) rsText.set('build.rs', fs.readFileSync(buildRs, 'utf8'));
function usesOf(dep) {
  const id = (dep.alias ?? dep.name).replaceAll('-', '_');
  const re = new RegExp(`(^|[^A-Za-z0-9_])${id}\\s*::|\\buse\\s+${id}\\b|extern\\s+crate\\s+${id}\\b|\\{[^}]*\\b${id}\\b[^}]*\\}\\s*;`, 'm');
  const res = [];
  for (const [f, t] of rsText) if (re.test(t)) res.push(f);
  return res;
}

// ---------- Cargo.lock ----------
const lock = parseToml(fs.readFileSync(path.join(TAURI, 'Cargo.lock'), 'utf8'));
const pkgs = lock.package ?? [];
const byName = new Map(); for (const p of pkgs) (byName.get(p.name) ?? byName.set(p.name, []).get(p.name)).push(p);
const lockedVersion = (n) => (byName.get(n) ?? []).map((p) => p.version).join(',') || null;
const depNames = (p) => (p.dependencies ?? []).map((d) => d.split(' ')[0]);
const hasDep = (p, n) => depNames(p).includes(n);

const NATIVE = ['ring', 'openssl', 'openssl-sys', 'openssl-src', 'aws-lc-rs', 'aws-lc-sys', 'libsqlite3-sys', 'libz-sys', 'libz-rs-sys', 'zstd-sys', 'bzip2-sys', 'lzma-sys', 'libgit2-sys', 'freetype-sys', 'servo-fontconfig-sys', 'expat-sys', 'libdbus-sys', 'xcb', 'x11', 'x11-dl', 'wayland-sys', 'pipewire', 'libspa-sys', 'pipewire-sys', 'webkit2gtk-sys', 'gtk-sys', 'glib-sys', 'gio-sys', 'gdk-sys', 'cairo-sys-rs', 'pango-sys', 'rusqlite', 'cmake', 'bindgen', 'cc', 'pkg-config', 'vcpkg'];
const BUILD_TOOLS = ['cc', 'cmake', 'bindgen', 'pkg-config', 'vcpkg', 'system-deps', 'autocfg'];
const sysPkgs = pkgs.filter((p) => p.name.endsWith('-sys') || p.name.endsWith('-sys-rs') || /^(links|libc)$/.test(p.name) === false && p.name.endsWith('_sys'));
const buildToolUsers = Object.fromEntries(BUILD_TOOLS.map((t) => [t, pkgs.filter((p) => hasDep(p, t)).map((p) => `${p.name}@${p.version}`)]));
const nativePresent = NATIVE.filter((n) => byName.has(n)).map((n) => ({ name: n, versions: byName.get(n).map((p) => p.version), dependents: pkgs.filter((p) => hasDep(p, n)).map((p) => p.name).slice(0, 12) }));
const interestingPrefix = /^(webkit2gtk|gtk|gdk|glib|gio|x11|xcb|wayland|libappindicator|ayatana|dbus|zbus|secret-service|objc2|core-|windows|winapi|webview2|wry|tao|tray-icon|muda|atk|pango|cairo|soup|javascriptcore|pipewire|libspa|ashpd|nix|fontconfig|freetype|servo-|core-foundation|jni|ndk|android)/;
const platformish = [...new Set(pkgs.filter((p) => interestingPrefix.test(p.name)).map((p) => p.name))].sort();

// ---------- 汇总 ----------
const rows = [];
for (const seg of segments) {
  const verdicts = Object.fromEntries(Object.keys(TARGETS).map((k) => [k, evalSection(seg.cond, TARGETS[k])]));
  for (const d of seg.deps) rows.push({ crate: d.name, alias: d.alias, kind: seg.kind, cond: seg.cond, locked: lockedVersion(d.name), requested: d.version, features: d.features, defaultFeatures: d.defaultFeatures, path: d.path, enabledOn: verdicts, usedIn: seg.kind === 'dependencies' ? usesOf(d) : [] });
}
const ohosOn = rows.filter((r) => r.enabledOn.ohos === true && r.cond !== null);
// "被误开": 条件段非空，在 ohos 为真，且在 android/ios 之一为假（桌面分段）或明确含 linux
const wrongOpen = rows.filter((r) => r.kind === 'dependencies' && r.cond && r.enabledOn.ohos === true && (r.enabledOn.android === false || r.enabledOn.ios === false) && r.enabledOn.linux === true);
// 只在 linux(gnu) 桌面开的段也会在 ohos 打开
const linuxOnlySeg = rows.filter((r) => r.kind === 'dependencies' && r.cond && /target_os\s*=\s*"linux"/.test(r.cond) && r.enabledOn.ohos === true);

// tauri 耦合点：每类给出计数与前 8 个行号
function couplingOf(t) {
  const ls = t.split(/\r?\n/);
  const pats = { "tauri::": /tauri::/, AppHandle: /AppHandle/, "State<": /State</, Window: /Window|WebviewWindow/, "tauri_plugin_": /tauri_plugin_/ };
  const r = {};
  for (const [k, re] of Object.entries(pats)) { const hits = []; let n = 0; ls.forEach((l, j) => { if (re.test(l)) { n++; if (hits.length < 8) hits.push(j + 1); } }); if (n) r[k] = { count: n, firstLines: hits }; }
  return r;
}
const vendorDirs = fs.existsSync(path.join(TAURI, 'vendor')) ? fs.readdirSync(path.join(TAURI, 'vendor')) : [];
const out = {
  generatedBy: 'tools/audit/audit-rust.mjs', target: TARGETS.ohos, package: cargo.package, rustVersion: cargo.package?.['rust-version'],
  patch, vendor: vendorDirs, segments: segments.map((s) => ({ cond: s.cond, kind: s.kind, evalOhos: evalSection(s.cond, TARGETS.ohos), deps: s.deps.map((d) => d.name) })),
  directDeps: rows,
  wrongOpenOnOhos: wrongOpen.map((r) => ({ crate: r.crate, locked: r.locked, cond: r.cond })),
  lock: { totalPackages: pkgs.length, uniqueNames: byName.size, sysPackages: sysPkgs.map((p) => `${p.name}@${p.version}`), buildToolUsers, nativePresent, platformishCrates: platformish, multiVersion: [...byName].filter(([, v]) => v.length > 1).map(([n, v]) => `${n}: ${v.map((p) => p.version).join(', ')}`) },
  srcFiles: [...rsText].map(([f, t]) => ({ file: f, lines: t.replace(/\r?\n$/, '').split('\n').length })),
  coupling: Object.fromEntries([...rsText].map(([f, t]) => [f, couplingOf(t)])),
};
fs.mkdirSync(OUT, { recursive: true });
fs.writeFileSync(path.join(OUT, 'rust-deps.json'), JSON.stringify(out, null, 2));

// ---------- Markdown ----------
const yn = (v) => (v === true ? '是' : v === false ? '否' : '?');
let md = `# Rust 依赖静态审计（脚本生成，勿手改）\n\n由 \`node tools/audit/audit-rust.mjs\` 生成。目标 cfg：\`${JSON.stringify({ ...TARGETS.ohos, _flags: undefined })}\` + \`unix\`。\n\n`;
md += `- 包：${out.package?.name}，rust-version ${out.rustVersion}；Cargo.lock 共 ${pkgs.length} 个包（${byName.size} 个不同名）。\n- [patch]：${patch.map((p) => `${p.name} → ${p.path ?? p.version}`).join('; ') || '无'}；vendor 目录：${vendorDirs.join(', ') || '无'}\n\n`;
md += `## 1. Cargo.toml 分段在 ohos 上是否为真\n\n| 分段 | kind | ohos | android | ios | linux-gnu | windows | macos | 依赖数 |\n|---|---|---|---|---|---|---|---|---|\n`;
for (const s of segments) { const e = (k) => yn(evalSection(s.cond, TARGETS[k])); md += `| ${s.cond ? '`' + s.cond.replaceAll('|', '\\|') + '`' : '(无条件)'} | ${s.kind} | **${e('ohos')}** | ${e('android')} | ${e('ios')} | ${e('linux')} | ${e('windows')} | ${e('macos')} | ${s.deps.length} |\n`; }
md += `\n## 2. 在 ohos 上被"误开"的桌面分段依赖\n\n条件段在 ohos 为真，且在 android/ios 为假、linux-gnu 为真（即靠"排除移动端"或"含 linux"打开）：\n\n| crate | 锁定版本 | 分段 |\n|---|---|---|\n`;
for (const r of wrongOpen) md += `| ${r.crate} | ${r.locked} | \`${r.cond.replaceAll('|', '\\|')}\` |\n`;
md += `\n## 3. 直接依赖（含使用位置）\n\n| crate | 锁定 | 分段(kind) | ohos | features | 使用于 src |\n|---|---|---|---|---|---|\n`;
for (const r of rows) md += `| ${r.crate}${r.alias !== r.crate ? ' (as ' + r.alias + ')' : ''} | ${r.locked ?? '—'} | ${r.cond ? '`' + r.cond.replaceAll('|', '\\|').slice(0, 70) + '`' : r.kind} | ${yn(r.enabledOn.ohos)} | ${r.features.join(',')}${r.defaultFeatures ? '' : ' (no-default)'} | ${r.usedIn.join(', ') || (r.kind === 'dependencies' ? '无直接引用' : '—')} |\n`;
md += `\n## 4. Cargo.lock 原生库线索\n\n- \`*-sys\` 包（${sysPkgs.length}）：${sysPkgs.map((p) => p.name + '@' + p.version).join(', ')}\n\n- 原生库/构建工具相关包：\n\n| 包 | 版本 | 被依赖(前12) |\n|---|---|---|\n`;
for (const n of nativePresent) md += `| ${n.name} | ${n.versions.join(',')} | ${n.dependents.join(', ')} |\n`;
md += `\n- 依赖构建工具链的包数：\n\n`;
for (const [t, u] of Object.entries(buildToolUsers)) md += `  - \`${t}\`：${u.length} 个包${u.length && u.length <= 25 ? '：' + u.join(', ') : ''}\n`;
md += `\n- 平台相关 crate 名（锁文件里出现即代表某 target 下可能编入，是否在 ohos 编入需 \`cargo tree --target aarch64-unknown-linux-ohos\` 验证，当前无 cargo，**未验证**）：\n\n  ${platformish.join(', ')}\n\n- 多版本并存：${out.lock.multiVersion.length} 个 crate\n\n## 5. src 文件行数\n\n| 文件 | 行数 |\n|---|---|\n`;
for (const f of out.srcFiles) md += `| ${f.file} | ${f.lines} |\n`;
md += '\n## 6. tauri 耦合点（计数与前 5 个行号）\n\n| 文件 | tauri:: | AppHandle | State< | Window | tauri_plugin_ |\n|---|---|---|---|---|---|\n';
for (const [f, c] of Object.entries(out.coupling)) {
  const cell = (k) => (c[k] ? `${c[k].count} (L${c[k].firstLines.slice(0, 5).join(',')})` : '—');
  md += `| ${f} | ${cell('tauri::')} | ${cell('AppHandle')} | ${cell('State<')} | ${cell('Window')} | ${cell('tauri_plugin_')} |\n`;
}
fs.writeFileSync(path.join(OUT, 'rust-deps.md'), md);
console.log(`ok: ${rows.length} dep rows, ${pkgs.length} lock packages, wrongOpen=${wrongOpen.length}`);

