// 扫描 upstream/out（Next 静态导出）里出现的外部主机名，用于判断"基础笔记功能是否真正离线可用"。
// 用法: node tools/audit/scan-out-hosts.mjs   → docs/audit/out-hosts.md
// 只做字符串扫描：出现 ≠ 启动时请求。判断是否启动即请求需另读代码（见 ARCHITECTURE.md 条目 3）。
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const out = path.join(root, 'upstream', 'out');
if (!fs.existsSync(out)) { console.error('先在 upstream 里执行 pnpm build'); process.exit(1); }

const hosts = new Map(); // host -> {count, files:Set, sample}
let files = 0, bytes = 0;
const re = /https?:\/\/([a-z0-9][a-z0-9.-]*\.[a-z]{2,}|localhost|127\.0\.0\.1)(?::\d+)?([^\s"'`)\\<>]{0,60})/gi;
(function walk(d) {
  for (const e of fs.readdirSync(d, { withFileTypes: true })) {
    const f = path.join(d, e.name);
    if (e.isDirectory()) { walk(f); continue; }
    if (!/\.(html|js|css|txt|json|mjs)$/.test(e.name)) continue;
    const t = fs.readFileSync(f, 'utf8');
    files++; bytes += t.length;
    for (const m of t.matchAll(re)) {
      const h = m[1].toLowerCase();
      const r = hosts.get(h) ?? { count: 0, files: new Set(), sample: m[0] };
      r.count++; r.files.add(path.relative(out, f).replaceAll('\\', '/'));
      hosts.set(h, r);
    }
  }
})(out);

const rows = [...hosts.entries()].sort((a, b) => b[1].count - a[1].count);
const lines = [
  '# upstream/out 中出现的外部主机名（字符串扫描）', '',
  `扫描 ${files} 个文本文件，${(bytes / 1e6).toFixed(1)} MB。出现 ≠ 启动时请求；用于缩小人工核对范围。`, '',
  '| 主机 | 出现次数 | 示例 | 出现在（最多 3 个文件） |', '|---|---|---|---|',
  ...rows.map(([h, r]) => `| ${h} | ${r.count} | \`${r.sample.slice(0, 80)}\` | ${[...r.files].slice(0, 3).join('<br>')} |`),
  '',
];
fs.writeFileSync(path.join(root, 'docs', 'audit', 'out-hosts.md'), lines.join('\n'), 'utf8');
console.log(`hosts: ${rows.length}`);
