// V-04 JS-side reference vectors (run: node core-v04/tests/gen_js.mjs > core-v04/tests/js_vectors.json).
// The NoteGen frontend runs in a JS engine (WebView2 on desktop, ArkWeb on HarmonyOS), so these
// vectors record what JS itself computes, for the Rust core to match.

// 1) toLowerCase for every Unicode scalar value that changes. Rust str::to_lowercase must agree,
//    because outbox.ts compares a JS-lowercased path with the Rust `caseFolded` column.
const lower = [];
for (let cp = 0; cp <= 0x10ffff; cp++) {
  if (cp >= 0xd800 && cp <= 0xdfff) continue;
  const ch = String.fromCodePoint(cp);
  const lo = ch.toLowerCase();
  if (lo !== ch) lower.push([cp, lo]);
}
// Context-sensitive cases (Final_Sigma) and mixed scripts.
const contextual = ['ΟΔΟΣ', 'Σ', 'ΑΣ.md', 'ΑΣΑ', 'Σ/ΑΣ', 'İstanbul', 'ẞ', 'ǅ', 'Ω/ΚΑΣ ΤΕΣ', 'NoteGen/ΣΗΜΕΙΩΣΕΙΣ.md']
  .map(s => [s, s.toLowerCase()]);

// 2) outbox.ts:716 casefold expression, applied to portable paths.
const outboxCasefold = p => p.normalize('NFC').replaceAll('\\', '/').split('/')
  .filter(part => part && part !== '.').join('/').toLowerCase();
const paths = ['Notes/Hello.md', 'notes\\ÄÖÜ\\Straße.md', 'Ελληνικά/ΟΔΟΣ.md', 'İ/I.md', 'a//b/./C.md', 'Café.md', 'Cafe\u0301.md', '中文/大写ABC.md']
  .map(p => [p, outboxCasefold(p)]);

// 3) Embeddings: JSON text the frontend sends (`JSON.stringify`) and the exact f64 LE bytes.
let state = 0x9e3779b97f4a7c15n;
const next64 = () => { state ^= state << 13n; state &= (1n << 64n) - 1n; state ^= state >> 7n; state ^= state << 17n; state &= (1n << 64n) - 1n; return state; };
const buf = new DataView(new ArrayBuffer(8));
const randomBitsDouble = () => { for (;;) { buf.setBigUint64(0, next64(), true); const v = buf.getFloat64(0, true); if (Number.isFinite(v)) return v; } };
const unit = () => Number(next64() >> 11n) / 2 ** 53 * 2 - 1;
const special = [0, -0, 1, -1, 0.1, 0.2, 0.30000000000000004, 1e-300, 5e-324, 2.2250738585072014e-308, 1.7976931348623157e308, 123456789.12345679, 1 / 3];
const hex = arr => { const b = new DataView(new ArrayBuffer(arr.length * 8)); arr.forEach((v, i) => b.setFloat64(i * 8, v, true)); return Buffer.from(b.buffer).toString('hex'); };
const sets = [special, Array.from({ length: 2000 }, randomBitsDouble), Array.from({ length: 1536 }, unit)];
// Bytes are taken from what JSON carries: JSON.stringify(-0) is "0", so -0 arrives as +0.
const embeddings = sets.map(arr => { const json = JSON.stringify(arr); return { json, le_hex: hex(JSON.parse(json)) }; });

// 4) Cosine with the same operation order as vector_search.rs.
const cosine = (q, v) => {
  const qn = Math.sqrt(q.reduce((s, n) => s + n * n, 0));
  let dot = 0, norm = 0;
  for (let i = 0; i < v.length; i++) { dot += v[i] * q[i]; norm += v[i] * v[i]; }
  return qn === 0 || norm === 0 ? 0 : dot / (qn * Math.sqrt(norm));
};
const q = Array.from({ length: 1536 }, unit);
const cos = { query_json: JSON.stringify(q), stored_le_hex: embeddings[2].le_hex, value: cosine(q, sets[2]) };

console.log(JSON.stringify({
  generator: `node ${process.version} unicode ${process.versions.unicode} icu ${process.versions.icu}`,
  lower, contextual, paths, embeddings, cosine: cos,
}));
