// V-17 / V-18 system capability probe. One button per capability; every result goes to the on-screen log and
// hilog with prefix [CAPS] (tools/emu/panel.ps1 reads the log from the UI tree).
// 依据（huawei-dev-knowledge MCP，API 26.0.0，2026-12-17 查）:
//   V-17 选文件夹: 「选择用户文件」select-user-file（DocumentSelectMode.FOLDER: 从 API 26.0.0 起 Phone 支持）
//        持久化/激活: 「授权持久化」file-persistpermission（fileShare.persistPermission / activatePermission，需
//        ohos.permission.FILE_ACCESS_PERSIST），以 URI 打开文件: save-user-file（fileIo.openSync(uri, READ_WRITE)）
//        FileUri: js-apis-file-fileuri（FileUri extends uri.URI，path 来自 uri.URI）
//   V-18 通知: notification-enable（requestEnableNotification，1600004=拒绝）、text-notification（publish）
//        朗读: texttospeech-guide（createEngine / setListener / speak）；Core Speech Kit 6.0.0(20) 起支持模拟器
//        语音识别: speechrecognizer-guide（createEngine / startListening / writeAudio 640|1280 字节 / finish）；
//        录音: using-audiocapturer-for-recording（createAudioCapturer + on('readData')）；
//        麦克风授权: request-user-authorization（requestPermissionsFromUser，authResults 0=已授权）
//        分享: share-app-sharing-mode / share-utd-text（systemShare.SharedData + ShareController.show）
//        OCR: core-vision-text-recognition（textRecognition.recognizeText）；Core Vision Kit 暂不支持模拟器
//        解码图片: image-decoding / arkts-apis-image-f（createImageSource(ArrayBuffer).createPixelMap）
import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo, fileShare, fileUri, picker } from '@kit.CoreFileKit';
import { preferences, uniformTypeDescriptor as utd } from '@kit.ArkData';
import { notificationManager } from '@kit.NotificationKit';
import { speechRecognizer, textToSpeech } from '@kit.CoreSpeechKit';
import { systemShare } from '@kit.ShareKit';
import { textRecognition } from '@kit.CoreVisionKit';
import { image } from '@kit.ImageKit';
import { audio } from '@kit.AudioKit';

const RW: number = fileShare.OperationMode.READ_MODE | fileShare.OperationMode.WRITE_MODE;

function errText(e: Object): string {
  const b = e as BusinessError;
  return 'code=' + b.code + ' ' + b.message;
}

@Entry
@Component
struct Index {
  @State lines: string[] = [];
  private ctx: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  private tts: textToSpeech.TextToSpeechEngine | undefined = undefined;
  private asr: speechRecognizer.SpeechRecognitionEngine | undefined = undefined;
  private capturer: audio.AudioCapturer | undefined = undefined;
  private reqSeq: number = 0;

  private add(line: string): void {
    this.lines = this.lines.concat([line]);
    console.info('[CAPS] ' + line);
  }

  // ---------- V-17 ----------
  private async pickFolder(): Promise<void> {
    // select-user-file: folder selection is only for devices with this system capability (canIUse, js-apis-syscap).
    this.add('V17 canIUse FolderSelection=' + canIUse('SystemCapability.FileManagement.UserFileService.FolderSelection') +
      ' FolderAuthorization=' + canIUse('SystemCapability.FileManagement.AppFileService.FolderAuthorization'));
    try {
      const opts = new picker.DocumentSelectOptions();
      opts.selectMode = picker.DocumentSelectMode.FOLDER;
      const uris: string[] = await new picker.DocumentViewPicker(this.ctx).select(opts);
      this.add('V17 picked ' + JSON.stringify(uris));
      if (uris.length === 0) {
        return;
      }
      const policies: fileShare.PolicyInfo[] = [{ uri: uris[0], operationMode: RW }];
      await fileShare.persistPermission(policies);
      const store = await preferences.getPreferences(this.ctx, { name: 'caps' });
      await store.put('folder', uris[0]);
      await store.flush();
      this.add('V17 persistPermission ok');
    } catch (e) {
      this.add('V17 pick/persist FAIL ' + errText(e as Object));
    }
  }

  private async folderUri(): Promise<string> {
    const store = await preferences.getPreferences(this.ctx, { name: 'caps' });
    return await store.get('folder', '') as string;
  }

  private async activate(): Promise<void> {
    try {
      const u = await this.folderUri();
      if (u === '') {
        this.add('V17 activate: no stored folder');
        return;
      }
      await fileShare.activatePermission([{ uri: u, operationMode: RW }]);
      this.add('V17 activatePermission ok ' + u);
    } catch (e) {
      this.add('V17 activate FAIL ' + errText(e as Object));
    }
  }

