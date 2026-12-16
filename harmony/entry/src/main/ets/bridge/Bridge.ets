import { common } from '@kit.AbilityKit';
import { i18n } from '@kit.LocalizationKit';
import { deviceInfo } from '@kit.BasicServicesKit';
import { FsService } from './FsService';
import { PathService } from './PathService';
import { StoreService } from './StoreService';
import { Args, BridgeError, fromB64, str } from './Util';

/**
 * 暴露给网页的 window.ohosBridge。网页端 shim 把 Tauri 的 invoke(cmd,args) 转成 call(cmd, argsJson)。
 * 返回 JSON 字符串：{"ok":...} 或 {"err":"..."}。
 * 未实现的命令明确报错并记日志，便于跟上游新增命令对账。
 */
export class Bridge {
  private paths: PathService;
  private fsSvc: FsService;
  private storeSvc: StoreService;
  readonly missing: Set<string> = new Set();

  constructor(ctx: common.UIAbilityContext) {
    this.paths = new PathService(ctx);
    this.fsSvc = new FsService(this.paths);
    this.storeSvc = new StoreService(this.paths);
  }

  /** 异步方法，javaScriptProxy.asyncMethodList 里登记 */
  async call(cmd: string, argsJson: string): Promise<string> {
    try {
      const a = (JSON.parse(argsJson) as Args);
      let binary: Uint8Array | undefined = undefined;
      let headers: Args = {} as Args;
      if (typeof a['__b64'] === 'string') {
        binary = fromB64(a['__b64'] as string);
        headers = (a['headers'] as Args) ?? ({} as Args);
      }
      const r = this.dispatch(cmd, a, binary, headers);
      if (r === undefined) {
        if (!this.missing.has(cmd)) {
          this.missing.add(cmd);
          console.warn(`[bridge] not implemented: ${cmd}`);
        }
        return this.err(`command not implemented on HarmonyOS: ${cmd}`);
      }
      return `{"ok":${JSON.stringify(r)}}`;
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      console.error(`[bridge] ${cmd} failed: ${msg}`);
      return this.err(msg);
    }
  }

  private err(msg: string): string {
    return `{"err":${JSON.stringify(msg)}}`;
  }

  private dispatch(cmd: string, a: Args, binary: Uint8Array | undefined, headers: Args): Object | null | undefined {
    const bar = cmd.indexOf('|');
    if (!cmd.startsWith('plugin:') || bar < 0) {
      return undefined; // 上游自定义的 Rust 命令（154 个），逐个在后续里程碑实现
    }
    const plugin = cmd.substring(7, bar);
    const op = cmd.substring(bar + 1);
    switch (plugin) {
      case 'fs':
        return this.fsSvc.handle(op, a, binary, headers);
      case 'store':
        return this.storeSvc.handle(op, a);
      case 'path':
        return op === 'resolve_directory' ? this.paths.resolveDirectory(a) : undefined;
      case 'resources':
        return op === 'close' ? null : undefined;
      case 'os':
        if (op === 'locale') {
          return i18n.System.getSystemLanguage().replace('_', '-');
        }
        if (op === 'hostname') {
          return deviceInfo.productModel;
        }
        return undefined;
      default:
        return undefined;
    }
  }
}
