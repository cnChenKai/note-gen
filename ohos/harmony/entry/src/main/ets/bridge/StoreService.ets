import { fileIo as fs } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { PathService } from './PathService';
import { Args, BridgeError, num, str } from './Util';

class StoreFile {
  path: string;
  data: Map<string, Object | null> = new Map();
  timer: number = -1;

  constructor(path: string) {
    this.path = path;
  }
}

/** Tauri plugin-store：JSON 文件放在 AppData 下，格式与上游一致（顶层对象）。 */
export class StoreService {
  private stores: Map<number, StoreFile> = new Map();
  private byPath: Map<string, number> = new Map();
  private nextRid: number = 1000;

  private paths: PathService;

  constructor(paths: PathService) {
    this.paths = paths;
  }

  private get(a: Args): StoreFile {
    const s = this.stores.get(num(a, 'rid'));
    if (!s) {
      throw new BridgeError('store resource not found');
    }
    return s;
  }

  private loadFile(s: StoreFile): void {
    if (fs.accessSync(s.path)) {
      const f = fs.openSync(s.path, fs.OpenMode.READ_ONLY);
      try {
        const size = fs.statSync(s.path).size;
        const buf = new ArrayBuffer(size);
        fs.readSync(f.fd, buf);
        const txt = util.TextDecoder.create('utf-8').decodeToString(new Uint8Array(buf));
        s.data = new Map();
        if (txt.trim().length > 0) {
          const o = JSON.parse(txt) as Record<string, Object | null>;
          for (const k of Object.keys(o)) {
            s.data.set(k, o[k]);
          }
        }
      } finally {
        fs.closeSync(f);
      }
    }
  }

  private saveNow(s: StoreFile): void {
    const parent = s.path.substring(0, s.path.lastIndexOf('/'));
    this.paths.ensureDir(parent);
    // 先写临时文件再改名，避免写一半断电损坏
    const tmp = `${s.path}.tmp`;
    const f = fs.openSync(tmp, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY | fs.OpenMode.TRUNC);
    try {
      const o: Record<string, Object | null> = {};
      s.data.forEach((v: Object | null, k: string) => {
        o[k] = v;
      });
      fs.writeSync(f.fd, JSON.stringify(o));
    } finally {
      fs.closeSync(f);
    }
    fs.renameSync(tmp, s.path);
  }

  private scheduleSave(s: StoreFile): void {
    if (s.timer !== -1) {
      clearTimeout(s.timer);
    }
    s.timer = setTimeout(() => {
      s.timer = -1;
      this.saveNow(s);
    }, 100);
  }

  handle(op: string, a: Args): Object | null | undefined {
    switch (op) {
      case 'load': {
        const rel = str(a, 'path');
        const full = this.paths.resolve(rel, 14);
        let rid = this.byPath.get(full);
        if (rid === undefined) {
          rid = this.nextRid++;
          const s = new StoreFile(full);
          this.loadFile(s);
          this.stores.set(rid, s);
          this.byPath.set(full, rid);
        }
        return rid;
      }
      case 'get_store': {
        const rid = this.byPath.get(this.paths.resolve(str(a, 'path'), 14));
        return rid === undefined ? null : rid;
      }
      case 'get': {
        const s = this.get(a);
        const k = str(a, 'key');
        const exists = s.data.has(k);
        const v = s.data.get(k);
        const out: Array<Object | null> = [exists && v !== undefined ? v : null, exists];
        return out;
      }
      case 'has':
        return this.get(a).data.has(str(a, 'key'));
      case 'set': {
        const s = this.get(a);
        const v = a['value'];
        s.data.set(str(a, 'key'), v === undefined ? null : v);
        this.scheduleSave(s);
        return null;
      }
      case 'delete': {
        const s = this.get(a);
        const k = str(a, 'key');
        const had = s.data.delete(k);
        if (had) {
          this.scheduleSave(s);
        }
        return had;
      }
      case 'clear':
      case 'reset': {
        const s = this.get(a);
        s.data = new Map();
        this.scheduleSave(s);
        return null;
      }
      case 'keys':
        return Array.from(this.get(a).data.keys());
      case 'values': {
        return Array.from(this.get(a).data.values());
      }
      case 'entries': {
        const out: Array<Array<Object | null>> = [];
        this.get(a).data.forEach((v: Object | null, k: string) => {
          out.push([k, v]);
        });
        return out;
      }
      case 'length':
        return this.get(a).data.size;
      case 'reload': {
        const s = this.get(a);
        this.loadFile(s);
        return null;
      }
      case 'save': {
        const s = this.get(a);
        if (s.timer !== -1) {
          clearTimeout(s.timer);
          s.timer = -1;
        }
        this.saveNow(s);
        return null;
      }
      default:
        return undefined;
    }
  }
}
