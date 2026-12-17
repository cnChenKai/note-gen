import { http } from '@kit.NetworkKit';
import { AppEnv } from '../common/AppEnv';
import { Args, BridgeError, binaryResult, num, str, sub } from './Util';

/**
 * tauri-plugin-http 2.3.0 fetch (`fetch` -> rid, `fetch_send` -> status/headers, `fetch_read_body`, `fetch_cancel`;
 * shapes from @tauri-apps/plugin-http dist-js) on @ohos.net.http.
 *
 * Host policy: requests to upstream NoteGen's own services (notegen.top and its subdomains: config center, model
 * policy, update manifest, analytics) are refused before any connection is made. JotBrew is a separate app and
 * must not report to or depend on them; the frontend falls back to its built-in defaults when they fail. With
 * default settings nothing else is fetched, so a fresh install makes 0 external requests. Requests the user
 * configures later (AI, sync; M2/M3) go through.
 *
 * 依据: @ohos.net.http createHttp / request(url, HttpRequestOptions) / destroy；HttpRequestOptions.method、header、
 * body（26.0.0 起）、expectDataType、usingCache、connectTimeout、readTimeout、maxLimit（默认 5 MB，最大 100 MB）、
 * maxRedirects（23+）、customMethod（23+）；HttpResponse.responseCode、header、result
 * https://developer.huawei.com/consumer/cn/doc/harmonyos-references/js-apis-http (API 26.0.0)
 * 权限: ohos.permission.INTERNET（module.json5）
 */
const BLOCKED_SUFFIXES: string[] = ['notegen.top'];
const MAX_BODY: number = 100 * 1024 * 1024;

class PendingRequest {
  url: string = '';
  method: string = 'GET';
  headers: Record<string, string> = {};
  body: ArrayBuffer | undefined = undefined;
  connectTimeout: number = 60000;
  maxRedirects: number = 30;
  task: http.HttpRequest | undefined = undefined;
}

function hostOf(url: string): string {
  const m = url.match(/^https?:\/\/([^/?#:@]+)/i);
  return m ? m[1].toLowerCase() : '';
}

export function isBlockedHost(host: string): boolean {
  return BLOCKED_SUFFIXES.some((s: string) => host === s || host.endsWith('.' + s));
}

function methodOf(m: string): http.RequestMethod | undefined {
  switch (m) {
    case 'GET': return http.RequestMethod.GET;
    case 'POST': return http.RequestMethod.POST;
    case 'PUT': return http.RequestMethod.PUT;
    case 'DELETE': return http.RequestMethod.DELETE;
    case 'HEAD': return http.RequestMethod.HEAD;
    case 'OPTIONS': return http.RequestMethod.OPTIONS;
    case 'PATCH': return http.RequestMethod.PATCH;
    case 'TRACE': return http.RequestMethod.TRACE;
    case 'CONNECT': return http.RequestMethod.CONNECT;
    default: return undefined;
  }
}

export class HttpService {
  private requests: Map<number, PendingRequest> = new Map();
  private bodies: Map<number, Uint8Array> = new Map();
  private nextRid: number = 1;

  private fetch(a: Args): number {
    const c = sub(a, 'clientConfig');
    const url = str(c, 'url');
    if (!/^https?:\/\//i.test(url)) {
      throw new BridgeError(`unsupported url scheme: ${url}`);
    }
    if (isBlockedHost(hostOf(url))) {
      AppEnv.httpBlocked++;
      AppEnv.noteBlocked('http', url);
      throw new BridgeError(`request blocked by JotBrew: ${hostOf(url)} is an upstream NoteGen service`);
    }
    const r = new PendingRequest();
    r.url = url;
    r.method = str(c, 'method', 'GET').toUpperCase();
    const hs = c['headers'];
    if (Array.isArray(hs)) {
      (hs as Array<Object>).forEach((pair: Object) => {
        const kv = pair as Array<string>;
        if (kv.length >= 2) {
          r.headers[String(kv[0])] = String(kv[1]);
        }
      });
    }
    const d = c['data'];
    if (Array.isArray(d)) {
      r.body = new Uint8Array(d as Array<number>).buffer as ArrayBuffer;
    }
    r.connectTimeout = num(c, 'connectTimeout', 60000);
    const redirects = c['maxRedirections'];
    if (typeof redirects === 'number') {
      r.maxRedirects = redirects as number;
    }
    const rid = this.nextRid++;
    this.requests.set(rid, r);
    return rid;
  }

  private async send(a: Args): Promise<Object | null> {
    const rid = num(a, 'rid');
    const r = this.requests.get(rid);
    if (r === undefined) {
      throw new BridgeError('request not found');
    }
    AppEnv.httpAllowed++;
    const task = http.createHttp();
    r.task = task;
    const opts: http.HttpRequestOptions = {
      header: r.headers,
      expectDataType: http.HttpDataType.ARRAY_BUFFER,
      usingCache: false,
      connectTimeout: r.connectTimeout,
      readTimeout: 60000,
      maxLimit: MAX_BODY,
      maxRedirects: r.maxRedirects
    };
    const m = methodOf(r.method);
    if (m !== undefined) {
      opts.method = m;
    } else {
      opts.customMethod = r.method;
    }
    if (r.body !== undefined) {
      opts.body = r.body;
    }
    try {
      const res = await task.request(r.url, opts);
      const headers: Array<Array<string>> = [];
      const h = res.header as Record<string, Object>;
      let statusText = '';
      Object.keys(h).forEach((k: string) => {
        if (k.toLowerCase() === 'status-line') {
          statusText = String(h[k]).replace(/^HTTP\/[\d.]+\s+\d+\s*/, '');
        } else {
          headers.push([k, String(h[k])]);
        }
      });
      const body = res.result instanceof ArrayBuffer ? new Uint8Array(res.result as ArrayBuffer) :
        new Uint8Array(0);
      this.bodies.set(rid, body);
      const out: Record<string, Object | null> = {};
      out['status'] = Number(res.responseCode);
      out['statusText'] = statusText;
      out['url'] = r.url;
      out['headers'] = headers;
      out['rid'] = rid;
      return out;
    } finally {
      this.requests.delete(rid);
      task.destroy();
    }
  }

  handle(op: string, a: Args): Object | null | undefined | Promise<Object | null> {
    switch (op) {
      case 'fetch':
        return this.fetch(a);
      case 'fetch_send':
        return this.send(a);
      case 'fetch_read_body': {
        const rid = num(a, 'rid');
        const b = this.bodies.get(rid);
        this.bodies.delete(rid);
        if (b === undefined) {
          throw new BridgeError('response not found');
        }
        return binaryResult(b);
      }
      case 'fetch_cancel': {
        const r = this.requests.get(num(a, 'rid'));
        if (r !== undefined && r.task !== undefined) {
          r.task.destroy();
        }
        this.requests.delete(num(a, 'rid'));
        return null;
      }
      default:
        return undefined;
    }
  }
}
