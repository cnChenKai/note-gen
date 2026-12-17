# 云调试第 6 次（OSTA O1 Pro ACO-AL00，HarmonyOS 7.0.0.115）— probe6

- 时间：2026-12-17 10:29（北京时间）开始，延长一次，共 40 分钟；10:59 释放设备。免费额度剩 326 分钟。
- 包：`probes/arkweb` 0.1.0-probe6 / 1000007，签名后 10,504,642 B。改动：shim 先 `Promise.resolve(...)` 再接 `.then`（commit ad39619）。

## 截图

| 文件 | 内容 |
|---|---|
| 00-console.png | 控制台：probe6 已装 |
| 01-past-lock-home.png | **前端越过启动密码锁，进入主页「开始与 AI 对话」** |
| 02-log-wasm-content-type.png | 页面拿到的 wasm Content-Type 是 `application/wasm; charset=utf-8` |
| 03-log-frontend-bridge-calls.png | 前端 183 个资源全命中、0 外部请求、调用的原生命令清单 |
| 04-ime-composing-nihao.png | 小艺输入法拼音 `ni'hao`，候选「你好」 |
| 05-ime-committed-nihao.png | 「你好」上屏到 NoteGen 输入框 |
| 06-ime-report.png / 06b | 「IME 报告」：页面收到的事件序列 |
| 07-cold-restart-previousRuns-1.png | 划掉应用后从桌面重开：localStorage 计数 1 |
| 08-cold-restart-already-unpacked.png | 重开后跳过解包：`V05 frontend already unpacked` |

## 日志要点（截图原文）

```
V06 wasm.fetch content-type {"ok":true,"v":"application/wasm; charset=utf-8"}
V06 wasm.instantiateStreaming {"ok":false,"err":"... Incorrect response MIME type. Expected 'application/wasm'."}
V06 worker.module ok / worker.classic+wasm ok
V06 clipboard.writeText {"ok":false,"err":"... Write permission denied."}   <- 非手势调用，符合预期
V05 unpack zip 10408999 B: copy 10 ms, total 230 ms
PAGE-END frontend 315ms https://appassets.local/
V05 frontend-dom {"path":"/mobile/chat","textLen":115,"nodes":430,"tauri":"object","secure":true}
V05 frontend served=183 notFound=[] external=[]
bridgeCalls=["close_developer_tools=1","plugin:store|load=50","plugin:store|get=405","plugin:fs|exists=1",
  "track_analytics_event=1","set_mobile_system_bars=1","plugin:store|set=102","plugin:store|save=5",
  "plugin:sql|load=2","get_app_storefront_country_code=2","plugin:os|locale=2","plugin:http|fetch=2"]
V12 ime {"n":{"focusin":2,"selectionchange":4,"keydown":3,"beforeinput":3,"input":3},
  "seq":["focusin::","focusin::","keydown::","bi:insertText:你好","input:insertText:你好","keydown::",
         "bi:insertText:视界","input:insertText:视界","keydown::","bi:deleteContentBackward:","input:deleteContentBackward:"],
  "vv":[],"innerH":371,"vvH":371,"active":"TEXTAREA.flex field-sizing-content w-full rounded","text":"你好视"}
（冷启动）V06 localStorage previousRuns {"previousRuns":1}
（冷启动）V05 frontend already unpacked (zip 10408999 B)
```

## 结论

- 锁屏问题已修好：根因是 shim 直接在桥返回的 Promise 上接 `.then`，改成先 `Promise.resolve(...)` 后，前端拿到解析后的值，进入主页（`/mobile/chat`，430 个节点）。
- 前端首屏就调了 12 种原生命令：plugin-store 的 load/get/set/save（共 560 多次）、sql load、http fetch、os locale，还有 4 个上游自定义命令。这就是移植第一批要实现的清单。
- WASM 流式失败的原因找到了：设了 `setResponseEncoding('utf-8')` 后，页面拿到的 Content-Type 带 `; charset=utf-8`。WebAssembly Web API §2 规定 `application/wasm` 不能带任何参数。已改为只给文本类型设编码（probe7 / 原型 WebAssets.ets），等模拟器复测。
- IME（V-12 冒烟）：中文拼音输入、选词上屏、退格都正常，无丢字、无重复。页面**收不到 composition 事件**：拼音只显示在输入法自己的条里，选词后页面一次性收到 `beforeinput/input insertText`。键盘弹出时 `visualViewport` 高度没变（Web 只占屏幕上半，键盘盖在下半的原生区域）。
- 冷启动：localStorage 重启后保留；第二次启动跳过解包。
- 小艺输入法第一次弹出时要求同意隐私声明并选键盘布局，是在云设备上点的（不涉及用户账号）。

## 没做

- V-19 demo 装机：第一次安装报 `code:9568263 install version downgrade`。原因：demo 与探针同包名 `com.mubibai.jotbrew`，demo 版本号 1000005 低于已装的 probe6（1000007）。已把 demo 的 versionCode 改成 1000009 并重新打包签名（`probes/v19-tauri-ohos` 整个目录不入库，所以记在这里）。按用户新顺序，不再上传云真机，改在本地模拟器装。
- probe7（1000008，wasm 编码修复）已构建签名，同样改在模拟器上装。
