import { common, Want } from '@kit.AbilityKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { Core, isCoreTempName } from '../native/Core';
import { StoreService } from '../bridge/StoreService';

/**
 * PLAN M1 kill test (V-10 method, on the device): the app saves a store and a note in a tight loop through the same
 * code path the frontend uses (StoreService.saveNow and the core's atomic fs.write), the process is killed at a
 * random moment, and the next start checks both files before writing again.
 *  - mode 'pc' (emulator): tools/emu/m1-killtest.ps1 starts the app with `--ps killtest pc` and kills it with
 *    `kill -9` after a random delay, 100 times.
 *  - mode 'restart' (cloud device, no shell there): the app ends itself with ApplicationContext.restartApp after a
 *    random delay while the loop is writing; restartApp ends the process without onDestroy and starts it again.
 *    依据: 「应用重启」app-restart、ApplicationContext.restartApp（主线程、需获焦、3 秒内不能重复调用 16000064）
 *    https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/app-restart (API 26.0.0)
 * Diagnostics build only (rawfile/diag.json); a release build never runs it.
 */
const STORE_PAD: number = 32 * 1024;
const NOTE_BYTES: number = 64 * 1024;

export class KillResult {
  iter: number = 0;
  store: string = 'missing'; // ok | missing | bad
  note: string = 'missing';
  tmpLeft: number = 0;
  lastN: number = 0;
  at: number = 0;
  /** The frontend's own settings file (appdata/store.json), written by the page while the loop runs. */
  realStore: string = 'missing';
}

class KillState {
  mode: string = '';
  total: number = 0;
  remaining: number = 0;
}

export class KillSummary {
  runs: number = 0;
  storeBad: number = 0;
  noteBad: number = 0;
  storeMissing: number = 0;
  noteMissing: number = 0;
  tmpLeft: number = 0;
  midWrite: number = 0; // runs that found a stray temp file = killed during a write
  realStoreBad: number = 0;
}

function fnv1a(s: string): number {
  let h = 0x811c9dc5;
  for (let i = 0; i < s.length; i++) {
    h ^= s.charCodeAt(i);
    h = Math.imul(h, 0x01000193) >>> 0;
  }
  return h >>> 0;
}

