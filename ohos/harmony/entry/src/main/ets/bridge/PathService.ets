import { common } from '@kit.AbilityKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { Args, num, str, BridgeError } from './Util';

/**
 * Tauri BaseDirectory (numbers from @tauri-apps/api path.js) -> app sandbox directories.
 *
 * AppConfig, AppData and AppLocalData share one directory, `<filesDir>/appdata`: tauri-plugin-sql opens
 * `sqlite:note.db` under app_config_dir while upstream's Rust (backup, self-hosted sync) and plugin-store use
 * app_data_dir; on Windows/macOS those are the same directory, so this keeps the desktop layout
 * (docs/ARCHITECTURE.md §4.3).
 * 依据: 「应用沙箱目录」filesDir / cacheDir / tempDir 的用途与清理规则；业务数据不放 cache/temp（会被系统清理）
 * https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/app-sandbox-directory (API 26.0.0)
 */
export class PathService {
  readonly files: string;
  readonly appData: string;
  private cache: string;
  private temp: string;
  private resource: string;

  constructor(ctx: common.UIAbilityContext) {
    this.files = ctx.filesDir;
    this.appData = `${ctx.filesDir}/appdata`;
    this.cache = ctx.cacheDir;
    this.temp = ctx.tempDir;
    this.resource = ctx.resourceDir;
  }

  base(dir: number): string {
    switch (dir) {
      case 3: case 4: case 5: case 13: case 14: case 15:
        return this.appData; // Config, Data, LocalData, AppConfig, AppData, AppLocalData
      case 2: case 16:
        return this.cache; // Cache, AppCache
      case 11:
        return this.resource;
      case 12:
        return this.temp;
      case 17:
        return `${this.files}/logs`;
      case 21:
        return this.files; // Home
      case 1:
        return `${this.files}/audio`;
      case 6:
        return `${this.files}/documents`;
      case 7:
        return `${this.files}/downloads`;
      case 8:
        return `${this.files}/pictures`;
      case 9:
        return `${this.files}/public`;
      case 10:
        return `${this.files}/videos`;
      case 18:
        return `${this.files}/desktop`;
      case 19:
        return `${this.files}/bin`;
      case 20:
        return `${this.files}/fonts`;
      case 22:
        return `${this.files}/runtime`;
      case 23:
        return `${this.files}/templates`;
      default:
        throw new BridgeError(`unknown base directory ${dir}`);
    }
  }

  /** resolve_directory: Tauri returns an existing directory, so create it when missing. */
  resolveDirectory(a: Args): string {
    const dir = this.base(num(a, 'directory'));
    if (dir !== this.resource) {
      this.ensureDir(dir);
    }
    const sub = str(a, 'path');
    return sub ? `${dir}/${sub}`.replace(/\/+/g, '/') : dir;
  }

  /** fs options.baseDir: a relative path is joined to the base directory, an absolute path is kept. */
  resolve(path: string, baseDir: number): string {
    if (path.startsWith('/')) {
      return path;
    }
    if (path.startsWith('file://')) {
      return decodeURIComponent(path.substring(7));
    }
    if (baseDir > 0) {
      return `${this.base(baseDir)}/${path}`.replace(/\/+/g, '/');
    }
    throw new BridgeError(`relative path without baseDir: ${path}`);
  }

  ensureDir(p: string): void {
    if (!fs.accessSync(p)) {
      fs.mkdirSync(p, true);
    }
  }
}
