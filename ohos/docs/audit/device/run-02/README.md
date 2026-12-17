# 云调试第 3 次（OSTA O1 Pro ACO-AL00）— probe4

- 时间：2026-12-16 17:26（UTC 09:26:22 START）起，约 12 分钟后控制台报「连接设备失败，请检查本地网络或代理设置后重试」，会话断开。
- 设备：OSTA O1 Pro（ACO-AL00），UA `Mozilla/5.0 (Phone; OpenHarmony 7.0) ... Chrome/144.0.0.0 ... ArkWeb/7.0.0.114 Mobile`。
- 包：`probes/arkweb` 0.1.0-probe4 / 1000004，签名后 10,500,320 B（前端以 rawfile/web.zip 携带）。
- 计划：`../run-02-plan.md`。

## 截图

| 文件 | 内容 |
|---|---|
| 01-frontend-rendered.png | 真实 NoteGen 前端在设备上渲染（停在启动密码锁页） |
| 02a-console-overview.png | 控制台全貌（设备、会话剩余时间、已装包） |
| 02-probe-log-part1.png | 日志开头：V06 静态能力、媒体格式、存储、加密、wasm |
| 03-probe-log-middle.png | 日志中段：V07 各类 iframe、V08 时延 |
| 04-probe-log-end.png | 日志结尾：evil 主框架、V05 解包与前端加载、bridgeCalls |

缺一段：wasm.instantiateStreaming 与 `V07 self echo(Promise)` 之间的几行（worker、非手势剪贴板、外部 fetch、self ping/denied）没截到，下次会话补。

## 日志转写（截图原文）

```
V07 NAV allow main=true gesture=false https://appassets.local/probe/index.html
START {"t":"2026-12-16T09:26:22.037Z"}
V06 static {... "isSecureContext":true, subtle/ls/clipboard object, clipboardRead function, mediaRecorder/getUserMedia function,
  speechSynthesis object, SpeechRecognition function, visualViewport object, registerProperty function, cssHas true, colorMix true,
  dvh true, layer function, structuredClone/BroadcastChannel/OffscreenCanvas/CompressionStream/IntlSegmenter/ResizeObserver function,
  wasm object, lowerChangedCount 1460, finalSigma true}
V06 MediaRecorder.isTypeSupported {"audio/webm":true,"audio/webm;codecs=opus":true,"audio/mp4":true,"audio/ogg":false,"audio/wav":false}
V06 localStorage previousRuns {"previousRuns":0, ...}            <- 新装后第一次运行
V06 crypto.randomUUID ok / subtle.digest ok 32 / subtle.aesgcm ok 32 / subtle.ed25519 ok / sessionStorage ok
PAGE-END probe 563ms
V08 port sent
V06 indexedDB {"ok":true,"v":"put ok"}
V06 wasm.instantiate {"ok":true,"v":5}
V06 wasm.instantiateStreaming {"ok":false,"err":"Failed to execute 'compile' on 'WebAssembly': Incorrect response MIME type. Expected 'application/wasm'."}
...（未截到）
V07 self echo(Promise) {"ok":true,"v":"hello"}
V07 frame srcdoc            origin https://appassets.local  type object  pingErr "Error: Jsb Permission Denied"
V07 frame srcdoc-sandboxed  origin null                     type object  pingErr "Error: Jsb Permission Denied"
V07 NAV allow main=false blob:https://appassets.local/330fa74b-...
V07 frame blob              origin https://appassets.local  type object  pingErr "Error: Jsb Permission Denied"
V07 NAV allow main=false https://evil.local/probe/evil.html?frame=1
V07 frame evil-iframe       origin https://evil.local inFrame true  type object (ping/echo/denied/call 都是 function)  pingErr "Error: Jsb Permission Denied"
V08 proxy 64B        n=200 p50 1.1  p95 1.8   (ms)
V08 proxy 4096B      n=200 p50 1.7  p95 2.3
V08 proxy 1048576B   n=20  p50 40   p95 44.3
V08 proxy 10485760B  n=3   p50 374  p95 422
V08 port ArrayBuffer 64B        n=200 p50 0.3   p95 0.5
V08 port ArrayBuffer 4096B      n=200 p50 0.4   p95 0.8
V08 port ArrayBuffer 1048576B   n=20  p50 19    p95 20.8
V08 port ArrayBuffer 10485760B  n=3   p50 214.9 p95 219.8
V06 clipboard.writeText(gesture) {"ok":true,"v":"ok"}
V08 stream 10ms x 6000 {"sent":6000,"got":6000,"outOfOrder":0,"maxGapMs":59.9,"longTasksOver50ms":0}
DONE probe
V07 NAV BLOCK main=true gesture=false https://example.com/
V07 main-nav-after-2s still-here https://appassets.local/probe/index.html
V07 NAV allow main=true gesture=false https://evil.local/probe/evil.html?main=1
V07 evil-main {"origin":"https://evil.local","inFrame":false,"type":"object", ping/echo/denied/call function, "pingErr":"Error: Jsb Permission Denied"}
DONE evil
V05 probe+evil served=8 notFound=["favicon.ico","favicon.ico"] external=1
PAGE-END evil 68648ms        <- 计时起点是应用启动（含 60 s 流式测试），不是 evil 页本身；probe5 已改为从 evil 开始计
V05 EXTERNAL-BLOCKED https://evil.local/favicon.ico   (x2)
V05 unpack zip 10408999 B: copy 9 ms, total 249 ms
V07 NAV allow main=true gesture=false https://appassets.local/
PAGE-END frontend 309ms https://appassets.local/
V05 frontend-dom {"title":"","path":"/","textLen":43,"nodes":83,"tauri":"object","secure":true}
V05 frontend served=47 notFound=[] external=[] bridgeCalls=["close_developer_tools=1","plugin:store|load=2","plugin:store|get=2","plugin:fs|exists=1"]
ALL DONE 15011ms
```

