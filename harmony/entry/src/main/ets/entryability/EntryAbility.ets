import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { AppEnv } from '../common/AppEnv';

// 依据: UIAbility 生命周期 onCreate / onWindowStageCreate、WindowStage.getMainWindowSync / loadContent
//   https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/uiability-lifecycle
//   https://developer.huawei.com/consumer/cn/doc/harmonyos-references/arkts-apis-window-windowstage (API 26.0.0)
// Want.parameters carries `aa start --ps key value` (aa-tool, API 26.0.0); only the diagnostics build reads them.
export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    AppEnv.createdAt = Date.now();
    AppEnv.context = this.context;
    const p = want.parameters;
    if (p !== undefined) {
      Object.keys(p).forEach((k: string) => {
        const v = p[k];
        if (typeof v === 'string') {
          AppEnv.launchParams[k] = v as string;
        }
      });
    }
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    try {
      AppEnv.mainWindow = windowStage.getMainWindowSync();
    } catch (e) {
      console.error('[jotbrew] no main window: ' + JSON.stringify(e));
    }
    windowStage.loadContent('pages/Index');
  }
}
