# V-17 / V-18 系统能力探针（probes/caps，模拟器 jb_phone_26，2026-12-17）

包：`probes/caps` 0.1.0-caps2（1000012），未签名，57 KB。每个按钮的结果写在屏幕日志，`tools/emu/panel.ps1` 从界面树读出。各 API 的官方依据写在 `probes/caps/entry/src/main/ets/pages/Index.ets` 文件头。

| 按钮 | 结果（原文） | 结论 |
|---|---|---|
| 通知 | `notif enabled=false` → 系统弹「允许"轻萃"向你发送通知？」→ 点允许 → `requestEnable ok` → `publish ok`；下拉通知中心看到「轻萃 · 同步完成（V-18 测试通知）」 | 通过 |
| 朗读 | `tts createEngine ok` → `onStart {"audioType":"pcm","sampleRate":16000,...}` → `onComplete synthesis complete` → `onComplete speak complete` | 通过（中文离线/在线引擎可建、能播） |
| 听写·拒绝 | 弹「允许"轻萃"访问你的麦克风？」（说明文字来自 `reason_mic`）→ 点不允许 → `authResults=[-1] dialog=[true]`；再点一次 → `authResults=[-1] dialog=[false]`（不再弹窗） | 拒绝路径符合文档：第二次要引导去设置 |
| 听写·允许 | 重装后点允许 → `authResults=[0]` → `asr createEngine ok` → `onStart` → 录音 5 s `audio bytes=0` → `final ""` | 引擎能用；**模拟器录不到声音**（电脑无麦克风输入），识别结果要真机 |
| 分享 | 弹系统分享面板：预览「轻萃分享测试：一条笔记」、华为分享、复制、打印、添加至中转站；返回 → `share dismissed` | 通过 |
| OCR | `ocr FAIL code=1001400001 Failed to run OCR, please try again.` | 符合文档「Core Vision Kit 暂不支持模拟器」，**要真机/云真机** |
| 选文件夹 | `canIUse FolderSelection=true FolderAuthorization=true`；选择器能打开（最近 / 浏览 → 我的手机 → Documents、Download），但**没能用自动化选中文件夹**（文件夹模式下没找到"选这个文件夹"的按钮；多选模式点圆圈会进入文件夹）；取消后 `picked []` | 未完成，留到云真机/用户手机手动试 |

截图：`01-notif-dialog.png`、`02-notif-center.png`、`03-mic-dialog.png`、`04-share-panel.png`、`05`~`12*`（文件选择器各步）。

注意：
- `ohos.permission.FILE_ACCESS_PERSIST` 本地装只需声明；**上架应用市场要走受限权限申请**（restricted-permissions：申请后立即通过）。已记入 docs/PUBLISH.md。
- 模拟器对受限权限自动放行，但 `MICROPHONE`（user_grant）照样弹窗，所以拒绝路径在模拟器上也能测。
