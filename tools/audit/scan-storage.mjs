#!/usr/bin/env node
// 扫描上游源码的 plugin-store 用法(Store.load 文件名、get/set/delete/has 键)与浏览器存储(localStorage/sessionStorage/indexedDB/cookie)。
// 用法: node tools/audit/scan-storage.mjs [upstreamDir]   (Node >= 22, 仅标准库)
// 输出: docs/audit/store-keys.md
// 限制(shortcut): 正则启发式, 不做类型/数据流分析:
//  - Store 文件名: 字面量, 或同名 const 常量(全仓库范围解析); 其它变量标为 <var X>。
//  - 键: 只统计"变量名含 store/Store/recovery/journal/proof/cache 等"的 .get/.set/.delete/.has 调用;
//    键归属到的 store 文件 = 同一源文件里出现过的 Store.load 文件名集合(可能多报), 需人工复核。
//  - 动态键(模板串/变量)标为 <dynamic ...>, 常量键会被解析。
// 何时升级: 若要精确归属, 改用 TypeScript compiler API 做符号解析。
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..')
const up = path.resolve(process.argv[2] ?? path.join(root, 'upstream'))
const outDir = path.join(root, 'docs', 'audit')

function* walk(d) {
  for (const e of fs.readdirSync(d, { withFileTypes: true })) {
    const p = path.join(d, e.name)
    if (e.isDirectory()) { if (e.name !== 'node_modules') yield* walk(p) } else yield p
  }
}
const rel = f => path.relative(up, f).replace(/\\/g, '/')
const lineOf = (t, i) => t.slice(0, i).split('\n').length

const files = [...walk(path.join(up, 'src'))].filter(f => /\.(ts|tsx)$/.test(f)).map(f => ({ f, t: fs.readFileSync(f, 'utf8') }))
// 全局字符串常量表 (const NAME = 'literal')
const consts = new Map()
for (const { t } of files) for (const m of t.matchAll(/\bconst\s+([A-Z][A-Z0-9_]*)\s*(?::\s*string)?\s*=\s*(['"`])([^'"`$\n]*)\2/g)) if (!consts.has(m[1])) consts.set(m[1], m[3])

const loads = []
const keyOps = []
const browser = []
const KEYISH = '(?:[A-Za-z_]*[sS]tore[A-Za-z_]*|recovery|journal|proofs?|cache|settings|syncStore|s)'
for (const { f, t } of files) {
  const fileLoads = []
  for (const m of t.matchAll(/\b(?:Store\.load|load)\(\s*(?:(['"`])([^'"`\n]+\.(?:json|dat))\1|([A-Za-z_][\w.]*))/g)) {
    let name = m[2]
    if (!name) {
      if (!/^[A-Z][A-Z0-9_]*$/.test(m[3]) && !/(store|file|path)/i.test(m[3])) continue
      name = consts.get(m[3]) ?? `<var ${m[3]}>`
    }
    // 排除非 plugin-store 的 load(): 必须出现 plugin-store 导入, 或写作 Store.load
    if (!/Store\.load\(/.test(m[0]) && !/plugin-store/.test(t)) continue
    loads.push({ file: rel(f), line: lineOf(t, m.index), name })
    fileLoads.push(name)
  }
  const stores = [...new Set(fileLoads)]
  const kre = new RegExp(`\\b${KEYISH}\\.(get|set|delete|has)(?:<[^>]*>)?\\(\\s*(?:(['"\`])([^'"\`]*)\\2|([A-Za-z_][\\w.]*))`, 'g')
  for (const m of t.matchAll(kre)) {
    let key = m[3]
    if (key === undefined) key = consts.has(m[4]) ? consts.get(m[4]) : `<dynamic ${m[4]}>`
    else if (key.includes('${')) key = `<template ${key}>`
    keyOps.push({ file: rel(f), line: lineOf(t, m.index), op: m[1], key, stores })
  }
  const bre = /\b(localStorage|sessionStorage|indexedDB)\b(?:\s*\??\.\s*(getItem|setItem|removeItem|clear|key|length|open|deleteDatabase))?(?:\(\s*(?:(['"`])([^'"`]*)\3|([A-Za-z_][\w.]*)))?/g
  for (const m of t.matchAll(bre)) {
    const lineStart = t.lastIndexOf('\n', m.index) + 1
    const text = t.slice(lineStart, t.indexOf('\n', m.index)).trim().slice(0, 140)
    if (/^(\/\/|\*|\/\*)/.test(text)) continue
    const key = m[4] ?? (m[5] ? (consts.has(m[5]) ? consts.get(m[5]) : `<dynamic ${m[5]}>`) : '')
    browser.push({ file: rel(f), line: lineOf(t, m.index), api: m[1], op: m[2] ?? '', key, text })
  }
  for (const m of t.matchAll(/document\.cookie\s*=/g)) browser.push({ file: rel(f), line: lineOf(t, m.index), api: 'cookie', op: 'set', key: '', text: t.slice(t.lastIndexOf('\n', m.index) + 1, t.indexOf('\n', m.index)).trim().slice(0, 140) })
}

const md = []
md.push('# 键值存储与浏览器存储扫描（自动生成）', '', '由 `tools/audit/scan-storage.mjs` 生成。启发式扫描，归属与键需人工复核（见脚本头部限制说明）。', '')
md.push('## 1. plugin-store 文件（TS 侧 `Store.load(...)`）', '', '| 文件名 | 出现次数 | 位置(前 8) |', '|---|---|---|')
for (const [n, arr] of [...Map.groupBy(loads, x => x.name)].sort((a, b) => b[1].length - a[1].length || String(a[0]).localeCompare(b[0]))) {
  md.push(`| \`${n}\` | ${arr.length} | ${arr.slice(0, 8).map(x => `${x.file}:${x.line}`).join('<br>')}${arr.length > 8 ? '<br>…' : ''} |`)
}
const byKey = Map.groupBy(keyOps, x => x.key)
md.push('', `## 2. plugin-store 键（共 ${byKey.size} 个不同键，${keyOps.length} 处调用）`, '', '| 键 | 操作 | 同文件加载的 store | 位置(前 3) |', '|---|---|---|---|')
for (const [k, arr] of [...byKey].sort((a, b) => String(a[0]).localeCompare(String(b[0])))) {
  const ops = [...new Set(arr.map(a => a.op))].join('/')
  const st = [...new Set(arr.flatMap(a => a.stores))].join(', ') || '?'
  md.push(`| \`${String(k).replace(/\|/g, '\\|')}\` | ${ops} | ${st} | ${arr.slice(0, 3).map(x => `${x.file}:${x.line}`).join('<br>')}${arr.length > 3 ? `<br>…共 ${arr.length} 处` : ''} |`)
}
md.push('', '## 3. 浏览器存储（localStorage / sessionStorage / indexedDB / cookie）', '', '| API | 操作 | 键 | 位置 | 代码行 |', '|---|---|---|---|---|')
for (const b of browser) md.push(`| ${b.api} | ${b.op} | \`${b.key}\` | ${b.file}:${b.line} | \`${b.text.replace(/\|/g, '\\|')}\` |`)
fs.mkdirSync(outDir, { recursive: true })
fs.writeFileSync(path.join(outDir, 'store-keys.md'), md.join('\n') + '\n')
console.log(`storeFiles=${new Set(loads.map(l => l.name)).size} storeLoadSites=${loads.length} distinctKeys=${byKey.size} keyOps=${keyOps.length} browserSites=${browser.length}`)
