// 任务 C 的补充统计（移动端对桌面模块的引用、响应式/触摸/Store 使用面），读 upstream/src，输出到控制台。用法: node tools/audit/stats-modules.mjs
import fs from 'node:fs';
import path from 'node:path';
const SRC = path.resolve('upstream/src');
function walk(d, o = []) { for (const e of fs.readdirSync(d, { withFileTypes: true })) { const f = path.join(d, e.name); if (e.isDirectory()) walk(f, o); else if (/\.tsx?$/.test(e.name)) o.push(f); } return o; }
const files = walk(SRC).map(f => path.relative(SRC, f).split(path.sep).join('/'));
const read = f => fs.readFileSync(path.join(SRC, f), 'utf8');
const mobCore = new Set(); let mobFiles = 0, mobImportsCore = 0;
for (const f of files.filter(f => f.startsWith('app/mobile/'))) {
  mobFiles++; const t = read(f);
  const m = t.match(/from ['"]@\/(app\/core|components|stores|lib|db|hooks)\/[^'"]+['"]/g) || [];
  const core = m.filter(x => x.includes('@/app/core/'));
  if (core.length) { mobImportsCore++; core.forEach(x => mobCore.add(x.replace(/from ['"]@\/app\/core\//, '').replace(/['"]/g, ''))); }
}
console.log('mobile files', mobFiles, 'importing app/core', mobImportsCore, 'distinct core modules', mobCore.size);
const mods = {}; for (const m of mobCore) { const k = m.split('/').slice(0, 2).join('/'); mods[k] = (mods[k] || 0) + 1; }
console.log(JSON.stringify(mods));
const cnt = (re) => files.filter(f => re.test(read(f))).length;
console.log('isMobileDevice() files', cnt(/isMobileDevice\(/), '| useIsMobile() files', cnt(/useIsMobile\(/), '| useIsMobileApp files', cnt(/useIsMobileApp\(/));
console.log('Store.load files', cnt(/Store\.load\(/));
console.log('touch files', files.filter(f => /onTouch(Start|Move|End)|touchstart|touchmove/.test(read(f))).join(' '));
console.log('keyboard (ctrl/meta/keydown) files', cnt(/\.(metaKey|ctrlKey)|addEventListener\(['"]keydown/));
console.log('pages/layouts', files.filter(f => /^app\/.*(page|layout)\.tsx$/.test(f)).length);
console.log('useSearchParams files', cnt(/useSearchParams\(/), '| dynamic route dirs', files.filter(f => /\[[^\]]+\]/.test(f)).length);
console.log('responsive-* components users', cnt(/from ['"]@\/components\/responsive-(dialog|select|popover|action-menu)['"]/));
console.log('ui/drawer users', cnt(/components\/ui\/drawer/), '| ui/dialog users', cnt(/components\/ui\/dialog/));

