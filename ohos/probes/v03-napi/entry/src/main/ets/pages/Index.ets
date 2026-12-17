// V-03 probe page: calls the Rust core through libentry.so and prints PASS/FAIL per check.
// 依据: 「使用Node-API实现跨语言交互开发流程」 ArkTS 侧 import 'libentry.so' 写法 (API 26.0.0)
// https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/use-napi-process
import nativeModule from 'libentry.so';
// 依据: 「应用沙箱目录」filesDir、「js-apis-file-statvfs」示例中 this.getUIContext().getHostContext() as common.UIAbilityContext (API 26.0.0)
// https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/app-sandbox-directory
import { common } from '@kit.AbilityKit';

const MB: number = 1024 * 1024;

@Entry
@Component
struct Index {
  @State lines: string[] = [];

  private add(line: string): void {
    this.lines = this.lines.concat([line]);
    // shortcut: log in 800-char pieces so long JSON survives the per-line log limit; use a file export if it grows.
    for (let i = 0; i < line.length; i += 800) {
      console.info('[V03] ' + (i / 800) + ' ' + line.substring(i, i + 800));
    }
  }

  aboutToAppear(): void {
    this.runAll();
  }

  private runAll(): void {
    this.lines = [];
    try {
      const p: number = nativeModule.ping();
      this.add((p === 42 ? 'PASS' : 'FAIL') + ' ping=' + p);
    } catch (e) {
      this.add('FAIL ping threw ' + JSON.stringify(e));
    }
    try {
      const t0: number = Date.now();
      const s: string = nativeModule.selfTest();
      this.add((s.indexOf('panic') < 0 ? 'PASS' : 'FAIL') + ' selfTest ' + (Date.now() - t0) + 'ms ' + s);
    } catch (e) {
      this.add('FAIL selfTest threw ' + JSON.stringify(e));
    }
    try {
      const r: number = nativeModule.panicTest();
      this.add((r === 1 ? 'PASS' : 'FAIL') + ' panic caught by catch_unwind=' + r);
    } catch (e) {
      this.add('FAIL panicTest threw ' + JSON.stringify(e));
    }
    try {
      const buf: ArrayBuffer = new ArrayBuffer(MB);
      const u8: Uint8Array = new Uint8Array(buf);
      for (let i = 0; i < MB; i++) {
        u8[i] = i % 251;
      }
      const t0: number = Date.now();
      let res = nativeModule.echoBytes(buf);
      for (let k = 0; k < 19; k++) {
        res = nativeModule.echoBytes(buf);
      }
      const ms: number = (Date.now() - t0) / 20;
      const out: Uint8Array = new Uint8Array(res.buffer);
      let ok: boolean = out.length === MB;
      for (let i = 0; ok && i < MB; i += 4099) {
        ok = out[i] === u8[MB - 1 - i];
      }
      this.add((ok ? 'PASS' : 'FAIL') + ' echoBytes 1MB avg ' + ms.toFixed(2) + 'ms sha256=' + res.sha256);
    } catch (e) {
      this.add('FAIL echoBytes threw ' + JSON.stringify(e));
    }
    try {
      const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const t0: number = Date.now();
      const r: string = nativeModule.sqliteProbe(ctx.filesDir);
      this.add((r.indexOf('panic') < 0 ? 'INFO' : 'FAIL') + ' sqliteProbe ' + (Date.now() - t0) + 'ms ' + r);
    } catch (e) {
      this.add('FAIL sqliteProbe threw ' + JSON.stringify(e));
    }
    try {
      const t0: number = Date.now();
      nativeModule.slowTask(300, (code: number, msg: string, onJsThread: boolean) => {
        this.add((code === 0 && onJsThread ? 'PASS' : 'FAIL') + ' slowTask cb after ' + (Date.now() - t0) +
          'ms onJsThread=' + onJsThread + ' ' + msg);
      });
      this.add('INFO slowTask(300) started');
    } catch (e) {
      this.add('FAIL slowTask threw ' + JSON.stringify(e));
    }
  }

  build() {
    Column({ space: 8 }) {
      Text('V-03 Rust → N-API probe').fontSize(20).fontWeight(FontWeight.Bold)
      Button('Run again').onClick(() => this.runAll())
      List({ space: 4 }) {
        ForEach(this.lines, (l: string, i: number) => {
          ListItem() {
            Text(l).fontSize(12).fontColor(l.startsWith('PASS') ? '#0a7d2c' : (l.startsWith('FAIL') ? '#b00020' : '#333333'))
          }
        }, (l: string, i: number) => i + ':' + l)
      }.layoutWeight(1).width('100%')
    }.padding(12).width('100%').height('100%')
  }
}
