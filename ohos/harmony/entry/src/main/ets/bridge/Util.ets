import { util } from '@kit.ArkTS';

export type Args = Record<string, Object | null>;

export function str(a: Args, k: string, d: string = ''): string {
  const v = a[k];
  return typeof v === 'string' ? v : d;
}

export function num(a: Args, k: string, d: number = 0): number {
  const v = a[k];
  return typeof v === 'number' ? v : d;
}

export function bool(a: Args, k: string, d: boolean = false): boolean {
  const v = a[k];
  return typeof v === 'boolean' ? v : d;
}

/** 取子对象，缺省返回空对象 */
export function sub(a: Args, k: string): Args {
  const v = a[k];
  if (v !== undefined && v !== null && typeof v === 'object' && !Array.isArray(v)) {
    return v as Args;
  }
  return {} as Args;
}

/** 命令失败：抛出后由 Bridge 转成 {"err": msg} */
export class BridgeError extends Error {
  constructor(msg: string) {
    super(msg);
  }
}

// Base64Helper refuses empty input ("The type of Parameter must be string and the length greater than 0",
// emulator run M1-01: creating an empty note), so empty data is handled here.
export function toB64(data: Uint8Array): string {
  return data.byteLength === 0 ? '' : new util.Base64Helper().encodeToStringSync(data, util.Type.BASIC);
}

export function fromB64(s: string): Uint8Array {
  return s.length === 0 ? new Uint8Array(0) : new util.Base64Helper().decodeSync(s, util.Type.BASIC);
}

/** A result that is already JSON text (from the Rust core): the bridge splices it in without re-encoding. */
export class RawJson {
  readonly text: string;

  constructor(text: string) {
    this.text = text;
  }
}

/** 约定的二进制返回值格式，shim 会还原成 ArrayBuffer */
export function binaryResult(data: Uint8Array): Record<string, Object | null> {
  const r: Record<string, Object | null> = {};
  r['__b64'] = toB64(data);
  return r;
}