  // Write then read one note two ways: by "<folder URI>/<name>" and by FileUri(<folder URI>).path + "/<name>".
  // UNVERIFIED which form the system accepts for files the app creates inside a picked folder; this probe records it.
  private async writeRead(): Promise<void> {
    const u = await this.folderUri();
    if (u === '') {
      this.add('V17 write: no stored folder');
      return;
    }
    const name = 'jotbrew-' + Date.now() + '.md';
    const body = '# 轻萃\n' + new Date().toISOString() + '\n';
    const targets: string[] = [u + '/' + name, new fileUri.FileUri(u).path + '/u-' + name];
    for (const t of targets) {
      try {
        const f = fileIo.openSync(t, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE);
        fileIo.writeSync(f.fd, body);
        fileIo.closeSync(f);
        const r = fileIo.openSync(t, fileIo.OpenMode.READ_ONLY);
        const buf = new ArrayBuffer(4096);
        const n = fileIo.readSync(r.fd, buf);
        fileIo.closeSync(r);
        this.add('V17 write+read ok ' + n + ' B via ' + t);
      } catch (e) {
        this.add('V17 write FAIL via ' + t + ' ' + errText(e as Object));
      }
    }
    try {
      const p = new fileUri.FileUri(u).path;
      const t0 = Date.now();
      const names = fileIo.listFileSync(p);
      this.add('V17 listFile(path) ' + names.length + ' entries in ' + (Date.now() - t0) + ' ms: ' + JSON.stringify(names.slice(0, 5)));
    } catch (e) {
      this.add('V17 listFile FAIL ' + errText(e as Object));
    }
  }

  // ---------- V-18 notification ----------
  private async notify(): Promise<void> {
    try {
      const on = await notificationManager.isNotificationEnabled();
      this.add('V18 notif enabled=' + on);
      if (!on) {
        await notificationManager.requestEnableNotification(this.ctx);
        this.add('V18 notif requestEnable ok');
      }
      const req: notificationManager.NotificationRequest = {
        id: 1,
        content: {
          notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
          normal: { title: '轻萃', text: '同步完成（V-18 测试通知）', additionalText: 'probe' }
        }
      };
      await notificationManager.publish(req);
      this.add('V18 notif publish ok');
    } catch (e) {
      this.add('V18 notif FAIL ' + errText(e as Object));
    }
  }

  // ---------- V-18 text to speech ----------
  private speak(): void {
    const go = (): void => {
      const listener: textToSpeech.SpeakListener = {
        onStart: (id: string, r: textToSpeech.StartResponse) => { this.add('V18 tts onStart ' + JSON.stringify(r)); },
        onComplete: (id: string, r: textToSpeech.CompleteResponse) => { this.add('V18 tts onComplete ' + JSON.stringify(r)); },
        onStop: (id: string, r: textToSpeech.StopResponse) => { this.add('V18 tts onStop'); },
        onData: (id: string, a: ArrayBuffer, r: textToSpeech.SynthesisResponse) => {},
        onError: (id: string, code: number, msg: string) => { this.add('V18 tts onError ' + code + ' ' + msg); }
      };
      this.tts?.setListener(listener);
      const extra: Record<string, Object> = { 'queueMode': 0, 'speed': 1, 'volume': 2, 'pitch': 1, 'languageContext': 'zh-CN', 'audioType': 'pcm', 'soundChannel': 3, 'playType': 1 };
      this.reqSeq++;
      this.tts?.speak('你好，这是轻萃的朗读测试。', { requestId: 'tts-' + this.reqSeq + '-' + Date.now(), extraParams: extra });
      this.add('V18 tts speak called');
    };
    if (this.tts) {
      go();
      return;
    }
    const p: textToSpeech.CreateEngineParams = { language: 'zh-CN', person: 0, online: 1, extraParams: { 'style': 'interaction-broadcast', 'locate': 'CN', 'name': 'jb' } };
    textToSpeech.createEngine(p, (err: BusinessError, e: textToSpeech.TextToSpeechEngine) => {
      if (err) {
        this.add('V18 tts createEngine FAIL ' + errText(err));
        return;
      }
      this.tts = e;
      this.add('V18 tts createEngine ok');
      go();
    });
  }

  // ---------- V-18 speech recognition from the microphone (5 s) ----------
  private async listen(): Promise<void> {
    const perms: Permissions[] = ['ohos.permission.MICROPHONE'];
    try {
      const r = await abilityAccessCtrl.createAtManager().requestPermissionsFromUser(this.ctx, perms);
      this.add('V18 mic permission authResults=' + JSON.stringify(r.authResults) + ' dialog=' + JSON.stringify(r.dialogShownResults));
      if (r.authResults[0] !== 0) {
        return;
      }
    } catch (e) {
      this.add('V18 mic permission FAIL ' + errText(e as Object));
      return;
    }
    const sessionId = 'asr-' + Date.now();
    const start = (): void => {
      const listener: speechRecognizer.RecognitionListener = {
        onStart: (s: string, m: string) => { this.add('V18 asr onStart'); },
        onEvent: (s: string, c: number, m: string) => {},
        onResult: (s: string, res: speechRecognizer.SpeechRecognitionResult) => {
          if (res.isFinal) { this.add('V18 asr final "' + res.result + '"'); }
        },
        onComplete: (s: string, m: string) => { this.add('V18 asr onComplete'); },
        onError: (s: string, c: number, m: string) => { this.add('V18 asr onError ' + c + ' ' + m); }
      };
      this.asr?.setListener(listener);
      const extra: Record<string, Object> = { 'recognitionMode': 0, 'vadBegin': 2000, 'vadEnd': 3000, 'maxAudioDuration': 20000 };
      this.asr?.startListening({ sessionId: sessionId, audioInfo: { audioType: 'pcm', sampleRate: 16000, soundChannel: 1, sampleBit: 16 }, extraParams: extra });
      this.capture(sessionId);
    };
    if (this.asr) {
      start();
      return;
    }
    const p: speechRecognizer.CreateEngineParams = { language: 'zh-CN', online: 1, extraParams: { 'locate': 'CN', 'recognizerMode': 'short' } };
    speechRecognizer.createEngine(p, (err: BusinessError, e: speechRecognizer.SpeechRecognitionEngine) => {
      if (err) {
        this.add('V18 asr createEngine FAIL ' + errText(err));
        return;
      }
      this.asr = e;
      this.add('V18 asr createEngine ok');
      start();
    });
  }

