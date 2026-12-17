import { common } from '@kit.AbilityKit';
import { AppEnv } from '../common/AppEnv';
import { FsService } from './FsService';
import { HostCommands } from './HostCommands';
import { HttpService } from './HttpService';
import { PathService } from './PathService';
import { SqlService } from './SqlService';
import { StoreService } from './StoreService';
import { Args, RawJson, fromB64 } from './Util';
import { i18n } from '@kit.LocalizationKit';
import { deviceInfo } from '@kit.BasicServicesKit';

/**
 * The object behind window.ohosBridge. The page's shim turns Tauri's invoke(cmd, args) into
 * call(cmd, argsJson) and gets back '{"ok":<value>}' or '{"err":"<message>"}'.
 * `call` is registered in javaScriptProxy.methodList and returns a Promise: asyncMethodList methods cannot return
 * a value (MCP 复核 C3). The shim wraps the returned Promise in Promise.resolve before .then (device run 5/6).
 * 依据: 「前端页面调用应用侧函数」 https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/web-in-page-app-function-invoking
 *      WebviewController registerJavaScriptProxy methodList / asyncMethodList
 *      https://developer.huawei.com/consumer/cn/doc/harmonyos-references/arkts-apis-webview-webviewcontroller (API 26.0.0)
 * A command the host does not implement fails with "command not implemented on HarmonyOS: <cmd>" and is logged
 * once, so the frontend's own error handling runs instead of a hang.
 */
export class Bridge {
  readonly paths: PathService;
  readonly store: StoreService;
  private fsSvc: FsService;
  private sql: SqlService;
  private httpSvc: HttpService;
  private host: HostCommands = new HostCommands();

  constructor(ctx: common.UIAbilityContext) {
    this.paths = new PathService(ctx);
    this.fsSvc = new FsService(this.paths);
    this.store = new StoreService(this.paths);
    this.sql = new SqlService(this.paths);
    this.httpSvc = new HttpService();
  }

  call(cmd: string, argsJson: string): Promise<string> {
    return this.run(cmd, argsJson);
  }

  private async run(cmd: string, argsJson: string): Promise<string> {
    try {
      const a = (JSON.parse(argsJson) as Args) ?? ({} as Args);
      let binary: Uint8Array | undefined = undefined;
      let headers: Args = {} as Args;
      if (typeof a['__b64'] === 'string') {
        binary = fromB64(a['__b64'] as string);
        headers = (a['headers'] as Args) ?? ({} as Args);
      }
      const r: Object | null | undefined = await this.dispatch(cmd, a, binary, headers);
      if (r === undefined) {
        if (AppEnv.missing.indexOf(cmd) < 0) {
          AppEnv.missing.push(cmd);
          console.warn(`[bridge] not implemented: ${cmd}`);
        }
        return this.err(`command not implemented on HarmonyOS: ${cmd}`);
      }
      if (r instanceof RawJson) {
        return `{"ok":${(r as RawJson).text}}`;
      }
      return `{"ok":${JSON.stringify(r)}}`;
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      // Upstream replays `ALTER TABLE ... ADD COLUMN` on every start and expects this error (db/*.ts try/catch).
      if (msg.indexOf('duplicate column name') < 0) {
        console.error(`[bridge] ${cmd} failed: ${msg}`);
      }
      return this.err(msg);
    }
  }

  private err(msg: string): string {
    return `{"err":${JSON.stringify(msg)}}`;
  }

  private dispatch(cmd: string, a: Args, binary: Uint8Array | undefined, headers: Args):
    Object | null | undefined | Promise<Object | null> {
    const bar = cmd.indexOf('|');
    if (!cmd.startsWith('plugin:') || bar < 0) {
      // upstream's own Rust commands: only what the first screen and note writing call in M1
      if (cmd === 'execute_record_transaction') {
        return this.sql.recordTransaction(a);
      }
      return this.host.handle(cmd, a);
    }
    const plugin = cmd.substring(7, bar);
    const op = cmd.substring(bar + 1);
    switch (plugin) {
      case 'fs':
        return this.fsSvc.handle(op, a, binary, headers);
      case 'store':
        return this.store.handle(op, a);
      case 'sql':
        return this.sql.handle(op, a);
      case 'http':
        return this.httpSvc.handle(op, a);
      case 'path':
        return op === 'resolve_directory' ? this.paths.resolveDirectory(a) : undefined;
      case 'resources':
        return op === 'close' ? null : undefined;
      case 'os':
        return this.os(op);
      default:
        return undefined;
    }
  }

  /**
   * plugin-os: locale is BCP 47 (the frontend's storefront fallback matches /(?:^|[-_])CN$/).
   * 依据: i18n.System.getSystemLocaleInstance（20+，getSystemLocale 已废弃）
   * https://developer.huawei.com/consumer/cn/doc/harmonyos-references/js-apis-i18n ；deviceInfo.productModel (API 26.0.0)
   */
  private os(op: string): Object | null | undefined {
    switch (op) {
      case 'locale':
        return i18n.System.getSystemLocaleInstance().toString();
      case 'hostname':
        return deviceInfo.productModel;
      default:
        return undefined;
    }
  }
}
