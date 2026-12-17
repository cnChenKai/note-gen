import { window } from '@kit.ArkUI';
import { AppEnv } from '../common/AppEnv';
import { Args, bool, str } from './Util';

/**
 * Upstream's own (non-plugin) commands that the first screen calls (device run 6 list), plus the `ohos:`
 * namespace for host-only calls. Upstream sources: src-tauri/src/analytics.rs, storefront.rs,
 * mobile_system_bars.rs, lib/developer-tools.ts.
 */
export class HostCommands {
  handle(cmd: string, a: Args): Object | null | undefined | Promise<Object | null> {
    switch (cmd) {
      // Upstream posts usage events to its own server (analytics.rs, hard-coded key). JotBrew never sends them.
      case 'track_analytics_event':
        return null;
      // lib/developer-tools.ts treats every platform but android/ios as desktop and asks for these.
      case 'open_developer_tools':
      case 'close_developer_tools':
        return null;
      case 'is_developer_tools_open':
        return false;
      // storefront.rs returns None everywhere except Apple StoreKit; the frontend then falls back to the locale.
      case 'get_app_storefront_country_code':
        return null;
      case 'set_mobile_system_bars':
        return this.systemBars(a);
      case 'ohos:perf|home':
        if (AppEnv.homeAt === 0) {
          AppEnv.homeAt = Date.now();
          console.info(`[jotbrew] cold start to home ${AppEnv.homeAt - AppEnv.createdAt} ms (path ${str(a, 'path')})`);
        }
        return AppEnv.homeAt - AppEnv.createdAt; // the shim keeps it as __OHOS__.coldStartMs
      default:
        return undefined;
    }
  }

  /**
   * Android's version colours the status bar to the page background (mobile_system_bars.rs). HarmonyOS phones have
   * no three-key navigation bar colour (SystemBarProperties.navigationBarColor: "HarmonyOS各设备不支持此能力"), so
   * only the status bar is set. lightStatusBar = light background, i.e. dark icons.
   * 依据: Window.setWindowSystemBarProperties、SystemBarProperties.statusBarColor / statusBarContentColor
   * https://developer.huawei.com/consumer/cn/doc/harmonyos-references/arkts-apis-window-i (API 26.0.0)
   */
  private systemBars(a: Args): Promise<Object | null> | null {
    const w = AppEnv.mainWindow;
    const color = str(a, 'statusBarColor');
    if (w === undefined || !/^#[0-9a-fA-F]{6}$/.test(color)) {
      return null;
    }
    const p: window.SystemBarProperties = {
      statusBarColor: color,
      statusBarContentColor: bool(a, 'lightStatusBar', true) ? '#E5000000' : '#E5FFFFFF'
    };
    return w.setWindowSystemBarProperties(p).then((): null => null);
  }
}
