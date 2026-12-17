# 云真机第 1、2 次（2026-12-16）

清单：`../run-01-plan.md`。结论写在 `docs/VERIFICATION-RESULTS.md` 的 V-03 与 V-05~V-08 两节。

| 会话 | 设备 | 系统 | 用时 | 做了什么 |
|---|---|---|---|---|
| 1 | Mate 90（HLS-AL00，直板） | HarmonyOS 7.0.0.130，API 26 | 20 分钟（自动结束） | V-03 探针全程；应用名；切后台；ArkWeb 探针（无前端版）全程 |
| 2 | OSTA O1 Pro（ACO-AL00，直板） | HarmonyOS 7.0.0.111，API 26 | 20 分钟 | 重传同版本包被去重，未跑出结果；手动释放 |

免费额度：360 → 320 分钟（会话按 20 分钟计）。未开通按量付费，没有扣费。

截图（无个人信息，云设备未登录任何账号）：

| 文件 | 内容 |
|---|---|
| 01-v03-result-top.png / 02-v03-result-zoom.png | V-03：ping、selfTest、panic、echoBytes、sqliteProbe 开头 |
| 03-v03-result-bottom.png / 04-v03-slowtask-zoom.png | V-03：DDL 重放结尾、slowTask 回到 JS 线程 |
| 05-recents-app-name.png / 06-app-name-zoom.png | 多任务卡片上的应用名"轻萃" |
| 07-v03-after-resume.png | 从后台切回后界面完好 |
| 10-arkweb-installed.png / 11-arkweb-v06-page-1.png | ArkWeb 探针开始运行；V-06 能力表 |
| 12-arkweb-evil-main.png | 主框架跳到 evil.local 后的页面 |
| 13~15-arkweb-panel-p1~p3.png | 原生结果面板全部 3 屏（V-05~V-08 每一行） |

下次（第 3 次）要补：ArkWeb 探针改后复测（代理吞吐、WASM 流式、localStorage 重启保留）；V-19 Tauri demo；V-05 真前端（需先把 36 MB 包降到 25 MiB 以下，或由用户接管浏览器自己选文件上传）。
