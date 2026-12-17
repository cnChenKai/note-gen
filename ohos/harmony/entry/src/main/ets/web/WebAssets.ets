import { common } from '@kit.AbilityKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { webview } from '@kit.ArkWeb';

const ORIGIN = 'https://appassets.local';

const MIME: Map<string, string> = new Map([
  ['html', 'text/html'],
  ['js', 'text/javascript'],
  ['mjs', 'text/javascript'],
  ['css', 'text/css'],
  ['json', 'application/json'],
  ['txt', 'text/plain'],
  ['png', 'image/png'],
  ['jpg', 'image/jpeg'],
  ['jpeg', 'image/jpeg'],
  ['gif', 'image/gif'],
  ['webp', 'image/webp'],
  ['svg', 'image/svg+xml'],
  ['ico', 'image/x-icon'],
  ['woff', 'font/woff'],
  ['woff2', 'font/woff2'],
  ['ttf', 'font/ttf'],
  ['otf', 'font/otf'],
  ['wasm', 'application/wasm'],
  ['map', 'application/json'],
  ['md', 'text/markdown'],
  ['mp3', 'audio/mpeg'],
  ['mp4', 'video/mp4'],
  ['pdf', 'application/pdf']
]);

function mimeOf(path: string): string {
  const i = path.lastIndexOf('.');
  const ext = i >= 0 ? path.substring(i + 1).toLowerCase() : '';
  return MIME.get(ext) ?? 'application/octet-stream';
}

function respond(data: ArrayBuffer, mime: string): WebResourceResponse {
  const r = new WebResourceResponse();
  r.setResponseData(data);
  r.setResponseMimeType(mime);
  // Encoding only for text: on device a charset on application/wasm broke WebAssembly.instantiateStreaming
  // (docs/audit/device/run-06; WebAssembly Web API §2 allows no parameters). setResponseEncoding must match the
  // data's real encoding (arkts-basic-components-web-webresourceresponse, API 26.0.0).
  if (mime.startsWith('text/') || mime.endsWith('json') || mime.endsWith('+xml')) {
    r.setResponseEncoding('utf-8');
  }
  r.setResponseCode(200);
  r.setReasonMessage('OK');
  r.setResponseIsReady(true);
  return r;
}

function notFound(): WebResourceResponse {
  const r = new WebResourceResponse();
  r.setResponseData('not found');
  r.setResponseMimeType('text/plain');
  r.setResponseCode(404);
  r.setReasonMessage('Not Found');
  r.setResponseIsReady(true);
  return r;
}

function toArrayBuffer(u: Uint8Array): ArrayBuffer {
  return u.buffer.slice(u.byteOffset, u.byteOffset + u.byteLength) as ArrayBuffer;
}

function readRaw(ctx: common.UIAbilityContext, rel: string): Uint8Array | undefined {
  try {
    return ctx.resourceManager.getRawFileContentSync(`web/${rel}`);
  } catch (e) {
    return undefined;
  }
}

/**
 * 处理 https://appassets.local/ 下的请求：
 *  - /__asset__/<编码路径>  → 沙箱内文件（替代 Tauri 的 asset 协议，供图片等显示）
 *  - 其它 → rawfile/web 里的 Next 静态导出，支持 /a/b → a/b.html、a/b/index.html
 * 返回 null 表示不拦截，交回系统处理（外部网络）。
 */
export function serveWebResource(ctx: common.UIAbilityContext, url: string): WebResourceResponse | null {
  if (!url.startsWith(ORIGIN)) {
    return null;
  }
  let path = url.substring(ORIGIN.length);
  const q = path.search(/[?#]/);
  if (q >= 0) {
    path = path.substring(0, q);
  }
  path = decodeURIComponent(path);

  if (path.startsWith('/__asset__/')) {
    const real = decodeURIComponent(path.substring('/__asset__/'.length));
    // 只允许应用沙箱内的文件，且拒绝同步凭据目录
    if (!real.startsWith(ctx.filesDir) && !real.startsWith(ctx.cacheDir) && !real.startsWith(ctx.tempDir)) {
      return notFound();
    }
    if (real.indexOf('..') >= 0 || real.indexOf('.notegen-sync-credentials') >= 0 || !fs.accessSync(real)) {
      return notFound();
    }
    const st = fs.statSync(real);
    const buf = new ArrayBuffer(st.size);
    const f = fs.openSync(real, fs.OpenMode.READ_ONLY);
    try {
      fs.readSync(f.fd, buf);
    } finally {
      fs.closeSync(f);
    }
    return respond(buf, mimeOf(real));
  }

  let rel = path.replace(/^\/+/, '');
  if (rel === '' || rel.endsWith('/')) {
    rel += 'index.html';
  }
  const candidates: string[] = [rel, `${rel}.html`, `${rel}/index.html`];
  for (const c of candidates) {
    const data = readRaw(ctx, c);
    if (data !== undefined) {
      return respond(toArrayBuffer(data), mimeOf(c));
    }
  }
  return notFound();
}
