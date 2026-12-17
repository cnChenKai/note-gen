import { Core, CoreArgs } from '../native/Core';
import { PathService } from './PathService';
import { Args, BridgeError, RawJson, str } from './Util';

/**
 * tauri-plugin-sql 2.3.0 (`plugin:sql|load/execute/select/close`) on the Rust core's bundled SQLite
 * (libsqlite3-sys 0.30.1, the copy the desktop's sqlx links). Binding and decoding rules are in core/src/sql.rs.
 * `sqlite:<name>` resolves under AppConfig like the plugin's path_mapper (wrapper.rs); here AppConfig = AppData.
 * Results come back as JSON text from the core and are passed to the page without re-parsing.
 */
export class SqlService {
  private paths: PathService;
  private dbPath: Map<string, string> = new Map();

  constructor(paths: PathService) {
    this.paths = paths;
  }

  private resolve(db: string): string {
    const i = db.indexOf(':');
    if (i < 0 || db.substring(0, i) !== 'sqlite') {
      throw new BridgeError(`invalid connection url: ${db}`);
    }
    const rest = db.substring(i + 1);
    return rest.startsWith('/') ? rest : `${this.paths.appData}/${rest}`;
  }

  private loaded(a: Args): string {
    const db = str(a, 'db');
    const p = this.dbPath.get(db);
    if (p === undefined) {
      throw new BridgeError(`database ${db} not loaded`);
    }
    return p;
  }

  private args(path: string, a: Args): CoreArgs {
    const c: CoreArgs = {};
    c['path'] = path;
    c['query'] = str(a, 'query');
    const v = a['values'];
    c['values'] = Array.isArray(v) ? v : [];
    return c;
  }

  /** upstream `execute_record_transaction` (record_transaction.rs): one transaction on sqlite:note.db. */
  recordTransaction(a: Args): Promise<Object | null> {
    const path = this.dbPath.get('sqlite:note.db');
    if (path === undefined) {
      throw new BridgeError('Record database is not loaded');
    }
    const c: CoreArgs = {};
    c['path'] = path;
    const s = a['statements'];
    c['statements'] = Array.isArray(s) ? s : [];
    return Core.call('sql.record_transaction', c).then((): null => null);
  }

  handle(op: string, a: Args): Promise<Object | null> | undefined {
    switch (op) {
      case 'load': {
        const db = str(a, 'db');
        const path = this.resolve(db);
        this.paths.ensureDir(path.substring(0, path.lastIndexOf('/')));
        const c: CoreArgs = {};
        c['path'] = path;
        return Core.call('sql.load', c).then((): Object => {
          this.dbPath.set(db, path);
          return db;
        });
      }
      case 'execute':
        return Core.call('sql.execute', this.args(this.loaded(a), a)).then((t: string): Object => new RawJson(t));
      case 'select':
        return Core.call('sql.select', this.args(this.loaded(a), a)).then((t: string): Object => new RawJson(t));
      case 'close': {
        const db = a['db'];
        const c: CoreArgs = {};
        if (typeof db === 'string') {
          c['path'] = this.loaded(a);
        } else {
          c['path'] = null;
        }
        return Core.call('sql.close', c).then((): Object => {
          if (typeof db === 'string') {
            this.dbPath.delete(db as string);
          } else {
            this.dbPath.clear();
          }
          return true;
        });
      }
      default:
        return undefined;
    }
  }
}