  private capture(sessionId: string): void {
    const opts: audio.AudioCapturerOptions = {
      streamInfo: { samplingRate: audio.AudioSamplingRate.SAMPLE_RATE_16000, channels: audio.AudioChannel.CHANNEL_1,
        sampleFormat: audio.AudioSampleFormat.SAMPLE_FORMAT_S16LE, encodingType: audio.AudioEncodingType.ENCODING_TYPE_RAW },
      capturerInfo: { source: audio.SourceType.SOURCE_TYPE_MIC, capturerFlags: 0 }
    };
    let bytes = 0;
    audio.createAudioCapturer(opts, (err: BusinessError, c: audio.AudioCapturer) => {
      if (err) {
        this.add('V18 capturer FAIL ' + errText(err));
        return;
      }
      this.capturer = c;
      c.on('readData', (buf: ArrayBuffer) => {
        const u8 = new Uint8Array(buf);
        // writeAudio accepts 640 or 1280 bytes per call (speechrecognizer-guide).
        for (let i = 0; i + 1280 <= u8.length; i += 1280) {
          this.asr?.writeAudio(sessionId, u8.subarray(i, i + 1280));
          bytes += 1280;
        }
      });
      c.start().then(() => {
        this.add('V18 capturer started');
        setTimeout(() => {
          c.stop().then(() => c.release()).catch(() => {});
          this.asr?.finish(sessionId);
          this.add('V18 asr finish after 5 s, audio bytes=' + bytes);
        }, 5000);
      }).catch((e: BusinessError) => this.add('V18 capturer start FAIL ' + errText(e)));
    });
  }

  // ---------- V-18 share ----------
  private share(): void {
    try {
      const data = new systemShare.SharedData({ utd: utd.UniformDataType.PLAIN_TEXT, content: '轻萃分享测试：一条笔记' });
      const controller = new systemShare.ShareController(data);
      controller.on('dismiss', () => { this.add('V18 share dismissed'); });
      controller.show(this.ctx, { previewMode: systemShare.SharePreviewMode.DEFAULT, selectionMode: systemShare.SelectionMode.SINGLE })
        .then(() => this.add('V18 share show ok'))
        .catch((e: BusinessError) => this.add('V18 share show FAIL ' + errText(e)));
    } catch (e) {
      this.add('V18 share FAIL ' + errText(e as Object));
    }
  }

  // ---------- V-18 OCR ----------
  private async ocr(): Promise<void> {
    try {
      const raw = await this.ctx.resourceManager.getRawFileContent('ocr-sample.png');
      const src = image.createImageSource(raw.buffer.slice(raw.byteOffset, raw.byteOffset + raw.byteLength) as ArrayBuffer);
      const pm = await src.createPixelMap();
      const t0 = Date.now();
      const r = await textRecognition.recognizeText({ pixelMap: pm }, { isDirectionDetectionSupported: false });
      this.add('V18 ocr ok ' + (Date.now() - t0) + ' ms "' + r.value.replace(/\n/g, ' | ') + '"');
      pm.release();
      src.release();
    } catch (e) {
      this.add('V18 ocr FAIL ' + errText(e as Object));
    }
  }

  build() {
    Column({ space: 4 }) {
      Text('V-17 / V-18 caps probe').fontSize(18).margin(6)
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
        Button('选文件夹').margin(3).onClick(() => { this.pickFolder(); })
        Button('激活授权').margin(3).onClick(() => { this.activate(); })
        Button('写读文件').margin(3).onClick(() => { this.writeRead(); })
        Button('通知').margin(3).onClick(() => { this.notify(); })
        Button('朗读').margin(3).onClick(() => { this.speak(); })
        Button('听写').margin(3).onClick(() => { this.listen(); })
        Button('分享').margin(3).onClick(() => { this.share(); })
        Button('OCR').margin(3).onClick(() => { this.ocr(); })
      }
      Scroll() {
        Text(this.lines.join('\n')).fontSize(11).width('100%')
      }
      .width('100%')
      .layoutWeight(1)
      .backgroundColor('#FFFFEE')
    }
    .width('100%')
    .height('100%')
  }
}
