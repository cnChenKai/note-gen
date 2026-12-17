// Evaluate JavaScript in the app's page over ArkWeb DevTools (diagnostics build only: setWebDebuggingAccess).
// Prerequisite: tools/emu/devtools.ps1 forwarded tcp:9222 to webview_devtools_remote_<pid>
// (「使用DevTools工具调试前端页面」 hdc fport, web-debugging-with-devtools, API 26.0.0).
//   node tools/emu/cdp.mjs "<expression>"            prints the JSON value (Promises are awaited)
//   node tools/emu/cdp.mjs --file <script.js>
//   node tools/emu/cdp.mjs --type "<text>"            Input.insertText into the focused element
//   node tools/emu/cdp.mjs --tap <x> <y>              touch tap at CSS px
// Uses the global WebSocket of Node >= 22 (the Command Line Tools ship Node 24).
import { readFileSync } from 'node:fs';

const port = process.env.CDP_PORT || '9222';
const list = await (await fetch(`http://127.0.0.1:${port}/json`)).json();
const page = list.find((t) => t.type === 'page' && t.url.startsWith('https://appassets.local'));
if (!page) {
  console.error('no appassets.local page target');
  process.exit(2);
}
const ws = new WebSocket(page.webSocketDebuggerUrl);
let id = 0;
const pending = new Map();
ws.onmessage = (m) => {
  const msg = JSON.parse(m.data);
  if (msg.id && pending.has(msg.id)) {
    pending.get(msg.id)(msg);
    pending.delete(msg.id);
  }
};
await new Promise((r, j) => {
  ws.onopen = r;
  ws.onerror = j;
});
function send(method, params = {}) {
  return new Promise((r) => {
    const i = ++id;
    pending.set(i, r);
    ws.send(JSON.stringify({ id: i, method, params }));
  });
}
const timer = setTimeout(() => {
  console.error('timeout');
  process.exit(3);
}, Number(process.env.CDP_TIMEOUT_MS || 30000));

const args = process.argv.slice(2);
let out;
if (args[0] === '--type') {
  out = await send('Input.insertText', { text: args[1] });
} else if (args[0] === '--tap') {
  const x = Number(args[1]);
  const y = Number(args[2]);
  await send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x, y }] });
  out = await send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
} else {
  const expression = args[0] === '--file' ? readFileSync(args[1], 'utf8') : args[0];
  out = await send('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true });
}
clearTimeout(timer);
ws.close();
if (out.result && out.result.exceptionDetails) {
  console.log(JSON.stringify({ exception: out.result.exceptionDetails.exception?.description || out.result.exceptionDetails.text }));
  process.exit(1);
}
const v = out.result && out.result.result ? out.result.result.value : out.result;
console.log(typeof v === 'string' ? v : JSON.stringify(v));
