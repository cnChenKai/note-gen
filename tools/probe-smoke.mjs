// Host smoke test for the ArkWeb probe page (not a device result): run probes/arkweb rawfile/web/probe/index.html
// in headless Chrome via CDP and print every "[PROBE]" console line until "DONE probe" or 180 s.
// Usage: node tools/probe-smoke.mjs <http://127.0.0.1:PORT/probe/index.html>   (serve rawfile/web on loopback first)
import { spawn } from 'node:child_process';
import { mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const url = process.argv[2];
const chrome = 'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe';
const port = 9333;
const proc = spawn(chrome, ['--headless=new', '--disable-gpu', '--no-first-run', `--remote-debugging-port=${port}`, '--remote-allow-origins=*',
  `--user-data-dir=${mkdtempSync(join(tmpdir(), 'probe-'))}`, 'about:blank'], { stdio: 'ignore' });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let targets;
for (let i = 0; i < 50 && !targets; i++) {
  await sleep(200);
  try { targets = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json(); } catch { /* not up yet */ }
}
const page = targets.find((t) => t.type === 'page');
const ws = new WebSocket(page.webSocketDebuggerUrl);
let id = 0;
const send = (method, params = {}) => ws.send(JSON.stringify({ id: ++id, method, params }));
const finish = (code) => { try { ws.close(); } catch { /* ignore */ } proc.kill(); process.exit(code); };
ws.onerror = (e) => console.log('WS ERROR ' + (e.message || e.type));
ws.onopen = () => { send('Runtime.enable'); send('Page.navigate', { url }); };
ws.onmessage = (ev) => {
  const m = JSON.parse(ev.data);
  if (m.method === 'Runtime.consoleAPICalled') {
    const text = m.params.args.map((a) => a.value ?? a.description ?? '').join(' ');
    if (text.startsWith('[PROBE] ')) {
      console.log(text.slice(0, 400));
      if (text === '[PROBE] DONE probe') setTimeout(() => finish(0), 3000);
    }
  } else if (m.method === 'Runtime.exceptionThrown') {
    console.log('EXCEPTION ' + JSON.stringify(m.params.exceptionDetails).slice(0, 400));
  }
};
setTimeout(() => { console.log('TIMEOUT'); finish(1); }, 180000);
