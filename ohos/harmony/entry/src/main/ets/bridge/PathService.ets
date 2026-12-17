import { common } from '@kit.AbilityKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { Args, num, str, BridgeError } from './Util';

/** Tauri BaseDirectory 枚举 → 应用沙箱目录。数字见 @tauri-apps/api/path。 */
export class PathService {
  private files: string;
  private cache: string;
  private temp: string;
  private resource: string;

  constructor(ctx: common.UIAbilityContext) {
    this.files = ctx.filesDir;
    this.cache = ctx.cacheDir;
    this.temp = ctx.tempDir;
    this.resource = ctx.resourceDir;
  }

  base(dir: number): string {
    let p: string;
    switch (dir) {
      case 2: case 16: p = this.cache; break; // Cache / AppCache
      case 3: case 13: p = `${this.files}/appconfig`; break; // Config / AppConfig
      case 4: case 5: case 14: case 15: p = `${this.files}/appdata`; break; // Data/LocalData/AppData/AppLocalData
      case 11: p = this.resource; break;
      case 12: p = this.temp; break;
      case 17: p = `${this.files}/logs`; break;
      case 21: p = this.files; break; // Home
      case 1: p = `${this.files}/audio`; break;
      case 6: p = `${this.files}/documents`; break;
      case 7: p = `${this.files}/downloads`; break;
      case 8: p = `${this.files}/pictures`; break;
      case 9: p = `${this.files}/public`; break;
      case 10: p = `${this.files}/videos`; break;
      case 18: p = `${this.files}/desktop`; break;
      case 19: p = `${this.files}/bin`; break;
      case 20: p = `${this.files}/fonts`; break;
      case 22: p = `${this.files}/runtime`; break;
      case 23: p = `${this.files}/templates`; break;
      default: throw new BridgeError(`unknown base directory ${dir}`);
    }
    return p;
  }

  /** resolve_directory：目录必要时创建，Tauri 也保证返回的目录可用 */
  resolveDirectory(a: Args): string {
    const dir = this.base(num(a, 'directory'));
    this.ensureDir(dir);
    const sub = str(a, 'path');
    return sub ? `${dir}/${sub}`.replace(/\/+/g, '/') : dir;
  }

  /** fs 插件的 options.baseDir：相对路径挂到基准目录，绝对路径原样 */
  resolve(path: string, baseDir: number): string {
    if (path.startsWith('/')) {
      return path;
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
