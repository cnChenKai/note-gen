import { common } from '@kit.AbilityKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { zlib } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';
import { AppEnv } from '../common/AppEnv';

/**
 * The frontend (upstream `pnpm build` output) ships as rawfile/web.zip plus rawfile/web.ver (build id) and is
 * unpacked once per build into <filesDir>/web; https://appassets.local/* is then served from there by
 * onInterceptRequest. rawfile is stored uncompressed in the HAP (36 MB loose vs 10.5 MB zipped, V-05).
 *
 * 依据（huawei-dev-knowledge MCP，API 26.0.0）:
 *  - 「rawfile目录文件读取与访问常见问题」方案二 getRawFd -> 复制到沙箱 -> zlib.decompressFile
 *    https://developer.huawei.com/consumer/cn/doc/harmonyos-faqs/core-file-kit-faq-0003
 *  - zlib.decompressFile: inFile/outFile 为沙箱路径，条目不能含 "../"
 *    https://developer.huawei.com/consumer/cn/doc/harmonyos-references/js-apis-zlib
 *  - fileIo rmdirSync 删除目录及其所有子目录和文件；renameSync；accessSync
 *    https://developer.huawei.com/consumer/cn/doc/harmonyos-references/js-apis-file-fs
 *  - WebResourceResponse: 设置字段后 setResponseIsReady(true)；setResponseEncoding 须与数据实际编码一致
 *    https://developer.huawei.com/consumer/cn/doc/harmonyos-references/arkts-basic-components-web-webresourceresponse
 *  - JS 响应头 ResponseDataID（≤13 位数字，JS 变了必须换）让内核生成 CodeCache，数据 ≥1024 字节才生成
 *    https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/web-resource-interception-request-mgmt
 */
export const ORIGIN: string = 'https://appassets.local';

const MIME: Map<string, string> = new Map([
  ['html', 'text/html'], ['js', 'text/javascript'], ['mjs', 'text/javascript'], ['css', 'text/css'],
  ['json', 'application/json'], ['txt', 'text/plain'], ['png', 'image/png'], ['jpg', 'image/jpeg'],
  ['jpeg', 'image/jpeg'], ['gif', 'image/gif'], ['webp', 'image/webp'], ['svg', 'image/svg+xml'],
  ['ico', 'image/x-icon'], ['woff', 'font/woff'], ['woff2', 'font/woff2'], ['ttf', 'font/ttf'], ['otf', 'font/otf'],
  ['wasm', 'application/wasm'], ['map', 'application/json'], ['md', 'text/markdown'], ['mp3', 'audio/mpeg'],
  ['mp4', 'video/mp4'], ['pdf', 'application/pdf'], ['webmanifest', 'application/manifest+json']
]);

function mimeOf(path: string): string {
  const slash = path.lastIndexOf('/');
  const i = path.lastIndexOf('.');
  const ext = i > slash ? path.substring(i + 1).toLowerCase() : '';
  return MIME.get(ext) ?? 'application/octet-stream';
}

function isText(mime: string): boolean {
  return mime.startsWith('text/') || mime.endsWith('json') || mime.endsWith('+xml');
}

function response(code: number, reason: string, mime: string, data: string | ArrayBuffer, dataId: string = ''):
  WebResourceResponse {
  const r = new WebResourceResponse();
  r.setResponseData(data);
  r.setResponseMimeType(mime);
  // Encoding only for text: on a device a charset on application/wasm broke WebAssembly.instantiateStreaming
  // (docs/audit/device/run-06; WebAssembly Web API §2 allows no parameters on application/wasm).
  if (isText(mime)) {
    r.setResponseEncoding('utf-8');
  }
  if (dataId !== '') {
    r.setResponseHeader([{ headerKey: 'ResponseDataID', headerValue: dataId }]);
  }
  r.setResponseCode(code);
  r.setReasonMessage(reason);
  r.setResponseIsReady(true);
  return r;
}

function readFile(path: string): ArrayBuffer | undefined {
  try {
    if (!fs.accessSync(path)) {
      return undefined;
    }
    const st = fs.statSync(path);
    if (!st.isFile()) {
      return undefined;
    }
    const buf = new ArrayBuffer(st.size);
    const f = fs.openSync(path, fs.OpenMode.READ_ONLY);
    try {
      let off = 0;
      while (off < st.size) {
        const n = fs.readSync(f.fd, buf, { offset: off, length: st.size - off });
        if (n <= 0) {
          break;
        }
        off += n;
      }
    } finally {
      fs.closeSync(f);
    }
    return buf;
  } catch (e) {
    return undefined;
  }
}

export class WebAssets {
  private ctx: common.UIAbilityContext;
  readonly root: string;
  /** Build id from rawfile/web.ver, '' when the HAP carries no frontend. */
  readonly version: string;
  /** ≤ 13 digits derived from the build id, for ResponseDataID. */
  private codeCacheId: string = '';

