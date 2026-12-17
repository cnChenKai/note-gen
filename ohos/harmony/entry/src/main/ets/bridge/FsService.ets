import { fileIo as fs } from '@kit.CoreFileKit';
import { Core, isCoreTempName } from '../native/Core';
import { PathService } from './PathService';
import { Args, BridgeError, binaryResult, bool, num, str, sub } from './Util';

/**
 * tauri-plugin-fs 2.4.0 commands the frontend uses (68 exists, 50 readFile, 49 mkdir, 39 readTextFile, 33 writeFile,
 * 28 readDir, 22 writeTextFile, 19 remove, 17 lstat, 14 stat, 10 copyFile, 7 rename import sites in upstream src/).
 * Reads and metadata use fileIo directly; every write goes through the Rust core so a whole-file write is atomic
 * (tmp -> fsync -> rename, V-10) and ordered with store saves. Read data travels as base64 (see the shim).
 * Write options follow the plugin's write_file: create (default true), createNew, append; the parent directory
 * is not created.
 * 依据: @ohos.file.fs accessSync/statSync/lstatSync/openSync/readSync/mkdirSync/listFileSync/rmdirSync（删除目录及其
 * 所有子目录和文件）/unlinkSync/renameSync/copyFileSync/truncateSync；Stat.mtime/atime/ctime 为秒、ino 为 bigint
 * https://developer.huawei.com/consumer/cn/doc/harmonyos-references/js-apis-file-fs (API 26.0.0)
 */
export class FsService {
  private paths: PathService;

  constructor(paths: PathService) {
    this.paths = paths;
  }

  private p(a: Args, key: string = 'path', baseKey: string = 'baseDir'): string {
    return this.paths.resolve(str(a, key), num(sub(a, 'options'), baseKey));
  }

  private missing(path: string): BridgeError {
    return new BridgeError(`failed to open file at path: ${path} with error: No such file or directory (os error 2)`);
  }

  private readAll(path: string): Uint8Array {
    if (!fs.accessSync(path)) {
      throw this.missing(path);
    }
    const size = fs.statSync(path).size;
    const buf = new ArrayBuffer(size);
    const f = fs.openSync(path, fs.OpenMode.READ_ONLY);
    let off = 0;
    try {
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
    return new Uint8Array(buf, 0, off);
  }

  private statObj(path: string, followLink: boolean): Record<string, Object | null> {
    if (!fs.accessSync(path)) {
      throw this.missing(path);
    }
    const s = followLink ? fs.statSync(path) : fs.lstatSync(path);
    const r: Record<string, Object | null> = {};
    r['isFile'] = s.isFile();
    r['isDirectory'] = s.isDirectory();
    r['isSymlink'] = s.isSymbolicLink();
    r['size'] = s.size;
    r['mtime'] = s.mtime * 1000; // seconds -> ms, as the plugin's FileInfo
    r['atime'] = s.atime * 1000;
    r['birthtime'] = s.ctime * 1000;
    r['readonly'] = false;
    r['fileAttributes'] = null;
    r['dev'] = 0;
    r['ino'] = Number(s.ino); // bigint cannot go through JSON
    r['mode'] = s.mode;
    r['nlink'] = 1;
    r['uid'] = s.uid;
    r['gid'] = s.gid;
    r['rdev'] = 0;
    r['blksize'] = null;
    r['blocks'] = null;
    return r;
  }

  private removeAny(path: string, recursive: boolean): void {
    if (!fs.accessSync(path)) {
      throw this.missing(path);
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

  private write(headers: Args, binary: Uint8Array | undefined): Promise<Object | null> {
    const optStr = str(headers, 'options');
    const opts: Args = optStr && optStr !== 'undefined' ? (JSON.parse(optStr) as Args) : ({} as Args);
    const path = this.paths.resolve(decodeURIComponent(str(headers, 'path')), num(opts, 'baseDir'));
    const data: ArrayBuffer = binary && binary.byteLength > 0
      ? binary.buffer.slice(binary.byteOffset, binary.byteOffset + binary.byteLength) as ArrayBuffer
      : new ArrayBuffer(0);
    return Core.writeFile(path, data, bool(opts, 'append'), bool(opts, 'create', true), bool(opts, 'createNew'))
      .then((): null => null);
  }

  /** undefined = not a command of this service */
  handle(op: string, a: Args, binary: Uint8Array | undefined, headers: Args):
    Object | null | undefined | Promise<Object | null> {
    switch (op) {
      case 'exists':
        return fs.accessSync(this.p(a));
      case 'read_file':
      case 'read_text_file':
        return binaryResult(this.readAll(this.p(a)));
      case 'write_file':
      case 'write_text_file':
        return this.write(headers, binary);
      case 'mkdir': {
        const path = this.p(a);
        if (bool(sub(a, 'options'), 'recursive', false)) {
          this.paths.ensureDir(path);
        } else {
          fs.mkdirSync(path);
        }
        return null;
      }
      case 'read_dir': {
        const path = this.p(a);
        if (!fs.accessSync(path)) {
          throw this.missing(path);
        }
        const out: Array<Record<string, Object | null>> = [];
        for (const name of fs.listFileSync(path)) {
          if (isCoreTempName(name)) {
            continue; // an atomic write in flight
          }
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
        fs.renameSync(this.paths.resolve(str(a, 'oldPath'), num(o, 'oldPathBaseDir')),
          this.paths.resolve(str(a, 'newPath'), num(o, 'newPathBaseDir')));
        return null;
      }
      case 'copy_file': {
        const o = sub(a, 'options');
        fs.copyFileSync(this.paths.resolve(str(a, 'fromPath'), num(o, 'fromPathBaseDir')),
          this.paths.resolve(str(a, 'toPath'), num(o, 'toPathBaseDir')));
        return null;
      }
      case 'stat':
        return this.statObj(this.p(a), true);
      case 'lstat':
        return this.statObj(this.p(a), false);
      case 'size':
        return fs.statSync(this.paths.resolve(str(a, 'path'), 0)).size;
      case 'truncate':
        fs.truncateSync(this.p(a), num(a, 'len'));
        return null;
      default:
        return undefined;
    }
  }
}
