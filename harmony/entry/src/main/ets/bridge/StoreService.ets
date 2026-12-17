import { fileIo as fs } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { Core } from '../native/Core';
import { PathService } from './PathService';
import { Args, BridgeError, num, str } from './Util';

const DEFAULT_DEBOUNCE_MS: number = 100;

class StoreFile {
  path: string;
  data: Map<string, Object | null> = new Map();
  timer: number = -1;
  /** < 0: auto save off (autoSave: false) */
  debounceMs: number = DEFAULT_DEBOUNCE_MS;

  constructor(path: string) {
    this.path = path;
  }
}

/**
 * tauri-plugin-store 2.3.0 on the sandbox. Behaviour read from the plugin source (store-v2.3.0 lib.rs/store.rs):
 * - load(path, autoSave?, createNew?) resolves a relative path under AppData and returns the same resource id
 *   for a path that is already loaded; autoSave: true/omitted = save 100 ms after the last change, a number =
 *   that debounce in ms, false = only on save().
 * - the file is pretty JSON of one object (serde_json::to_vec_pretty), the same text JSON.stringify(o, null, 2)
 *   gives.
 * Saving goes through the Rust core's atomic replace (tmp -> fsync -> rename -> fsync dir), so a killed process
 * leaves the old or the new store.json, never half of it (V-10). The desktop writes in place.
 */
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
    s.data = new Map();
    if (!fs.accessSync(s.path)) {
      return;
    }
    const f = fs.openSync(s.path, fs.OpenMode.READ_ONLY);
    let txt = '';
    try {
      const size = fs.statSync(s.path).size;
      const buf = new ArrayBuffer(size);
      let off = 0;
      while (off < size) {
        const n = fs.readSync(f.fd, buf, { offset: off, length: size - off });
        if (n <= 0) {
          break;
        }
        off += n;
      }
      txt = util.TextDecoder.create('utf-8').decodeToString(new Uint8Array(buf, 0, off));
    } finally {
      fs.closeSync(f);
    }
    if (txt.trim().length === 0) {
      return;
    }
    let o: Record<string, Object | null>;
    try {
      o = JSON.parse(txt) as Record<string, Object | null>;
    } catch (e) {
      // The desktop ignores a load error and starts empty (store.rs build_inner: `let _ = store_inner.load()`),
      // so the next save overwrites the file. Same here, but the unreadable file is kept next to it first.
      const keep = `${s.path}.corrupt-${Date.now()}`;
      fs.renameSync(s.path, keep);
      console.error(`[store] ${s.path} is not valid JSON; kept as ${keep}, starting empty`);
      return;
    }
    Object.keys(o).forEach((k: string) => {
      s.data.set(k, o[k]);
    });
  }

  private serialize(s: StoreFile): string {
    const o: Record<string, Object | null> = {};
    s.data.forEach((v: Object | null, k: string) => {
      o[k] = v;
    });
    return JSON.stringify(o, null, 2);
  }

  /** Queue an atomic save in the core. Returned promise settles when the file is durable. */
  saveNow(s: StoreFile): Promise<string> {
    if (s.timer !== -1) {
      clearTimeout(s.timer);
      s.timer = -1;
    }
    const parent = s.path.substring(0, s.path.lastIndexOf('/'));
    this.paths.ensureDir(parent);
    return Core.writeText(s.path, this.serialize(s));
  }

  private changed(s: StoreFile): void {
    if (s.debounceMs < 0) {
      return;
    }
    if (s.timer !== -1) {
      clearTimeout(s.timer);
    }
    s.timer = setTimeout(() => {
      s.timer = -1;
      this.saveNow(s).catch((e: Error) => {
        console.error(`[store] auto save ${s.path} failed: ${e.message}`);
      });
    }, s.debounceMs);
  }

  private open(a: Args): number {
    const full = this.paths.resolve(str(a, 'path'), 14);
    let rid = this.byPath.get(full);
    const createNew = a['createNew'] === true;
    if (rid !== undefined && !createNew) {
      return rid;
    }
    const s = new StoreFile(full);
    const auto = a['autoSave'];
    if (auto === false) {
      s.debounceMs = -1;
    } else if (typeof auto === 'number') {
      s.debounceMs = auto as number;
    }
    if (!createNew) {
      this.loadFile(s);
    }
    rid = this.nextRid++;
    this.stores.set(rid, s);
    this.byPath.set(full, rid);
    return rid;
  }

  handle(op: string, a: Args): Object | null | undefined | Promise<Object | null> {
    switch (op) {
      case 'load':
        return this.open(a);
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
        this.changed(s);
        return null;
      }
      case 'delete': {
        const s = this.get(a);
        const had = s.data.delete(str(a, 'key'));
        if (had) {
          this.changed(s);
        }
        return had;
      }
      case 'clear':
      case 'reset': {
        const s = this.get(a);
        s.data = new Map();
        this.changed(s);
        return null;
      }
      case 'keys':
        return Array.from(this.get(a).data.keys());
      case 'values':
        return Array.from(this.get(a).data.values());
      case 'entries': {
        const out: Array<Array<Object | null>> = [];
        this.get(a).data.forEach((v: Object | null, k: string) => {
          out.push([k, v]);
        });
        return out;
      }
      case 'length':
        return this.get(a).data.size;
      case 'reload':
        this.loadFile(this.get(a));
        return null;
      case 'save':
        return this.saveNow(this.get(a)).then((): null => null);
      default:
        return undefined;
    }
  }

  /** Kill test: the same save path the frontend uses, for a store at an absolute path. */
  saveFor(path: string, entries: Map<string, Object | null>): Promise<string> {
    const s = new StoreFile(path);
    s.data = entries;
    s.debounceMs = -1;
    return this.saveNow(s);
  }
}