  constructor(ctx: common.UIAbilityContext) {
    this.ctx = ctx;
    this.root = `${ctx.filesDir}/web`;
    let v = '';
    try {
      v = new util.TextDecoder('utf-8').decodeToString(ctx.resourceManager.getRawFileContentSync('web.ver')).trim();
    } catch (e) {
      v = '';
    }
    this.version = v;
    const digits = v.replace(/[^0-9]/g, '');
    this.codeCacheId = digits.substring(0, 13);
  }

  private marker(dir: string): string {
    return `${dir}/.webver`;
  }

  /** True when the unpacked copy belongs to this build (checked synchronously before the first frame). */
  isCurrent(): boolean {
    if (this.version === '') {
      return false;
    }
    const m = readFile(this.marker(this.root));
    return m !== undefined && new util.TextDecoder('utf-8').decodeToString(new Uint8Array(m)).trim() === this.version;
  }

  /**
   * Unpack into web.new, then swap it in. A process killed half way leaves no marker in `web`, so the next start
   * unpacks again. Resolves with the time taken in ms.
   */
  async unpack(): Promise<number> {
    const t0 = Date.now();
    const next = `${this.ctx.filesDir}/web.new`;
    const tmp = `${this.ctx.tempDir}/web.zip`;
    if (fs.accessSync(next)) {
      fs.rmdirSync(next);
    }
    const d = this.ctx.resourceManager.getRawFdSync('web.zip');
    const out = fs.openSync(tmp, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
    try {
      const buf = new ArrayBuffer(1024 * 1024);
      let done = 0;
      while (done < d.length) {
        const n = fs.readSync(d.fd, buf, { offset: d.offset + done, length: Math.min(buf.byteLength, d.length - done) });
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
    fs.mkdirSync(next, true);
    await zlib.decompressFile(tmp, next);
    fs.unlinkSync(tmp);
    const mf = fs.openSync(this.marker(next), fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY | fs.OpenMode.TRUNC);
    try {
      fs.writeSync(mf.fd, this.version);
      fs.fsyncSync(mf.fd);
    } finally {
      fs.closeSync(mf);
    }
    if (fs.accessSync(this.root)) {
      fs.rmdirSync(this.root);
    }
    fs.renameSync(next, this.root);
    return Date.now() - t0;
  }

  /** A response for https://appassets.local/*, a 403 for any other http(s) URL, null for data:/blob:/about:. */
  serve(url: string): WebResourceResponse | null {
    if (url === ORIGIN || url.startsWith(ORIGIN + '/')) {
      return this.local(url.substring(ORIGIN.length));
    }
    if (url.startsWith('http://') || url.startsWith('https://')) {
      AppEnv.webBlocked++;
      AppEnv.noteBlocked('web', url);
      return response(403, 'Blocked by JotBrew', 'text/plain', 'blocked: JotBrew makes no requests to other sites');
    }
    return null;
  }

  private local(rawPath: string): WebResourceResponse {
    let path = rawPath;
    const q = path.search(/[?#]/);
    if (q >= 0) {
      path = path.substring(0, q);
    }
    try {
      path = decodeURIComponent(path);
    } catch (e) {
      return response(400, 'Bad Request', 'text/plain', 'bad path');
    }
    if (path.startsWith('/__asset__/')) {
      return this.sandboxAsset(path.substring('/__asset__/'.length));
    }
    let rel = path.replace(/^\/+/, '');
    if (rel.split('/').indexOf('..') >= 0) {
      return response(400, 'Bad Request', 'text/plain', 'bad path');
    }
    if (rel === '' || rel.endsWith('/')) {
      rel += 'index.html';
    }
    const candidates: string[] = [rel, `${rel}.html`, `${rel}/index.html`];
    for (const c of candidates) {
      const data = readFile(`${this.root}/${c}`);
      if (data !== undefined) {
        const mime = mimeOf(c);
        const id = mime === 'text/javascript' && data.byteLength >= 1024 ? this.codeCacheId : '';
        return response(200, 'OK', mime, data, id);
      }
    }
    return response(404, 'Not Found', 'text/plain', 'not found');
  }

  /**
   * convertFileSrc replacement (shim: https://appassets.local/__asset__/<encoded absolute path>): files inside the
   * app's own data directories only, never the unpacked frontend's parent or sync credentials.
   */
  private sandboxAsset(encoded: string): WebResourceResponse {
    let real = '';
    try {
      real = decodeURIComponent(encoded);
    } catch (e) {
      return response(400, 'Bad Request', 'text/plain', 'bad path');
    }
    const inside = real.startsWith(`${this.ctx.filesDir}/appdata/`) || real.startsWith(`${this.ctx.cacheDir}/`) ||
      real.startsWith(`${this.ctx.tempDir}/`);
    if (!inside || real.split('/').indexOf('..') >= 0 || real.indexOf('.notegen-sync-credentials') >= 0) {
      return response(404, 'Not Found', 'text/plain', 'not found');
    }
    const data = readFile(real);
    return data === undefined ? response(404, 'Not Found', 'text/plain', 'not found') :
      response(200, 'OK', mimeOf(real), data);
  }
}