## 结论（本次）

- **V-05**：真实前端从沙箱解包后加载成功。解包 10.4 MB 的 zip 用 249 ms（复制 9 ms），首次加载 PAGE-END 309 ms；47 个资源全部命中、0 个 404、0 个外部请求。前端停在「启动密码锁」页并提示「无法读取或保存密码锁设置」：原因是探针对所有原生命令都回错误，前端读 `plugin:store` 失败后按设计"失败即锁住"（upstream `src/lib/app-lock.ts`）。这说明正式移植必须在第一屏之前实现 plugin-store 与 fs exists；`harmony/` 原型里的 StoreService 已有。
- **V-06 修复复核**：手势触发的 `clipboard.writeText` 成功。`instantiateStreaming` 仍报 MIME 错误，`setResponseHeader('Content-Type')` 没解决问题（probe5 加了一项，看页面实际拿到的 content-type）。当前前端产物里没有 .wasm 文件，Turbopack 运行时虽含 `instantiateStreaming` 但用不到，现阶段不影响。
- **V-07**：与 Mate 90 一致。代理对象会注入到所有框架（srcdoc、sandbox、blob、evil iframe、evil 主框架），但不在白名单的来源调用全部被拒（Jsb Permission Denied）；外部主框架导航被拦。
- **V-08**：与 Mate 90 同量级。代理 1 MiB p50 40 ms、10 MiB p50 374 ms；端口 ArrayBuffer 1 MiB p50 19 ms、10 MiB p50 215 ms；6000 条流式消息无丢失、无乱序。
- **未完成**：冷启动复测（previousRuns ≥ 1、"already unpacked"）——划掉应用后从桌面重开时会话断开；V-19 demo 装机；IME。前端停在锁屏，没有可输入的编辑器。

## probe5 改动（versionCode 1000006）

- 探针内置内存版 plugin-store（只为过锁屏）、`plugin:fs|exists` 回 false。
- 前端加载后注入 IME 记录脚本；面板上方加「IME 报告」按钮，读 composition/beforeinput/input 序列与 visualViewport 高度。
- wasm：新增「页面看到的 content-type」一项。
- evil 页计时从 evil 开始。
