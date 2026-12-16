import { webview } from '@kit.ArkWeb';
import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { Bridge } from '../bridge/Bridge';
import { serveWebResource } from '../web/WebAssets';

const ORIGIN = 'https://appassets.local';
// 开发期开关：true 只加载诊断页，用于验证 ArkWeb 能力
const DIAG_ONLY: boolean = false;

@Entry
@Component
struct Index {
  private controller: webview.WebviewController = new webview.WebviewController();
  private ctx: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  private bridge: Bridge = new Bridge(this.ctx);
  private shim: string = '';

  aboutToAppear(): void {
    const bytes = this.ctx.resourceManager.getRawFileContentSync('shim/tauri-shim.js');
    this.shim = new util.TextDecoder('utf-8').decodeToString(bytes);
    webview.WebviewController.setWebDebuggingAccess(true);
  }

  build() {
    Column() {
      Web({ src: `${ORIGIN}/${DIAG_ONLY ? 'diag.html' : 'index.html'}`, controller: this.controller })
        .javaScriptAccess(true)
        .domStorageAccess(true)
        .fileAccess(false)
        .mixedMode(MixedMode.None)
        .darkMode(WebDarkMode.Auto)
        .overScrollMode(OverScrollMode.NEVER)
        .javaScriptProxy({
          object: this.bridge,
          name: 'ohosBridge',
          methodList: [],
          asyncMethodList: ['call'],
          controller: this.controller
        })
        .javaScriptOnDocumentStart([{ script: this.shim, scriptRules: [ORIGIN] }])
        .onInterceptRequest((event) => {
          return serveWebResource(this.ctx, event?.request.getRequestUrl() ?? '');
        })
        .width('100%')
        .height('100%')
    }
    .width('100%')
    .height('100%')
  }
}