function readText(path: string): string | undefined {
  if (!fs.accessSync(path)) {
    return undefined;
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
  return util.TextDecoder.create('utf-8').decodeToString(new Uint8Array(buf, 0, off));
}

function noteText(n: number): string {
  const body = ('第' + n + '次 kill-test 笔记 note body 中文与 English ').repeat(2000).substring(0, NOTE_BYTES - 200);
  return `jotbrew-killtest n=${n} len=${body.length} fnv=${fnv1a(body)}\n${body}`;
}

export class KillTest {
  private ctx: common.UIAbilityContext;
  private store: StoreService;
  readonly dir: string;
  private realStorePath: string;
  private stopped: boolean = false;
  private n: number = 0;
  status: string = '';

  constructor(ctx: common.UIAbilityContext, store: StoreService, appData: string) {
    this.ctx = ctx;
    this.store = store;
    this.dir = `${appData}/killtest`;
    this.realStorePath = `${appData}/store.json`;
  }

  private path(name: string): string {
    return `${this.dir}/${name}`;
  }

  private readState(): KillState {
    const s = new KillState();
    const t = readText(this.path('state.json'));
    if (t !== undefined) {
      try {
        const o = JSON.parse(t) as Record<string, Object>;
        s.mode = String(o['mode'] ?? '');
        s.total = Number(o['total'] ?? 0);
        s.remaining = Number(o['remaining'] ?? 0);
      } catch (e) {
        s.mode = '';
      }
    }
    return s;
  }

  private writeState(s: KillState): Promise<string> {
    return Core.writeText(this.path('state.json'), JSON.stringify(s));
  }

  /** Check what the killed process left behind. */
  verify(iter: number): KillResult {
    const r = new KillResult();
    r.iter = iter;
    r.at = Date.now();
    const st = readText(this.path('store.json'));
    if (st !== undefined) {
      try {
        const o = JSON.parse(st) as Record<string, Object>;
        const pad = o['pad'];
        r.store = typeof pad === 'string' && (pad as string).length === STORE_PAD && typeof o['n'] === 'number' ? 'ok' : 'bad';
        r.lastN = r.store === 'ok' ? (o['n'] as number) : 0;
      } catch (e) {
        r.store = 'bad';
      }
    }
    const nt = readText(this.path('note.md'));
    if (nt !== undefined) {
      const nl = nt.indexOf('\n');
      const m = nl > 0 ? nt.substring(0, nl).match(/^jotbrew-killtest n=(\d+) len=(\d+) fnv=(\d+)$/) : null;
      const body = nl > 0 ? nt.substring(nl + 1) : '';
      r.note = m !== null && body.length === Number(m[2]) && fnv1a(body) === Number(m[3]) ? 'ok' : 'bad';
      if (m !== null) {
        r.lastN = Math.max(r.lastN, Number(m[1]));
      }
    }
    const real = readText(this.realStorePath);
    if (real !== undefined) {
      try {
        JSON.parse(real);
        r.realStore = 'ok';
      } catch (e) {
        r.realStore = 'bad';
      }
    }
    if (fs.accessSync(this.dir)) {
      r.tmpLeft = fs.listFileSync(this.dir).filter((x: string) => isCoreTempName(x)).length;
    }
    return r;
  }

  private record(r: KillResult): Promise<string> {
    const line = new util.TextEncoder().encodeInto(JSON.stringify(r) + '\n');
    console.info(`[KILLTEST] ${JSON.stringify(r)}`);
    return Core.writeFile(this.path('results.jsonl'), line.buffer.slice(line.byteOffset, line.byteOffset + line.byteLength) as ArrayBuffer, true);
  }

  summary(): KillSummary {
    const s = new KillSummary();
    const t = readText(this.path('results.jsonl'));
    if (t === undefined) {
      return s;
    }
    t.split('\n').filter((l: string) => l.trim().length > 0).forEach((l: string) => {
      const o = JSON.parse(l) as Record<string, Object>;
      if (Number(o['iter']) <= 0) {
        return; // the first run of a series has nothing to check yet
      }
      s.runs++;
      const st = String(o['store']);
      const nt = String(o['note']);
      s.storeBad += st === 'bad' ? 1 : 0;
      s.noteBad += nt === 'bad' ? 1 : 0;
      s.storeMissing += st === 'missing' ? 1 : 0;
      s.noteMissing += nt === 'missing' ? 1 : 0;
      s.realStoreBad += String(o['realStore']) === 'bad' ? 1 : 0;
      const tmp = Number(o['tmpLeft']);
      s.tmpLeft += tmp;
      s.midWrite += tmp > 0 ? 1 : 0;
    });
    return s;
  }

  private async writeOnce(): Promise<void> {
    const entries: Map<string, Object | null> = new Map();
    entries.set('n', this.n);
    entries.set('pad', 'x'.repeat(STORE_PAD));
    entries.set('note', '设置 settings ' + this.n);
    await this.store.saveFor(this.path('store.json'), entries);
    await Core.writeText(this.path('note.md'), noteText(this.n));
  }

  private async loop(): Promise<void> {
    while (!this.stopped) {
      this.n++;
      await this.writeOnce();
      if (this.n % 50 === 0) {
        this.status = `writing n=${this.n}`;
      }
    }
  }

  private ensureDir(): void {
    if (!fs.accessSync(this.dir)) {
      fs.mkdirSync(this.dir, true);
    }
  }

  /** Start a new series: clear old results and record the empty starting point (iter 0). */
  private async reset(mode: string, total: number): Promise<KillState> {
    this.ensureDir();
    await Core.writeText(this.path('results.jsonl'), '');
    const s = new KillState();
    s.mode = mode;
    s.total = total;
    s.remaining = total;
    await this.writeState(s);
    // Both files exist from here on, so a later "missing" is a lost file, not a run killed before its first save.
    this.n = 0;
    await this.writeOnce();
    await this.record(this.verify(0));
    return s;
  }

  /** Begin a self-restarting series of `total` kills (cloud device). */
  async startRestartSeries(total: number): Promise<void> {
    await this.reset('restart', total);
    this.beginWritingThenRestart();
  }

  /** Emulator series start (`--ps killtest pc-reset`): then write until tools/emu/m1-killtest.ps1 kills us. */
  async startPcSeries(): Promise<void> {
    await this.reset('pc', 0);
    this.status = 'pc series started';
    console.info(`[KILLTEST] ready n=0`);
    this.runLoop();
  }

  private runLoop(): void {
    this.loop().catch((e: Error) => {
      this.status = 'write failed: ' + e.message;
      console.error(`[KILLTEST] write failed: ${e.message}`);
    });
  }

  /**
   * Called on every start of the diagnostics build. Returns true when a series is running (the page then shows the
   * kill-test status instead of starting it again).
   */
  async resume(pcMode: boolean): Promise<boolean> {
    const s = this.readState();
    if (!pcMode && !(s.mode === 'restart' && s.remaining > 0)) {
      return false;
    }
    this.ensureDir();
    const done = this.summary().runs;
    const r = this.verify(done + 1);
    await Core.cleanup(this.dir);
    await this.record(r);
    this.n = r.lastN;
    if (pcMode) {
      this.status = `pc run ${done + 1}: store ${r.store}, note ${r.note}, tmp ${r.tmpLeft}`;
      console.info(`[KILLTEST] ready n=${this.n}`);
      this.runLoop();
      return true;
    }
    s.remaining--;
    await this.writeState(s);
    this.status = `run ${s.total - s.remaining}/${s.total}: store ${r.store}, note ${r.note}, tmp ${r.tmpLeft}`;
    if (s.remaining <= 0) {
      s.mode = 'done';
      await this.writeState(s);
      return false;
    }
    this.beginWritingThenRestart();
    return true;
  }

  private beginWritingThenRestart(): void {
    this.runLoop();
    // ≥ 3 s between restartApp calls (16000064), plus a random 0..1.5 s so the kill lands at varied points.
    const delay = 3200 + Math.floor(Math.random() * 1500);
    setTimeout(() => {
      const want: Want = { bundleName: this.ctx.abilityInfo.bundleName, abilityName: this.ctx.abilityInfo.name };
      try {
        this.ctx.getApplicationContext().restartApp(want);
      } catch (e) {
        this.status = 'restartApp failed: ' + JSON.stringify(e);
        this.stopped = true;
      }
    }, delay);
  }

  stop(): Promise<string> {
    this.stopped = true;
    const s = new KillState();
    s.mode = 'stopped';
    return this.writeState(s);
  }
}
