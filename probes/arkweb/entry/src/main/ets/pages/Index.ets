// V-05 / V-06 / V-07 / V-08 ArkWeb probe (NoteGen-Harmony). Separate from the harmony/ prototype.
// Every platform API used here was checked for API 26.0.0 via huawei-dev-knowledge MCP (copies in docs/audit/mcp-docs/):
//   Web attributes javaScriptAccess, domStorageAccess (off unless set), fileAccess (off by default from API 12),
//     javaScriptProxy (object injected into ALL frames incl. iframes; params cannot be updated), javaScriptOnDocumentStart
//     https://developer.huawei.com/consumer/cn/doc/harmonyos-references/arkts-basic-components-web-attributes
//   Web events onInterceptRequest, onLoadIntercept (sync, before navigation, true = block, no loadUrl inside),
//     onConsole (return true = not printed to hilog again), onPageEnd (main frame only), onRenderExited
//     https://developer.huawei.com/consumer/cn/doc/harmonyos-references/arkts-basic-components-web-events
//   WebResourceResponse: set fields, then setResponseIsReady(true); a non-null response stops the load
//     https://developer.huawei.com/consumer/cn/doc/harmonyos-references/arkts-basic-components-web-webresourceresponse
//     https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/web-white-screen
//   javaScriptProxy permission JSON; a methodList method may return a Promise (asyncMethodList gives no return value, C3)
//     https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/web-in-page-app-function-invoking
//     https://developer.huawei.com/consumer/cn/doc/harmonyos-references/arkts-apis-webview-webviewcontroller
//       (a method with its own list: final list = object list ∩ method list)
//   createWebMessagePorts / postMessage / WebMessagePort.onMessageEvent / postMessageEvent (string | ArrayBuffer)
//     https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/web-app-page-data-channel
//     https://developer.huawei.com/consumer/cn/doc/harmonyos-references/arkts-apis-webview-webmessageport
//   resourceManager.getRawFileContentSync(path relative to rawfile, no leading "/")
//     https://developer.huawei.com/consumer/cn/doc/harmonyos-references/js-apis-resource-manager
//   getUIContext().getHostContext() as UIAbilityContext: same as probes/v03-napi (app-sandbox-directory example)
import { webview } from '@kit.ArkWeb';
import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
// V-05 package size: rawfile is stored uncompressed in the HAP (packing-tool: files outside --lib-path are not
// compressed), so the real frontend ships as rawfile/web.zip and is unpacked once into the sandbox.
// 依据（API 26.0.0, huawei-dev-knowledge MCP）:
//   「rawfile目录文件读取与访问常见问题」方案二 getRawFd → 复制到沙箱 → zlib.decompressFile
//     https://developer.huawei.com/consumer/cn/doc/harmonyos-faqs/core-file-kit-faq-0003
//   zlib.decompressFile：inFile/outFile 必须是沙箱路径，不能含 "../"，压缩包内条目也不能含 "../"
//     https://developer.huawei.com/consumer/cn/doc/harmonyos-references/js-apis-zlib
//   fileIo openSync/readSync/writeSync/statSync/accessSync/mkdirSync/unlinkSync（签名见 SDK @ohos.file.fs.d.ts）
//     https://developer.huawei.com/consumer/cn/doc/harmonyos-references/js-apis-file-fs
import { fileIo as fs } from '@kit.CoreFileKit';
import { zlib } from '@kit.BasicServicesKit';

const ORIGIN: string = 'https://appassets.local';
const EVIL: string = 'https://evil.local';
const SELF_RULE: string = '{"scheme":"https","host":"appassets.local","port":"","path":""}';
// Object level: only our origin. `denied` gets its own list (evil.local only), so its final list is empty (∩).
const PERMISSION: string = '{"javascriptProxyPermission":{"urlPermissionList":[' + SELF_RULE + '],' +
  '"methodList":[{"methodName":"denied","urlPermissionList":[{"scheme":"https","host":"evil.local","port":"","path":""}]}]}}';

