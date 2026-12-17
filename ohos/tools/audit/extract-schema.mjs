#!/usr/bin/env node
// 从上游源码抽取所有 CREATE TABLE/INDEX/VIRTUAL TABLE/TRIGGER 与 ALTER TABLE 语句。
// 用法: node tools/audit/extract-schema.mjs [upstreamDir]   (Node >= 22, 仅标准库)
// 输出: docs/audit/schema.sql, docs/audit/schema-summary.md
// 限制(shortcut): 正则+字符串边界启发式，不是 SQL 解析器；含 ${...} 插值的语句原样保留并标注 [dynamic]。
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..')
const up = path.resolve(process.argv[2] ?? path.join(root, 'upstream'))
const outDir = path.join(root, 'docs', 'audit')
const SCAN = [['src', ['.ts', '.tsx']], ['src-tauri/src', ['.rs']]]
const RE = /\b(create\s+(?:virtual\s+|unique\s+|temp(?:orary)?\s+)?(?:table|index|trigger|view)|alter\s+table)\b/gi

function* walk(d) {
  for (const e of fs.readdirSync(d, { withFileTypes: true })) {
    const p = path.join(d, e.name)
    if (e.isDirectory()) { if (e.name !== 'node_modules') yield* walk(p) } else yield p
  }
}


// 在一个字符串块内只取第一条语句: 触发器截到 begin..end; 其余截到括号深度为 0 的第一个分号。
function cutStatement(s) {
  if (/^create\s+trigger/i.test(s)) {
    const m = /\bbegin\b[\s\S]*?;\s*end\b\s*;?/i.exec(s)
    return m ? s.slice(0, m.index + m[0].length) : s
  }
  let depth = 0, q = null
  for (let i = 0; i < s.length; i++) {
    const c = s[i]
    if (q) { if (c === q) q = null; continue }
    if (c === "'") q = c
    else if (c === '(') depth++
    else if (c === ')') depth--
    else if (c === ';' && depth <= 0) return s.slice(0, i)
  }
  return s
}
const stmts = []
for (const [sub, exts] of SCAN) {
  const base = path.join(up, sub)
  if (!fs.existsSync(base)) continue
  for (const f of walk(base)) {
    if (!exts.includes(path.extname(f))) continue
    const text = fs.readFileSync(f, 'utf8')
    const isRs = f.endsWith('.rs')
    RE.lastIndex = 0
    let m
    while ((m = RE.exec(text))) {
      const start = m.index
      const before = text.slice(0, start)
      let end
      if (isRs) {
        // 原始字符串 r#"..."# 或普通字符串
        const e1 = [text.indexOf('"#', start), text.indexOf('";', start), text.indexOf('",', start), text.indexOf('")', start)].filter(x => x >= 0)
        end = Math.min(...e1, text.length)
      } else {
        const inTpl = (before.match(/`/g) || []).length % 2 === 1
        if (inTpl) end = text.indexOf('`', start)
        else {
          const eol = text.indexOf('\n', start)
          const line = text.slice(start, eol < 0 ? text.length : eol)
          const q = line.search(/['"]\s*[,)\]}]?\s*$/)
          end = start + (q >= 0 ? q : line.length)
        }
        if (end < 0) end = text.length
      }
      const sql = cutStatement(text.slice(start, end).replace(/\r/g, '')).trim()
      const line = before.split('\n').length
      // 跳过非 SQL 的文字提及（注释/文档里出现 "create table" 但无标识符）
      if (!/^(create|alter)\s+\S+(\s+\S+)+/i.test(sql)) continue
      stmts.push({ file: path.relative(up, f).replace(/\\/g, '/'), line, sql, dynamic: sql.includes('${') })
    }
  }
}
stmts.sort((a, b) => a.file.localeCompare(b.file) || a.line - b.line)

fs.mkdirSync(outDir, { recursive: true })
fs.writeFileSync(
  path.join(outDir, 'schema.sql'),
  `-- 自动生成: tools/audit/extract-schema.mjs  (上游: ${up})\n-- 每条语句前注释为 文件:行号。语句按源码原样抽取(未执行), [dynamic] 表示含 \${} 插值。\n\n` +
    stmts.map(s => `-- ${s.file}:${s.line}${s.dynamic ? ' [dynamic]' : ''}\n${s.sql.replace(/;?\s*$/, ';')}\n`).join('\n')
)

function splitTop(body) {
  const parts = []; let depth = 0, cur = ''
  for (const ch of body) {
    if (ch === '(') depth++
    if (ch === ')') depth--
    if (ch === ',' && depth === 0) { parts.push(cur.trim()); cur = '' } else cur += ch
  }
  if (cur.trim()) parts.push(cur.trim())
  return parts
}

const lines = ['# Schema 摘要（自动生成）', '', '由 `tools/audit/extract-schema.mjs` 生成；完整语句见 `schema.sql`。', '']
const tables = stmts.filter(s => /^create\s+(virtual\s+|temp(?:orary)?\s+)?table/i.test(s.sql))
lines.push('## 表', '', '| 表 | 类型 | 文件:行 | 字段/定义 |', '|---|---|---|---|')
for (const s of tables) {
  const mm = /^create\s+(?:temp(?:orary)?\s+)?(virtual\s+)?table\s+(?:if\s+not\s+exists\s+)?([^\s(]+)\s*(?:using\s+(\w+))?\s*\(([\s\S]*)\)\s*(?:without\s+rowid)?\s*$/i.exec(s.sql.replace(/;\s*$/, ''))
  const name = mm?.[2] ?? '?'
  const kind = mm?.[1] ? `virtual(${mm[3] ?? '?'})` : 'table'
  const cols = mm ? splitTop(mm[4]).map(c => c.replace(/\s+/g, ' ')).join('<br>') : '(未解析)'
  lines.push(`| \`${name}\`${s.dynamic ? ' [dynamic]' : ''} | ${kind} | ${s.file}:${s.line} | ${cols.replace(/\|/g, '\\|')} |`)
}
for (const [title, re] of [['索引', /^create\s+(unique\s+)?index/i], ['触发器', /^create\s+trigger/i], ['视图', /^create\s+(temp(orary)?\s+)?view/i], ['ALTER TABLE', /^alter\s+table/i]]) {
  lines.push('', `## ${title}`, '', '| 文件:行 | 语句 |', '|---|---|')
  for (const s of stmts.filter(x => re.test(x.sql))) lines.push(`| ${s.file}:${s.line} | \`${s.sql.replace(/\s+/g, ' ').replace(/\|/g, '\\|')}\` |`)
}
fs.writeFileSync(path.join(outDir, 'schema-summary.md'), lines.join('\n') + '\n')
console.log(`statements=${stmts.length} tables=${tables.length} -> ${outDir}`)




