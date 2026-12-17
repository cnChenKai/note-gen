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
| 平板、电脑 | 计划中（开发阶段 M2） |

## 当前状态

**验证完成，进入开发。现在还不能使用**，没有可安装的版本。

验证阶段（V-01~V-21）在 2026-12-17 结束。逐项结论、测试环境和证据见 [验证总结 `ohos/docs/VERIFICATION-SUMMARY.md`](./ohos/docs/VERIFICATION-SUMMARY.md)，原始记录在 [`ohos/docs/VERIFICATION-RESULTS.md`](./ohos/docs/VERIFICATION-RESULTS.md)。要点：

- 路线确认：ArkWeb 承载原版前端，ArkTS 宿主负责系统能力，Rust 核心经 N-API 调用。Tauri 的鸿蒙分支做过对照，不采用。
- 在云真机和模拟器上跑通的：Rust 核心经 N-API 调用；原版前端离线加载并进入主页（默认 0 个外部请求）；桥接白名单（iframe 调不到原生能力）；原子写在强杀 1000 次下 0 损坏；通知、朗读、分享、OCR。
- 只部分通过、或移到开发阶段再测的：与桌面版数据互通、编辑器里的输入法、真机性能、选文件夹、有声音的语音识别、平板和电脑布局、上架预演。

下一步是开发阶段第一步 M1：能离线新建、编辑、保存笔记的最小版本。范围草案见 [`ohos/docs/PLAN.md`](./ohos/docs/PLAN.md) §8。

## 仓库结构

| 路径 | 内容 |
| --- | --- |
| 根目录 | NoteGen 0.41.0 上游源码，加少量移植补丁（见「修改说明」） |
| [`ohos/`](./ohos/) | 鸿蒙移植的工作区：宿主原型、探针、脚本和文档 |
| [`ohos/harmony/`](./ohos/harmony/) | 鸿蒙宿主工程原型（ArkTS + ArkWeb），还不是能用的应用 |
| [`ohos/probes/`](./ohos/probes/) | 验证阶段用的探针工程（N-API、ArkWeb、系统能力、SQLite、崩溃测试） |
| [`ohos/core-v02/`](./ohos/core-v02/)、[`ohos/core-v04/`](./ohos/core-v04/) | Rust 核心的编译探针与单元测试 |
| [`ohos/tools/`](./ohos/tools/) | 构建、签名、模拟器、官方文档检索脚本 |
| [`ohos/docs/`](./ohos/docs/) | 架构、计划、验证、进度、上架清单 |

## 架构

ArkWeb 承载 NoteGen 原版前端，ArkTS 宿主负责系统能力，Rust 核心沿用上游后端的业务逻辑（经 N-API 调用）。详见 [`ohos/docs/ARCHITECTURE.md`](./ohos/docs/ARCHITECTURE.md)。

## 与桌面版数据互通（目标）

目标是和 NoteGen 桌面版用同一份数据：笔记仍是普通 Markdown 文件，数据库结构和同步协议保持一致。验证阶段只做了一部分（电脑版的备份能逐字节读出、旧数据库能重放建库代码），完整的互通要到开发阶段才测，目前不能保证。

## 如何构建

现在只能构建宿主原型和探针，构建出来的不是能用的应用。

- 环境：Windows；华为 Command Line Tools 26.0.1（不需要 DevEco Studio）；Rust 加 `aarch64-unknown-linux-ohos` 目标。
- 设置环境：`. ohos/tools/env.ps1`（只在当前 PowerShell 进程里设置；里面的工具路径是作者本机的，要改成你自己的）。
- 构建原型 HAP：`ohos/tools/build-hap.ps1`。
- 签名：`ohos/tools/sign-hap.ps1`。证书和密码不在仓库里，申请步骤见 [`ohos/docs/SIGNING-STEPS.md`](./ohos/docs/SIGNING-STEPS.md)。
- 本机模拟器：见 [`ohos/tools/emu/README.md`](./ohos/tools/emu/README.md)。

注意：这些脚本是按作者本机的工作区布局写的（上游源码放在工作区的 `upstream/` 子目录）。在本仓库里上游源码就是根目录，所以带前端的构建（`build-arkweb.ps1 -WithFrontend`）和引用上游 Rust 源码的单测（`core-v04`）还要改路径才能直接运行。

## 修改说明

依据 GPL-3.0 第 5(a) 条，说明本项目相对原作品的修改：

| 日期 | 修改 |
| --- | --- |
| 2026-12-16 | 以 NoteGen 0.41.0（上游提交 `5247db2`）为基础，建立 `harmony/port` 分支 |
| 2026-12-16 | `src/lib/check.ts`：把平台 `ohos` 视为移动端（原型） |
| 2026-12-16 | 重写 README 为本移植的说明（中文 `README.md`、英文 `README.en.md`），删除上游 `README.zh-CN.md` |
| 2026-12-17 | 新增 `ohos/` 目录：鸿蒙宿主原型、验证探针、脚本和文档（验证阶段的工作区）。上游文件没有改动 |
| 2026-12-17 | README：状态改为「验证完成，进入开发」，构建说明与文档指向 `ohos/` |

计划中的修改：把 `ohos/harmony/` 原型做成正式应用，把上游 Rust 后端改造成能在鸿蒙上运行的核心库，更换图标（现在是占位图）。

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