const MIME: Map<string, string> = new Map([
  ['html', 'text/html'], ['js', 'text/javascript'], ['mjs', 'text/javascript'], ['css', 'text/css'],
  ['json', 'application/json'], ['txt', 'text/plain'], ['png', 'image/png'], ['jpg', 'image/jpeg'],
  ['svg', 'image/svg+xml'], ['ico', 'image/x-icon'], ['woff', 'font/woff'], ['woff2', 'font/woff2'],
  ['ttf', 'font/ttf'], ['wasm', 'application/wasm'], ['webp', 'image/webp'], ['gif', 'image/gif'], ['md', 'text/markdown']
]);
const CALLS: Map<string, number> = new Map<string, number>();

interface RawFdInfo {
  fd: number;
  offset: number;
  length: number;
}

// Registered object: methods only (the doc says properties are not supported), so state lives outside.
class ProbeBridge {
  ping(): string {
    return 'pong';
  }

  echo(s: string): Promise<string> {
    return Promise.resolve(s);
  }

  denied(): string {
    return 'SHOULD-NOT-RUN';
  }

  // Same shape the harmony/ shim expects: call(cmd, argsJson) -> Promise<'{"ok":..}' | '{"err":..}'>.
  call(cmd: string, argsJson: string): Promise<string> {
    CALLS.set(cmd, (CALLS.get(cmd) ?? 0) + 1);
    return Promise.resolve('{"err":' + JSON.stringify('probe: ' + cmd + ' not implemented') + '}');
  }
}

function mimeOf(path: string): string {
  const i = path.lastIndexOf('.');
  return MIME.get(i >= 0 ? path.substring(i + 1).toLowerCase() : '') ?? 'application/octet-stream';
}

function response(code: number, reason: string, mime: string, data: string | ArrayBuffer): WebResourceResponse {
  const r = new WebResourceResponse();
  r.setResponseData(data);
  r.setResponseMimeType(mime);
  // Device run 1: WebAssembly.instantiateStreaming said 'Incorrect response MIME type' with only
  // setResponseMimeType, so also send Content-Type explicitly (setResponseHeader, Header{headerKey, headerValue},
  // arkts-basic-components-web-webresourceresponse, API 26.0.0). UNVERIFIED until run 2.
  r.setResponseHeader([{ headerKey: 'Content-Type', headerValue: mime }]);
  r.setResponseEncoding('utf-8');
  r.setResponseCode(code);
  r.setReasonMessage(reason);
  r.setResponseIsReady(true);
  return r;
}

@Entry
@Component
struct Index {
  @State lines: string[] = [];
  private controller: webview.WebviewController = new webview.WebviewController();
  private ctx: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  private bridge: ProbeBridge = new ProbeBridge();
  private scripts: ScriptItem[] = [];
  private ports: webview.WebMessagePort[] = [];
  private allowEvilMain: boolean = false;
  private webRoot: string = '';
  private phase: string = 'probe';
  private served: number = 0;
  private notFound: string[] = [];
  private external: string[] = [];
  private phaseStart: number = 0;

  aboutToAppear(): void {
    try {
      const shim = this.ctx.resourceManager.getRawFileContentSync('shim/tauri-shim.js');
      this.scripts = [{ script: new util.TextDecoder('utf-8').decodeToString(shim), scriptRules: [ORIGIN] }];
    } catch (e) {
      this.add('SHIM missing ' + JSON.stringify(e));
    }
    this.phaseStart = Date.now();
  }

  private add(line: string): void {
    this.lines = this.lines.concat([line]);
    // shortcut: 800-char pieces so long JSON survives the per-line log limit (same as V-03).
    for (let i = 0; i < line.length; i += 800) {
      console.info('[PROBE] ' + (i / 800) + ' ' + line.substring(i, i + 800));
    }
  }

