// 依据: 「使用Node-API实现跨语言交互开发流程」 index.d.ts + oh-package.json5 写法
// https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/use-napi-process (API 26.0.0)
export interface EchoResult {
  buffer: ArrayBuffer;
  sha256: string;
}
export const ping: () => number;
export const selfTest: () => string;
export const panicTest: () => number;
export const sqliteProbe: (dir: string) => string;
export const echoBytes: (buf: ArrayBuffer) => EchoResult;
export const slowTask: (ms: number, cb: (code: number, msg: string, onJsThread: boolean) => void) => void;
