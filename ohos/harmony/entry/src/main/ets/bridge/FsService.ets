import { fileIo as fs } from '@kit.CoreFileKit';
import { PathService } from './PathService';
import { Args, BridgeError, binaryResult, bool, fromB64, num, str, sub } from './Util';

/** Tauri plugin-fs 的命令实现。read 与 write 命令的数据走 base64（见 shim）。 */
export class FsService {
  private paths: PathService;

  constructor(paths: PathService) {
    this.paths = paths;
  }

  private p(a: Args, key: string = 'path', baseKey: string = 'baseDir'): string {
    return this.paths.resolve(str(a, key), num(sub(a, 'options'), baseKey));
  }

  private readAll(path: string): Uint8Array {
    if (!fs.accessSync(path)) {
      throw new BridgeError(`No such file or directory: ${path}`);
    }
    const size = fs.statSync(path).size;
    const buf = new ArrayBuffer(size);
    const f = fs.openSync(path, fs.OpenMode.READ_ONLY);
    try {
      let off = 0;
      while (off < size) {
        const n = fs.readSync(f.fd, buf, { offset: off, length: size - off });
        if (n <= 0) {
          break;
        }
        off += n;
      }
    } finally {
      fs.closeSync(f);
    }
    return new Uint8Array(buf);
  }

  private statObj(path: string, followLink: boolean): Record<string, Object | null> {
    if (!fs.accessSync(path)) {
      throw new BridgeError(`No such file or directory: ${path}`);
    }
    const s = followLink ? fs.statSync(path) : fs.lstatSync(path);
    const r: Record<string, Object | null> = {};
    r['isFile'] = s.isFile();
    r['isDirectory'] = s.isDirectory();
    r['isSymlink'] = s.isSymbolicLink();
    r['size'] = s.size;
    r['mtime'] = s.mtime * 1000;
    r['atime'] = s.atime * 1000;
    r['birthtime'] = s.ctime * 1000;
    r['readonly'] = false;
    r['fileAttributes'] = null;
    r['dev'] = 0;
    r['ino'] = s.ino;
    r['mode'] = s.mode;
    r['nlink'] = 1;
    r['uid'] = s.uid;
    r['gid'] = s.gid;
    r['rdev'] = 0;
    return r;
  }

  private mkdirp(path: string): void {
    if (!fs.accessSync(path)) {
      fs.mkdirSync(path, true);
    }
  }

  private removeAny(path: string, recursive: boolean): void {
    if (!fs.accessSync(path)) {
      throw new BridgeError(`No such file or directory: ${path}`);
    }
    if (fs.lstatSync(path).isDirectory()) {
      if (!recursive && fs.listFileSync(path).length > 0) {
        throw new BridgeError(`Directory not empty: ${path}`);
      }
      fs.rmdirSync(path);
    } else {
      fs.unlinkSync(path);
    }
  }

  /** 返回 undefined 表示该命令不归本服务 */
  handle(op: string, a: Args, binary: Uint8Array | undefined, headers: Args): Object | null | undefined {
    switch (op) {
      case 'exists':
        return fs.accessSync(this.p(a));
      case 'read_file':
      case 'read_text_file':
        return binaryResult(this.readAll(this.p(a)));
      case 'write_file':
      case 'write_text_file': {
        // 路径与选项在 headers 里（path 为 URI 编码，options 为 JSON 字符串）
        const hp = str(headers, 'path');
        const optStr = str(headers, 'options');
        const opts: Args = optStr && optStr !== 'undefined' ? (JSON.parse(optStr) as Args) : ({} as Args);
        const path = this.paths.resolve(decodeURIComponent(hp), num(opts, 'baseDir'));
        const parent = path.substring(0, path.lastIndexOf('/'));
        if (parent) {
          this.mkdirp(parent);
        }
        const mode = fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY | (bool(opts, 'append') ? fs.OpenMode.APPEND : fs.OpenMode.TRUNC);
        const f = fs.openSync(path, mode);
        try {
          if (binary && binary.byteLength > 0) {
            const ab = binary.buffer.slice(binary.byteOffset, binary.byteOffset + binary.byteLength) as ArrayBuffer;
            fs.writeSync(f.fd, ab);
          }
        } finally {
          fs.closeSync(f);
        }
        return null;
      }
      case 'mkdir': {
        const path = this.p(a);
        if (bool(sub(a, 'options'), 'recursive', false)) {
          this.mkdirp(path);
        } else {
          fs.mkdirSync(path);
        }
        return null;
      }
      case 'read_dir': {
        const path = this.p(a);
        if (!fs.accessSync(path)) {
          throw new BridgeError(`No such file or directory: ${path}`);
        }
        const out: Array<Record<string, Object | null>> = [];
        for (const name of fs.listFileSync(path)) {
          const s = fs.lstatSync(`${path}/${name}`);
          const e: Record<string, Object | null> = {};
          e['name'] = name;
          e['isDirectory'] = s.isDirectory();
          e['isFile'] = s.isFile();
          e['isSymlink'] = s.isSymbolicLink();
          out.push(e);
        }
        return out;
      }
      case 'remove':
        this.removeAny(this.p(a), bool(sub(a, 'options'), 'recursive'));
        return null;
      case 'rename': {
        const o = sub(a, 'options');
        const from = this.paths.resolve(str(a, 'oldPath'), num(o, 'oldPathBaseDir'));
        const to = this.paths.resolve(str(a, 'newPath'), num(o, 'newPathBaseDir'));
        fs.renameSync(from, to);
        return null;
      }
      case 'copy_file': {
        const o = sub(a, 'options');
        const from = this.paths.resolve(str(a, 'fromPath'), num(o, 'fromPathBaseDir'));
        const to = this.paths.resolve(str(a, 'toPath'), num(o, 'toPathBaseDir'));
        fs.copyFileSync(from, to);
        return null;
      }
      case 'stat':
        return this.statObj(this.p(a), true);
      case 'lstat':
        return this.statObj(this.p(a), false);
      case 'size':
        return fs.statSync(this.p(a)).size;
      case 'truncate': {
        fs.truncateSync(this.p(a), num(a, 'len'));
        return null;
      }
      default:
        return undefined;
    }
  }
}
