// Rust core via N-API (napi_init.cpp). 依据: 「使用Node-API实现跨语言交互开发流程」 index.d.ts + oh-package.json5 写法
// https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/use-napi-process (API 26.0.0)

/** Queue a core command; resolves with the result as JSON text, rejects with an Error carrying the message. */
export const invoke: (cmd: string, argsJson: string, data?: ArrayBuffer) => Promise<string>;
/** Core build version, e.g. "notegen-core 0.1.0". */
export const version: () => string;
