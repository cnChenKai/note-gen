# STATUS

更新：2026-12-16

## 已完成
- 上游克隆 + fork 到 cnChenKai/note-gen，分支 `harmony/port`（已推 fork，上游 push 已禁用）
- 版本核实：HarmonyOS 7.0 = API 26.0.0；工程 `compatibleSdkVersion`/`targetSdkVersion` = `"26.0.0"`，构建通过（依据见 docs/PLAN.md §4）
- AGENTS.md 与 .kiro/steering/harmony-docs-first.md（文档优先硬约束）
- brand.json + tools/apply-brand.ps1（占位名/包名集中配置）
- PLAN.md 第 2 版：路线对比按官方文档补强
- 原型（路线未定，不再扩展）：ArkWeb 壳、Tauri shim、fs/store 桥；上游前端 pnpm build 通过

## 在做
- 等用户确认路线（见 PLAN §7）

## 阻塞
- 无

## 需要用户
- 讨论并确定路线；官方知识 MCP 装好后我会改用它核验

## 复现上游前端构建（pnpm 11）
在 upstream/ 建 pnpm-workspace.yaml（不入库）：allowBuilds 里 esbuild、sharp 为 true，overrides 里 '@lezer/common': 1.5.2；然后 pnpm install --frozen-lockfile、pnpm build（走代理 127.0.0.1:10808 仅限进程环境变量）。