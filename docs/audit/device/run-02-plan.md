# 云真机第 3 次：测试清单（一次测完，用完立即释放）

设备：OSTA O1 Pro（ACO-AL00，直板，HarmonyOS 7.0.0.111 或 .115，API 26，优惠机型）。一次会话 20 分钟。

| 顺序 | 包 | 版本 | 大小 |
|---|---|---|---|
| 1 | ArkWeb 探针 + 真前端（web.zip） | 1000004 / 0.1.0-probe4 | 10.5 MB |
| 2 | V-19 Tauri demo | 1000005 / 0.1.0-v19demo | 7.7 MB |

版本号逐个变大，后装的会覆盖前一个。

## 要测的项

1. 装包 1，自动启动。运行中（前 60 秒内）点页面上的 **copy test** 按钮（V-06 有手势的剪贴板写入）。
2. 等结果：探针 → evil.local 主框架 → 解压并加载真前端。截图原生结果面板全部几屏。重点看：
   - V-08 代理吞吐每档 n 是否 = 200/20/3（修复 1）；
   - `wasm.instantiateStreaming` 是否成功（修复 2）；
   - `V05 unpack` 用时；`V05 frontend-dom`（是否白屏：textLen、nodes）；`V05 frontend ... external=`（外联请求清单）；`bridgeCalls`（前端调了哪些命令）。
3. 真前端停在屏幕上：截图；点一个输入框，看软键盘是否弹出（V-12 冒烟）。
4. 从多任务划掉应用，再从桌面冷启动：`V06 localStorage previousRuns` 应 ≥ 1；`V05 frontend already unpacked`。
5. 装包 2（V-19 demo），截图页面顶部 `[V19]` 结果（origin、安全上下文、localStorage、invoke 往返、iframe 里能否见到 ipc）。
6. 释放设备。

截图存 `docs/audit/device/run-02/`。
