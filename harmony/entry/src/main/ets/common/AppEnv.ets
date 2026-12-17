import { common } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';

/** Shared app state set by EntryAbility and read by the page, the bridge and the diagnostics view. */
export class AppEnv {
  static context: common.UIAbilityContext | undefined = undefined;
  static mainWindow: window.Window | undefined = undefined;
  /** Date.now() when EntryAbility.onCreate ran (start of the cold-start measurement). */
  static createdAt: number = 0;
  /** Launch parameters (aa start --ps key value), used by the diagnostics build only. */
  static launchParams: Record<string, string> = {};
  /** true when rawfile/diag.json is packed (tools/build-app.ps1 -Diag). Never in a release build. */
  static diag: boolean = false;
  /** Request counters for the "0 external requests" check. */
  static webBlocked: number = 0;
  static httpBlocked: number = 0;
  static httpAllowed: number = 0;
  static lastBlocked: string[] = [];
  /** Commands the frontend called that the host does not implement (logged once each). */
  static missing: string[] = [];
  /** Cold start: Date.now() when the frontend's mobile shell first rendered, 0 until then. */
  static homeAt: number = 0;
  static unpackMs: number = -1;

  static noteBlocked(kind: string, url: string): void {
    const entry = kind + ' ' + url.substring(0, 160);
    AppEnv.lastBlocked.push(entry);
    if (AppEnv.lastBlocked.length > 20) {
      AppEnv.lastBlocked.shift();
    }
    console.warn('[jotbrew] blocked ' + entry);
  }

  static ctx(): common.UIAbilityContext {
    if (AppEnv.context === undefined) {
      throw new Error('ability context not ready');
    }
    return AppEnv.context;
  }
}
