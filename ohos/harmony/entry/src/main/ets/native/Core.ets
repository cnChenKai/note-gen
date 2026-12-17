// ArkTS side of the Rust core (core/, via libentry.so). Every call is queued on the core's single worker thread,
// so writes land in the order they were made and SQLite/fsync never run on the UI thread.
// 依据: 「使用Node-API实现跨语言交互开发流程」 ArkTS 侧 import 'libentry.so' 写法 (API 26.0.0)
// https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/use-napi-process
import core from 'libentry.so';
import { util } from '@kit.ArkTS';

export type CoreArgs = Record<string, Object | null>;

export class Core {
  /** Resolves with the result as JSON text; rejects with an Error whose message is the core's error text. */
  static call(cmd: string, args: CoreArgs, data?: ArrayBuffer): Promise<string> {
    return core.invoke(cmd, JSON.stringify(args), data);
  }

  static version(): string {
    return core.version();
  }

  /** Atomic file replace (tmp -> fsync -> rename -> fsync dir), or append + fsync. */
  static writeFile(path: string, data: ArrayBuffer, append: boolean = false, create: boolean = true,
    createNew: boolean = false): Promise<string> {
    const a: CoreArgs = {};
    a['path'] = path;
    a['append'] = append;
    a['create'] = create;
    a['createNew'] = createNew;
    return Core.call('fs.write', a, data);
  }

  static writeText(path: string, text: string): Promise<string> {
    if (text.length === 0) {
      return Core.writeFile(path, new ArrayBuffer(0)); // encodeInto('') gives no buffer (emulator run M1-01)
    }
    const bytes = new util.TextEncoder().encodeInto(text);
    return Core.writeFile(path, bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength) as ArrayBuffer);
  }

  /** Remove stray temp files a killed process left under dir. Resolves with the count as text. */
  static cleanup(dir: string): Promise<string> {
    const a: CoreArgs = {};
    a['dir'] = dir;
    return Core.call('core.cleanup', a);
  }
}

/** Same marker as core/src/files.rs TMP_MARK: listings hide in-flight temp files. */
export function isCoreTempName(name: string): boolean {
  return name.startsWith('.') && name.indexOf('.ngtmp-') >= 0;
}