  private readRaw(rel: string): Uint8Array | undefined {
    try {
      return this.ctx.resourceManager.getRawFileContentSync('web/' + rel);
    } catch (e) {
      return this.readSandbox(rel);
    }
  }

  // Unpacked frontend under filesDir/web (rel was checked for ".." by fromRaw).
  private readSandbox(rel: string): Uint8Array | undefined {
    const path = this.webRoot + '/' + rel;
    try {
      if (this.webRoot === '' || !fs.accessSync(path) || !fs.statSync(path).isFile()) {
        return undefined;
      }
      const buf = new ArrayBuffer(fs.statSync(path).size);
      const f = fs.openSync(path, fs.OpenMode.READ_ONLY);
      try {
        fs.readSync(f.fd, buf);
      } finally {
        fs.closeSync(f);
      }
      return new Uint8Array(buf);
    } catch (e) {
      return undefined;
    }
  }

  // Copy rawfile/web.zip to tempDir, unpack into filesDir/web. Returns false when the build has no frontend.
  // shortcut: a marker with the zip length decides "already unpacked"; switch to a content hash when real
  // releases ship frontend updates.
  private async unpackFrontend(): Promise<boolean> {
    const dst = this.ctx.filesDir + '/web';
    let raw: RawFdInfo;
    try {
      const d = this.ctx.resourceManager.getRawFdSync('web.zip');
      raw = { fd: d.fd, offset: d.offset, length: d.length };
    } catch (e) {
      return false;
    }
    const marker = dst + '/.unpacked-' + raw.length;
    if (fs.accessSync(marker)) {
      this.ctx.resourceManager.closeRawFdSync('web.zip');
      this.webRoot = dst;
      this.add('V05 frontend already unpacked (zip ' + raw.length + ' B)');
      return true;
    }
    const t0 = Date.now();
    const tmp = this.ctx.tempDir + '/web.zip';
    const out = fs.openSync(tmp, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
    const buf = new ArrayBuffer(1024 * 1024);
    let done = 0;
    try {
      while (done < raw.length) {
        const n = fs.readSync(raw.fd, buf, { offset: raw.offset + done, length: Math.min(buf.byteLength, raw.length - done) });
        if (n <= 0) {
          break;
        }
        fs.writeSync(out.fd, buf, { offset: done, length: n });
        done += n;
      }
    } finally {
      fs.closeSync(out);
      this.ctx.resourceManager.closeRawFdSync('web.zip');
    }
    const copied = Date.now() - t0;
    if (!fs.accessSync(dst)) {
      fs.mkdirSync(dst, true);
    }
    await zlib.decompressFile(tmp, dst);
    fs.unlinkSync(tmp);
    fs.closeSync(fs.openSync(marker, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE));
    this.webRoot = dst;
    this.add('V05 unpack zip ' + raw.length + ' B: copy ' + copied + ' ms, total ' + (Date.now() - t0) + ' ms');
    return true;
  }

  private fromRaw(path: string): WebResourceResponse {
    let p = path;
    const q = p.search(/[?#]/);
    if (q >= 0) {
      p = p.substring(0, q);
    }
    let rel = decodeURIComponent(p).replace(/^\/+/, '');
    if (rel.indexOf('..') >= 0) {
      return response(400, 'Bad Request', 'text/plain', 'bad path');
    }
    if (rel === '' || rel.endsWith('/')) {
      rel += 'index.html';
    }
    const candidates: string[] = [rel, rel + '.html', rel + '/index.html'];
    for (const c of candidates) {
      const data = this.readRaw(c);
      if (data !== undefined) {
        this.served++;
        return response(200, 'OK', mimeOf(c), data.buffer.slice(data.byteOffset, data.byteOffset + data.byteLength) as ArrayBuffer);
      }
    }
    this.notFound.push(rel);
    return response(404, 'Not Found', 'text/plain', 'not found');
  }

  // V-05: our origin is served from rawfile; evil.local serves only /probe/ (a second origin for V-07);
  // every other http(s) request is refused with 403 and recorded (zero network for basic use).
  private serve(url: string): WebResourceResponse | null {
    if (url === ORIGIN || url.startsWith(ORIGIN + '/')) {
      return this.fromRaw(url.substring(ORIGIN.length));
    }
    if (url.startsWith(EVIL + '/probe/')) {
      return this.fromRaw(url.substring(EVIL.length));
    }
    if (url.startsWith('http://') || url.startsWith('https://')) {
      this.external.push(url);
      this.add('V05 EXTERNAL-BLOCKED ' + url);
      return response(403, 'Blocked by probe', 'text/plain', 'blocked');
    }
    return null; // data:, blob:, about: never reach the network
  }

  private onNavigate(event: OnLoadInterceptEvent): boolean {
    const url = event.data.getRequestUrl();
    const main = event.data.isMainFrame();
    const local = url.startsWith(ORIGIN) || url.startsWith('about:') || url.startsWith('data:') || url.startsWith('blob:');
    const ok = local || (url.startsWith(EVIL + '/probe/') && (!main || this.allowEvilMain));
    this.add('V07 NAV ' + (ok ? 'allow' : 'BLOCK') + ' main=' + main + ' gesture=' + event.data.isRequestGesture() + ' ' + url);
    return !ok;
  }

  private setupPorts(): void {
    try {
      this.ports = this.controller.createWebMessagePorts();
      this.ports[1].onMessageEvent((m: webview.WebMessage) => this.onPortMessage(m));
      this.controller.postMessage('__init_port__', [this.ports[0]], '*');
      this.add('V08 port sent');
    } catch (e) {
      this.add('V08 port FAIL ' + JSON.stringify(e));
    }
  }

  // Echo strings and ArrayBuffers back; "stream:<ms>:<count>" starts a timed push of ~200 B chunks.
  private onPortMessage(m: webview.WebMessage): void {
    try {
      this.echoOrStream(m);
    } catch (e) {
      this.add('V08 port echo FAIL ' + JSON.stringify(e));
    }
  }

  private echoOrStream(m: webview.WebMessage): void {
    if (typeof m === 'string') {
      if (m.startsWith('stream:')) {
        const parts = m.split(':');
        this.stream(Number(parts[1]), Number(parts[2]));
      } else {
        this.ports[1].postMessageEvent(m);
      }
    } else if (m instanceof ArrayBuffer) {
      this.ports[1].postMessageEvent(m);
    }
  }

  private stream(ms: number, count: number): void {
    const chunk = 'x'.repeat(190);
    let seq = 0;
    const id = setInterval(() => {
      try {
        this.ports[1].postMessageEvent(seq + '|' + chunk);
        seq++;
        if (seq >= count) {
          clearInterval(id);
          this.ports[1].postMessageEvent('stream-end:' + seq);
        }
      } catch (e) {
        clearInterval(id);
        this.add('V08 stream FAIL at ' + seq + ' ' + JSON.stringify(e));
      }
    }, ms);
  }

  // Order: probe page → evil.local main frame (V-07 b) → real frontend (V-05), which stays on screen so
  // input/IME can be tried by hand afterwards.
  private onProbeLine(m: string): void {
    if (m === 'DONE probe') {
      // Give the page's last step (main-frame navigation to an outside site) time to hit onLoadIntercept.
      setTimeout(() => this.startEvil(), 3000);
    } else if (m.startsWith('DONE evil')) {
      this.startFrontend();
    }
  }

  // V-05: load the real NoteGen frontend (upstream/out, unpacked from rawfile/web.zip) and count what it asks for.
  private startFrontend(): void {
    this.allowEvilMain = false;
    this.add('V05 probe+evil served=' + this.served + ' notFound=' + JSON.stringify(this.notFound) + ' external=' + this.external.length);
    this.unpackFrontend().then((ok: boolean) => {
      if (!ok || this.readRaw('index.html') === undefined) {
        this.add('V05 SKIP: real frontend not packed (build without -WithFrontend)');
        this.add('ALL DONE ' + (Date.now() - this.phaseStart) + 'ms');
        return;
      }
      this.loadFrontend();
    }).catch((e: Error) => {
      this.add('V05 unpack FAIL ' + JSON.stringify(e));
    });
  }

  private loadFrontend(): void {
    this.phase = 'frontend';
    this.served = 0;
    this.notFound = [];
    this.external = [];
    this.phaseStart = Date.now();
    try {
      this.controller.loadUrl(ORIGIN + '/');
    } catch (e) {
      this.add('V05 loadUrl FAIL ' + JSON.stringify(e));
    }
    setTimeout(() => this.inspectFrontend(), 15000);
  }

  private inspectFrontend(): void {
    const js = 'JSON.stringify({title: document.title, path: location.pathname, textLen: (document.body ? document.body.innerText : "").length,' +
      ' nodes: document.getElementsByTagName("*").length, tauri: typeof window.__TAURI_INTERNALS__, secure: window.isSecureContext})';
    this.controller.runJavaScript(js).then((r: string) => {
      this.add('V05 frontend-dom ' + r);
    }).catch((e: Error) => {
      this.add('V05 frontend-dom FAIL ' + JSON.stringify(e));
    }).finally(() => {
      const calls: string[] = [];
      CALLS.forEach((n: number, k: string) => {
        calls.push(k + '=' + n);
      });
      this.add('V05 frontend served=' + this.served + ' notFound=' + JSON.stringify(this.notFound.slice(0, 30)) +
        ' external=' + JSON.stringify(this.external) + ' bridgeCalls=' + JSON.stringify(calls));
      this.add('ALL DONE ' + (Date.now() - this.phaseStart) + 'ms');
    });
  }

  // V-07 (b) main frame: let one navigation reach evil.local and see whether the bridge is reachable there.
  private startEvil(): void {
    this.phase = 'evil';
    this.allowEvilMain = true;
    try {
      this.controller.loadUrl(EVIL + '/probe/evil.html?main=1');
    } catch (e) {
      this.add('V07 loadUrl evil FAIL ' + JSON.stringify(e));
    }
  }

  build() {
    Column() {
      Web({ src: ORIGIN + '/probe/index.html', controller: this.controller })
        .javaScriptAccess(true)
        .domStorageAccess(true)
        .fileAccess(false)
        .javaScriptProxy({
          object: this.bridge,
          name: 'ohosBridge',
          methodList: ['ping', 'echo', 'denied', 'call'],
          controller: this.controller,
          permission: PERMISSION
        })
        .javaScriptOnDocumentStart(this.scripts)
        .onInterceptRequest((event: OnInterceptRequestEvent) => {
          return this.serve(event.request.getRequestUrl());
        })
        .onLoadIntercept((event: OnLoadInterceptEvent) => {
          return this.onNavigate(event);
        })
        .onConsole((event: OnConsoleEvent) => {
          const m = event.message.getMessage();
          if (m.startsWith('[PROBE] ')) {
            const body = m.substring(8);
            this.add(body);
            this.onProbeLine(body);
            return true;
          }
          return false;
        })
        .onPageEnd((event: OnPageEndEvent) => {
          this.add('PAGE-END ' + this.phase + ' ' + (Date.now() - this.phaseStart) + 'ms ' + event.url);
          if (event.url.indexOf('/probe/index.html') >= 0) {
            this.setupPorts();
          }
        })
        .onRenderExited((event: OnRenderExitedEvent) => {
          this.add('RENDER-EXITED reason=' + event.renderExitReason);
        })
        .width('100%')
        .height('55%')
      Scroll() {
        Text(this.lines.join('\n'))
          .fontSize(10)
          .width('100%')
      }
      .width('100%')
      .height('45%')
      .backgroundColor('#FFFFEE')
    }
    .width('100%')
    .height('100%')
  }
}
