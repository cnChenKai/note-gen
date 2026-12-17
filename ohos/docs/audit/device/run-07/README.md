# 云调试第 7 次（OSTA O1 Pro，HarmonyOS 7.0.0.115）— 云真机复核

- 时间：2026-12-17，两段会话（北京时间）。
  - 第 1 段 15:11–15:51：延长一次（免费），40 分钟到点自动释放。依次上传 3 个包。
  - 第 2 段 16:04–16:20：从控制台「已上传」列表直接装 caps3，没有新上传；补测朗读、分享。手动释放。
- 费用：全部在免费额度内，没有购买套餐包。结束后云调试免费剩 268 分钟；云测试当天 600 分钟未动。
- 上传顺序按 versionCode 从小到大，避免 `9568263 install version downgrade`：

| 包 | 工程 | versionName / versionCode |
|---|---|---|
| V-19 demo | `probes/v19-tauri-ohos`（不入库） | 1000009 |
| probe9 | `probes/arkweb` | 0.1.0-probe9 / 1000013 |
| caps3 | `probes/caps` | 0.1.0-caps3 / 1000014 |

## 结果

| 项 | 结果 | 和模拟器比 |
|---|---|---|
| V-19 demo | 装上能跑；`isSecureContext=true`；`localStorage` 为 null；invoke 1 MB 63 ms；srcdoc iframe 里能用 ipc | 一致（模拟器 67 ms） |
| V-06 WASM 流式（probe9） | 页面拿到 `application/wasm`，`instantiateStreaming` **成功**（返回 9） | 一致，第 6 次会话的修复在真机上确认 |
| V-13 返回键（probe9） | 前端里切到「写作」后按 Back：`V13 back -> web history`，回到上一页，**不退出应用** | 一致 |
| V-08 代理 1 MB（probe9） | p50 67 ms | 比第 2 台第 1 次（40 ms）慢，单次会话样本，只作参考 |
| caps3 安装 | 装上；声明 `FILE_ACCESS_PERSIST` 没有挡住安装（release 签名包） | — |
| OCR（Core Vision） | 807 ms，识别文字正确 | 模拟器不支持，这次补上 |
| 通知 | 授权、发布正常 | 一致 |
| 麦克风权限 | 授权正常 | 一致 |
| 语音识别 | 引擎能用；云真机没有声音输入（`bytes=0`），识别效果没测到 | 一致（都没声音） |
| 朗读 TTS（第 2 段） | 合成并播放完成（`synthesis complete`、`speak complete`） | 一致 |
| 分享（第 2 段） | 系统分享面板弹出、关闭正常（`share dismissed`） | 一致 |

- HiLog 页按 `PROBE` 过滤显示「暂无数据」，结果以屏幕截图为证（与第 1 次相同的限制）。
- 没做：选文件夹（V-17）、真机性能（V-14/V-15）、有声音的语音识别、2in1 上的 V-13。按用户 2026-12-17 决定移到开发阶段。

## 截图

| 文件 | 内容 |
|---|---|
| 01-v19demo.png | V-19 demo 探针结果 |
| 02-probe9-start.png | probe9 启动 |
| 03-probe9-panel-end.png | probe9 结果面板末尾 |
| 04-probe9-write-tab.png | 前端切到「写作」 |
| 05-probe9-after-back.png | 按 Back 后回到上一页 |
| 06-probe9-panel-v08.png | V-08 代理与端口数据 |
| 07-probe9-v13-back.png | 日志 `V13 back -> web history` |
| 08-probe9-wasm.png | WASM 流式成功 |
| 09-caps3-ocr-notif.png | OCR 807 ms 与通知 |
| 10-caps3-asr.png | 语音识别（无声音） |
| 12-caps3-share-panel.png | 分享面板（附近设备名是云机房设备，系统已打码） |
| 13-caps3-tts-share-log.png | 朗读与分享日志 |

`11-v21-cloudtest-form.png`（云测试「新增测试任务」页）含开发者账号名，只留在本机，不入库（`.gitignore`）。页面内容记在 VERIFICATION-RESULTS「V-21」一节。
