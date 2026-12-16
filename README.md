<div align="center">

# 轻萃 JotBrew

**随手丢料、AI 萃取**

轻萃是开源笔记 NoteGen 的鸿蒙移植。想到什么，就像往杯里丢原料一样随手记下，不管顺序，不管排版。整理交给 AI，慢慢萃取、冲煮，只留下干货。

<p>
  简体中文
  ·
  <a href="./README.en.md">English</a>
</p>

</div>

> [!IMPORTANT]
> **这是非官方移植。** 轻萃基于 [NoteGen](https://github.com/codexu/note-gen)（作者 [codexu](https://github.com/codexu)）修改而来，与 NoteGen 及其作者没有隶属或合作关系，也未获得其背书。文中的「NoteGen」只用来说明本项目的来源。
>
> 原作品版权声明（照录上游 [LICENSE](./LICENSE)）：`Copyright (C) 2025 codexu, https://notegen.top/.`
>
> 本项目同样以 [GNU General Public License v3.0](./LICENSE) 发布，源码在 <https://github.com/cnChenKai/note-gen>（`harmony/port` 分支）。修改内容与日期见下文「[修改说明](#修改说明)」。

## 理念

名字来自一个比喻：

- **记录**像随手往杯里丢灵感原料。一句话、一张截图、一个链接，想到就丢进去，不管顺序，不管排版。
- **整理**交给 AI。它把这些原料慢慢萃取、冲煮，最后只留下干货，成为一篇清楚、可继续编辑的笔记。

这正是 NoteGen 「先记录，再整理」理念的延续：记录和整理分成两步，记录时不必先想好标题和结构。

英文名 JotBrew 由 Jot（随手记）和 Brew（冲煮）组成。Brew 这个词在开源工具圈很亲切，很多人每天都在用 Homebrew。

## 目标设备

| 项 | 计划 |
| --- | --- |
| 系统 | HarmonyOS 7（API 26.0.0） |
| 手机 | 优先支持 |
| 平板、电脑 | 计划中 |

## 当前状态

**验证阶段，尚不能使用。** 目前没有可安装的版本。

已在验证中通过的项目（完整记录在本地验证文档 VERIFICATION-RESULTS，尚未发布到本仓库）：

| 编号 | 内容 | 结果 |
| --- | --- | --- |
| V-01 | Rust 交叉编译到 `aarch64-unknown-linux-ohos`（Windows 主机） | 通过 |
| V-02 | 上游 Rust 后端里与 Tauri 无关的依赖能编到鸿蒙 | 通过（需改 2 处 TLS 配置） |
| V-03 | Rust → N-API → HAP，在云真机（Mate 90，HarmonyOS 7.0.0.130）上调用 | 通过 |
| V-04 | 核心逻辑的宿主侧单元测试与黄金向量 | 通过（15/15，发现 1 处 Unicode 版本差异） |
| V-06/07/08 | ArkWeb 能力、桥接安全、桥接吞吐（真机探针） | 大部分通过，有 3 处问题待解决 |
| V-09 | SQLite 引擎一致性 | 主机侧通过，设备侧待复核 |

尚未验证：原版前端在 ArkWeb 里离线完整运行（V-05）、与桌面版数据互通（V-11）、输入法、性能、后台恢复等。

本仓库 `harmony/port` 分支目前只有上游源码和少量移植补丁；鸿蒙宿主工程还未发布到这里（计划中）。

## 架构

ArkWeb 承载 NoteGen 原版前端，ArkTS 宿主负责系统能力，Rust 核心沿用上游后端的业务逻辑（经 N-API 调用）。

## 与桌面版数据互通（目标）

目标是和 NoteGen 桌面版用同一份数据：笔记仍是普通 Markdown 文件，数据库结构和同步协议保持一致。这一点还在验证中（V-11），目前不能保证。

## 如何构建

构建说明尚未发布到本仓库（计划中）。

## 修改说明

依据 GPL-3.0 第 5(a) 条，说明本项目相对原作品的修改：

| 日期 | 修改 |
| --- | --- |
| 2026-12-16 | 以 NoteGen 0.41.0（上游提交 `5247db2`）为基础，建立 `harmony/port` 分支 |
| 2026-12-16 | `src/lib/check.ts`：把平台 `ohos` 视为移动端（原型） |
| 2026-12-16 | 重写 README 为本移植的说明（中文 `README.md`、英文 `README.en.md`），删除上游 `README.zh-CN.md` |

计划中的修改：新增鸿蒙宿主（ArkTS + ArkWeb）、把上游 Rust 后端改造成可在鸿蒙上运行的核心库、更换应用名称与图标。

## 许可证

本项目以 [GNU General Public License v3.0](./LICENSE) 发布。`LICENSE` 文件保持上游原样。

源码：<https://github.com/cnChenKai/note-gen>（`harmony/port` 分支）

## 致谢

感谢 NoteGen 作者 [codexu](https://github.com/codexu) 和所有 NoteGen 贡献者。轻萃的前端和后端逻辑都来自他们的工作。

<a href="https://github.com/codexu/note-gen/graphs/contributors">
  <img src="https://contrib.rocks/image?repo=codexu/note-gen" alt="NoteGen 贡献者">
</a>

同样感谢每一位提交问题、分享想法、改进翻译、补充文档和贡献代码的人。

NoteGen 使用的部分开源项目：Tauri、Next.js、React、Tailwind CSS、shadcn/ui、Radix UI、Tiptap、CodeMirror、Yjs、mermaid、KaTeX 等。仓库内附带的 [tauri-plugin-clipboard](./src-tauri/vendor/tauri-plugin-clipboard)（MIT，Copyright (c) 2024 Huakun Shen）保留其原许可证。各依赖的许可证以其自身仓库为准。
