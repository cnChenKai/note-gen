---
inclusion: always
---

# AGENTS.md — NoteGen-Harmony 项目约束（所有 agent 必读）

## 硬性约束：HarmonyOS 文档优先

凡新增或修改**依赖 HarmonyOS / ArkTS / ArkUI / ArkWeb / hvigor 平台行为**的实现，无论是否自认为熟悉，都必须：

1. **先取得当前版本适用的华为官方文档依据**，再写代码。
2. **在代码注释或提交信息里写明依据**：文档链接或条目名 + 适用的 API 版本（本项目基线见下）。
3. 训练记忆、已有源码、搜索摘要、其他 AI 的回答、博客论坛，**都不能代替官方文档核验**。
4. 与文档不符时**以文档为准**。文档没写清的行为，标注 `UNVERIFIED` 并在真机/云真机上验证后再去掉。

核验渠道（按优先级）：
- **首选：华为官方知识 MCP `huawei-dev-knowledge`**（服务器 `https://connect-api.cloud.huawei.com/api/developerknowledge/mcp`，工具 `searchDocuments` 检索、`getDocumentsById` 取整篇）。所有 HarmonyOS/ArkTS/ArkUI/ArkWeb/N-API/NDK/hvigor 结论先用它查。工具箱里看不到该服务器的工具时，用同一服务器的 HTTP 客户端：`tools/hdk-mcp.ps1`（单查）、`tools/hdk-batch.ps1`（批量）、`tools/hdk-getdocs.ps1`（整篇存 `docs/audit/mcp-docs/`）。引用写 `[文档:<ID>]`，ID 为 MCP 返回 parent 的末段。
- 官方文档站 `https://developer.huawei.com/consumer/cn/doc/`。该站是前端渲染，`web_fetch` 取不到正文，用 `browser` 工具：`navigate` → `wait_for` → `js` 读 `document.body.innerText`。
- 本机 SDK 里的 `.d.ts`（`C:\Users\yxxck\HarmonyOS\command-line-tools\sdk\default\...`）是官方发布物，可作 API 签名依据，但行为语义仍以文档为准。

注释写法示例：
```
// 依据: ArkWeb「前端页面调用应用侧函数」 https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/web-in-page-app-function-invoking  (API 26.0.0, 更新于 2026-11-30)
```

## 版本基线（核验记录见 docs/PLAN.md §4）
- 目标系统：HarmonyOS 7.0，对应 API 版本 **26.0.0**（SemVer 格式，自 26.0.0 起）。
- `build-profile.json5`：`compatibleSdkVersion`/`targetSdkVersion` 写 `"26.0.0"`（字符串）。
- 本机命令行工具带的 SDK 是 26.0.1（增量版，官方称"仅供尝鲜"）；用它构建，但不使用 26.0.1 才有的 API。

## 其它约束
- 只在工作区 `C:\Users\yxxck\Workspaces\NoteGen-Harmony` 与 `C:\Users\yxxck\HarmonyOS\command-line-tools` 读写。不改系统环境变量/注册表/防火墙。环境变量只在进程内设置（`tools/env.ps1`）。
- 不读凭据文件；签名证书、密码不入库（`.gitignore` 已排除 `*.p12 *.p7b *.cer *.csr`）。
- 上游：`upstream/` 是 `codexu/note-gen` 的克隆，`origin` 推送已禁用。只推到用户 fork（`fork` 远端，`cnChenKai/note-gen`）的功能分支，**绝不推上游**。
- 许可证：上游 GPL-3.0，本项目同为 GPL-3.0，保留版权声明，公开源码。
- 品牌（名称、包名、图标）是占位，改名只改 `brand.json` 后运行 `tools/apply-brand.ps1`。
- 测试顺序（用户 2026-12-17 改定，取代"不下载模拟器镜像"）：先本机模拟器（Command Line Tools 自带 Emulator，命令行操作，脚本在 `tools/emu/`；镜像与实例放 `C:\Users\yxxck\HarmonyOS\emu-images`、`emu-instances`），再华为云真机复核，最后用户实机。一次只开一个模拟器，用完关掉。需要登录时由用户操作。
- 工程命令：构建 `tools/build-hap.ps1`；环境 `. tools/env.ps1`。
- 进度写 `docs/STATUS.md`；上架清单写 `docs/PUBLISH.md`。
- 推送 fork：git -c credential.helper= -c "credential.helper=!gh auth git-credential" push fork <分支>（在 upstream/ 内；不改全局 git 配置）。
- 命令行防卡住：每条命令前先设 `$env:GIT_PAGER='cat'; $env:PAGER='cat'`（只在本进程）；所有 git 命令都写 `git --no-pager`；所有长命令（构建、测试、签名、循环脚本）都给超时，不在后台丢下不管。2026-12-16 本机命令行两次卡死（连 `echo ok` 都超时），原因未查明，不要下结论。
