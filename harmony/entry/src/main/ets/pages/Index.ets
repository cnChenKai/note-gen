// JotBrew main page: one ArkWeb instance runs the upstream NoteGen frontend, served offline from the sandbox.
// 依据（huawei-dev-knowledge MCP，API 26.0.0；整篇缓存 docs/audit/mcp-docs/）:
//  - Web 属性 javaScriptAccess / domStorageAccess / fileAccess（API 12 起默认关）/ mixedMode / darkMode /
//    javaScriptProxy（对象注入所有 frame，permission JSON 限定可调用的 URL）/ javaScriptOnDocumentStart
//    https://developer.huawei.com/consumer/cn/doc/harmonyos-references/arkts-basic-components-web-attributes
//  - Web 事件 onInterceptRequest（非 null 响应即拦截）/ onLoadIntercept（返回 true 阻止导航）/ onRenderExited
//    https://developer.huawei.com/consumer/cn/doc/harmonyos-references/arkts-basic-components-web-events
//  - 「前端页面调用应用侧函数」methodList 方法可返回 Promise；permission 白名单
//    https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/web-in-page-app-function-invoking
//  - 返回键: onBackPress 返回 true 表示页面自己处理（「页面生命周期」arkts-routing）；ArkWeb FAQ
//    arkweb-kit-faq-0007 accessBackward/backward；默认按返回键 UIAbility 进后台（「应用退出」app-stop），
//    UIAbilityContext.moveAbilityToBackground（12+，SDK UIAbilityContext.d.ts）
//  - WebviewController.setWebDebuggingAccess（「使用DevTools工具调试前端页面」web-debugging-with-devtools）：
//    只在诊断包里打开
//  - bundleManager.getBundleInfoForSelfSync(GET_BUNDLE_INFO_DEFAULT).versionName（js-apis-bundlemanager）
//  - hidebug.getPss（KB，只含本进程；读 smaps_rollup 较慢，只在点按时调用）（js-apis-hidebug）
import { webview } from '@kit.ArkWeb';
import { bundleManager, common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { deviceInfo } from '@kit.BasicServicesKit';
import { hidebug } from '@kit.PerformanceAnalysisKit';
import { Bridge } from '../bridge/Bridge';
import { AppEnv } from '../common/AppEnv';
import { KillTest } from '../diag/KillTest';
import { Core } from '../native/Core';
import { ORIGIN, WebAssets } from '../web/WebAssets';

// Only our own origin may call the bridge; iframes (srcdoc, blob, other origins) see the object but cannot call
// it (V-07, two devices).
const PERMISSION: string = '{"javascriptProxyPermission":{"urlPermissionList":' +
  '[{"scheme":"https","host":"appassets.local","port":"","path":""}]}}';

class OhosInfo {
  version: string = '';
  bundleName: string = '';
  name: string = 'JotBrew';
  osVersion: string = '';
  arch: string = '';
}

function hasRaw(ctx: common.UIAbilityContext, name: string): boolean {
  try {
    ctx.resourceManager.getRawFileContentSync(name);
    return true;
  } catch (e) {
    return false;
  }
}

function isLocalNav(url: string): boolean {
  return url === ORIGIN || url.startsWith(ORIGIN + '/') || url.startsWith('about:') || url.startsWith('data:') ||
    url.startsWith('blob:');
}

@Entry
@Component
struct Index {
  @State ready: boolean = false;
  @State failed: string = '';
  @State diagOpen: boolean = false;
  @State diagText: string = '';
  private controller: webview.WebviewController = new webview.WebviewController();
  private ctx: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  private bridge: Bridge = new Bridge(this.ctx);
  private assets: WebAssets = new WebAssets(this.ctx);
  private scripts: ScriptItem[] = [];
  private kill: KillTest | undefined = undefined;

  aboutToAppear(): void {
    AppEnv.diag = hasRaw(this.ctx, 'diag.json');
    if (AppEnv.diag) {
      webview.WebviewController.setWebDebuggingAccess(true);
    }
    const shim = new util.TextDecoder('utf-8').decodeToString(
      this.ctx.resourceManager.getRawFileContentSync('shim/tauri-shim.js'));
    this.scripts = [{ script: `window.__OHOS_INFO__=${JSON.stringify(this.info())};\n${shim}`, scriptRules: [ORIGIN] }];
    if (AppEnv.diag) {
      // Before the cleanup below: the kill test counts the temp files a killed process left behind.
      this.startDiag();
    }
    // First job in the core's queue, so no write of ours is in flight while stray temp files are removed.
    Core.cleanup(this.bridge.paths.appData).then((n: string) => {
      if (n !== '0') {
        console.warn(`[jotbrew] removed ${n} stray temp files`);
      }
    }).catch((e: Error) => console.error(`[jotbrew] cleanup failed: ${e.message}`));
    if (this.assets.isCurrent()) {
      this.ready = true;
    } else if (this.assets.version === '') {
      this.failed = 'This build carries no frontend (rawfile/web.zip). Build with tools/build-app.ps1.';
    } else {
      this.assets.unpack().then((ms: number) => {
        AppEnv.unpackMs = ms;
        console.info(`[jotbrew] frontend unpacked in ${ms} ms`);
        this.ready = true;
      }).catch((e: Error) => {
        this.failed = `Could not unpack the app's pages: ${e.message}`;
        console.error(`[jotbrew] unpack failed: ${JSON.stringify(e)}`);
      });
    }
  }

  private info(): OhosInfo {
    const i = new OhosInfo();
    try {
      const b = bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT);
      i.version = b.versionName;
      i.bundleName = b.name;
    } catch (e) {
      console.error(`[jotbrew] bundle info: ${JSON.stringify(e)}`);
    }
    i.osVersion = `${deviceInfo.majorVersion}.${deviceInfo.seniorVersion}.${deviceInfo.featureVersion}`;
    i.arch = deviceInfo.abiList.indexOf('x86_64') >= 0 ? 'x86_64' : 'aarch64';
    return i;
  }

  // ---------- Back key ----------
  onBackPress(): boolean {
    // The page decides (shim __OHOS__.onBack: close a dialog, leave the editor, or report a tab root); the answer
    // is async, so tell the system "handled" now and act on it.
    this.controller.runJavaScript('window.__OHOS__&&window.__OHOS__.onBack?window.__OHOS__.onBack():"history"')
      .then((r: string) => this.afterBack(r.replace(/"/g, '')))
      .catch(() => this.afterBack('history'));
    return true;
  }

  private afterBack(answer: string): void {
    if (answer === 'handled') {
      return;
    }
    if (answer === 'history' && this.controller.accessBackward()) {
      this.controller.backward();
      return;
    }
    this.ctx.moveAbilityToBackground().catch((e: Error) => {
      console.error(`[jotbrew] moveAbilityToBackground: ${JSON.stringify(e)}`);
    });
  }

  // ---------- Diagnostics build (rawfile/diag.json) ----------
  private startDiag(): void {
    const k = new KillTest(this.ctx, this.bridge.store, this.bridge.paths.appData);
    this.kill = k;
    const mode = AppEnv.launchParams['killtest'] ?? '';
    const run: Promise<boolean | void> = mode === 'pc-reset' ? k.startPcSeries() : k.resume(mode === 'pc');
    run.then(() => this.refreshDiag()).catch((e: Error) => {
      k.status = 'kill test error: ' + e.message;
      this.refreshDiag();
    });
  }

  private refreshDiag(): void {
    const lines: string[] = [];
    lines.push(`JotBrew ${this.info().version} | ${Core.version()} | web ${this.assets.version}`);
    lines.push(`unpack ${AppEnv.unpackMs} ms | cold start to home ${AppEnv.homeAt > 0 ? AppEnv.homeAt - AppEnv.createdAt : -1} ms`);
    lines.push(`blocked web ${AppEnv.webBlocked} http ${AppEnv.httpBlocked} | http allowed ${AppEnv.httpAllowed}`);
    AppEnv.lastBlocked.slice(-5).forEach((b: string) => lines.push('  ' + b));
    lines.push(`not implemented (${AppEnv.missing.length}): ${AppEnv.missing.join(', ')}`);
    if (this.kill !== undefined) {
      const s = this.kill.summary();
      lines.push(`kill test: ${this.kill.status}`);
      lines.push(`  runs ${s.runs} | store bad ${s.storeBad} missing ${s.storeMissing} | note bad ${s.noteBad} ` +
        `missing ${s.noteMissing} | settings bad ${s.realStoreBad} | killed mid-write ${s.midWrite}`);
    }
    this.diagText = lines.join('\n');
    console.info('[DIAG] ' + this.diagText.replace(/\n/g, ' || '));
  }

  private refreshMemory(): void {
    const own = Number(hidebug.getPss());
    const a: Record<string, Object | null> = {};
    a['prefix'] = this.info().bundleName;
    Core.call('diag.pss', a).then((t: string) => {
      this.diagText = `${this.diagText}\nPSS main (hidebug) ${own} KB\nprocs ${t}`;
      console.info(`[DIAG] pss main ${own} KB procs ${t}`);
    }).catch((e: Error) => {
      this.diagText = `${this.diagText}\nPSS main (hidebug) ${own} KB; procs: ${e.message}`;
    });
  }

  @Builder
  diagPanel() {
    Column() {
      Text(this.diagOpen ? '×' : 'D')
        .fontSize(12)
        .fontColor(Color.White)
        .backgroundColor('#99000000')
        .borderRadius(4)
        .padding(4)
        .onClick(() => {
          this.diagOpen = !this.diagOpen;
          if (this.diagOpen) {
            this.refreshDiag();
          }
        })
      if (this.diagOpen) {
        Scroll() {
          Text(this.diagText)
            .fontSize(10)
            .fontColor(Color.White)
            .width('100%')
        }
        .width('92%')
        .height(220)
        .backgroundColor('#CC000000')
        Row({ space: 6 }) {
          Button('刷新').fontSize(11).height(28).onClick(() => this.refreshDiag())
          Button('内存').fontSize(11).height(28).onClick(() => this.refreshMemory())
          Button('强杀×100').fontSize(11).height(28).onClick(() => {
            this.kill?.startRestartSeries(100).then(() => this.refreshDiag());
          })
          Button('停止').fontSize(11).height(28).onClick(() => {
            this.kill?.stop().then(() => this.refreshDiag());
          })
        }
        .padding(4)
        .backgroundColor('#CC000000')
      }
    }
    .alignItems(HorizontalAlign.End)
    .width('100%')
    .margin({ top: 300 })
    .hitTestBehavior(HitTestMode.Transparent)
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (this.ready) {
        Web({ src: ORIGIN + '/', controller: this.controller })
          .javaScriptAccess(true)
          .domStorageAccess(true)
          .fileAccess(false)
          .mixedMode(MixedMode.None)
          .darkMode(WebDarkMode.Auto)
          .overScrollMode(OverScrollMode.NEVER)
          .javaScriptProxy({
            object: this.bridge,
            name: 'ohosBridge',
            methodList: ['call'],
            controller: this.controller,
            permission: PERMISSION
          })
          .javaScriptOnDocumentStart(this.scripts)
          .onInterceptRequest((event: OnInterceptRequestEvent) => {
            return this.assets.serve(event.request.getRequestUrl());
          })
          .onLoadIntercept((event: OnLoadInterceptEvent) => {
            const url = event.data.getRequestUrl();
            if (isLocalNav(url)) {
              return false;
            }
            AppEnv.webBlocked++;
            AppEnv.noteBlocked('nav', url);
            return true; // M1: no navigation away from the app's own pages
          })
          .onRenderExited((event: OnRenderExitedEvent) => {
            console.error(`[jotbrew] web render process exited: ${event.renderExitReason}`);
          })
          .width('100%')
          .height('100%')
      } else if (this.failed !== '') {
        Text(this.failed)
          .fontSize(14)
          .padding(24)
          .width('100%')
          .height('100%')
      }
      if (AppEnv.diag) {
        this.diagPanel()
      }
    }
    .width('100%')
    .height('100%')
  }
}
