# 云真机第 1 次：测试清单（用机前列好，一次测完，用完立即释放）

日期：2026-12-16。设备：华为云调试，手机 1 台（优惠机型、系统尽量 HarmonyOS 7 / API 26.0.0）。预计 30~45 分钟，在每天 360 分钟免费额度内。

签名包（release，`hap-sign-tool verify-app` 均通过；Profile 为 release / app_gallery，包名 com.mubibai.jotbrew，分发证书与 `.signing/JotBrew.cer` 实体证书一致）：

| 顺序 | 包 | 本地路径 |
|---|---|---|
| 1 | V-03 + V-09 探针 | `probes/v03-napi/entry/build/default/outputs/default/entry-default-signed.hap` |
| 2 | ArkWeb 探针（V-05~V-08，含真前端） | `probes/arkweb/entry/build/default/outputs/default/entry-default-signed.hap` |
| 3 | V-19 Tauri demo | `probes/v19-tauri-ohos/src-tauri/gen/ohos/entry/build/default/outputs/default/entry-default-signed.hap` |

三个包同一包名，后装的会覆盖前一个，所以按顺序装、测完再装下一个。

## 要测的项

1. 记录设备型号、系统版本、API 版本（设置 → 关于手机，或云调试设备信息）。
2. 装包 1 → 桌面截图：应用名是否显示"轻萃"（中文系统）。
3. 打开包 1 → 等结果出齐 → 截图；导出 hilog，筛 `[V03]`：ping、selfTest、1 MB echoBytes、slowTask 是否回到 JS 线程、panicTest、sqliteProbe（V-09 S1 设备侧）。
4. 包 1 切后台再切回，不崩（截图）。
5. 装包 2 → 打开 → 等约 3 分钟到 `ALL DONE` → 结果区滚动截图；导出 hilog，筛 `[PROBE]`（V-05 外联/白屏、V-06 能力表、V-07 桥与导航、V-08 吞吐与 60 s 流式）。
6. 包 2 冷启动第二次：`V06 localStorage previousRuns` 应 ≥ 1。
7. 包 2 真前端阶段：点一个输入框，看软键盘是否弹出、能否输入中文（V-12 冒烟，截图）。
8. 包 2 运行时看云调试的性能/内存面板（若有）记一个数（V-14 冒烟）。
9. 装包 3 → 打开 → 截图页面顶部 `[V19]` 结果；导出 hilog 筛 `[V19]`。
10. 释放设备。

截图与日志存 `docs/audit/device/run-01/`（不含个人信息的才入库）。
