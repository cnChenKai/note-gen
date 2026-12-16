# 任务 B：数据格式 / 数据库 / 文件布局 / 同步协议 / 持久化现状 审计

## 背景
项目：把开源软件 NoteGen（Tauri 2 + Next.js）做成 HarmonyOS 7 应用，**必须与官方桌面版数据互通**（Markdown 数据格式、SQLite 数据库、同步协议保持兼容）。
上游源码 `C:/Users/yxxck/Workspaces/NoteGen-Harmony/upstream/`（只读，**不要修改**）。先读 `C:/Users/yxxck/Workspaces/NoteGen-Harmony/AGENTS.md`。
线索（已粗扫）：
- SQLite：`src/db/*.ts`（`index.ts` 里 `Database.load('sqlite:note.db')`，另有 `src/lib/bm25-disk.ts` 的 `sqlite:bm25.db`）；建表在各 `src/db/*.ts` 与 `src/lib/wiki/context.ts`、`src/lib/wiki/pending-uploads.ts`。Rust 侧也碰数据库：`src-tauri/src/database_recovery.rs`、`record_transaction.rs`、`bm25_index.rs`、`vector_search.rs`、`backup*.rs`、`initial_setup.rs`。
- 同步：`src/lib/sync/`（约 2.8 万行）、`src/lib/self-hosted-sync/`（约 1.4 万行，含 `generated/openapi.ts`）、Rust 的 `self_hosted_*.rs`、`cloud_folder_sync.rs`、`apple_sync_credentials.rs`。
- 键值：`@tauri-apps/plugin-store`（`store.json` 等）。浏览器存储用法：grep `localStorage|indexedDB|sessionStorage`。
- 文件布局：`$APPDATA/article`（见 `src-tauri/tauri.conf.json` 的 assetProtocol scope）等，查 `src/lib/workspace*`、`src/lib/files*`、`src/lib/path*` 一类。

## 要产出（只写这些文件）
1. `docs/audit/data-and-sync.md`，按下面小节写，**每个事实带"文件路径:行号区间 + 你读到的要点"**：
   - **B1 SQLite**：每个数据库文件（名称、位置、由哪个插件/crate 打开、PRAGMA/journal 模式、迁移机制与版本号）。每张表的完整 DDL（字段、类型、主键、索引、默认值）与用途，按 `src/db/*.ts` 逐文件整理成表；注明哪些表参与同步、哪些是本地缓存/索引。列出所有 SQL 方言特性（FTS5、JSON1、窗口函数、`INSERT ... ON CONFLICT`、`RETURNING`、触发器、自定义函数、`sqlite-vec`/扩展加载等），因为鸿蒙侧 `@ohos.data.relationalStore` 或自带 SQLite 的 SQLite 版本与扩展能力可能不同（鸿蒙那一侧由别人核实，你只列"需要什么"）。
   - **B2 文件布局**：工作区（workspace）目录结构、笔记 Markdown 的命名/目录/frontmatter 格式、附件/图片目录、备份目录、`.notegen-*` 隐藏文件、`store.json` 等键值文件及其键清单（`src/stores/*`、各处 `Store.load(...)`）。给出一个"一个典型工作区的目录树"。
   - **B3 同步协议**：逐个后端（WebDAV、S3 类、Git 类、自托管 self-hosted、云盘文件夹等，以源码为准，不要凭印象）写：入口文件、远端对象/目录布局、元数据与版本号（清单文件、journal、锁）、冲突策略、增量算法、加密（算法、密钥派生参数、nonce/AAD、文件格式头、"packed" 格式字节布局，见 `self_hosted_crypto.rs`、`self_hosted_files.rs`、`self_hosted_security.rs`、`src/lib/self-hosted-sync/*`）、认证方式、与服务端 OpenAPI（`generated/openapi.ts`）的关系。给出"与官方桌面版互通必须字节兼容的清单"。
   - **B4 浏览器存储现状**：grep 出的每处 `localStorage/sessionStorage/indexedDB` 用途，判断：会不会存放"核心笔记/业务数据"？丢了会怎样？应该迁到哪里（SQLite/文件/plugin-store 对应的原生持久化）？
   - **B5 持久化可靠性相关代码**：原子写（`self_hosted_atomic_write`、`record_transaction.rs`、journal、`database_recovery.rs`、备份 `backup_manager.rs`）如何保证不丢数据；列出需要在鸿蒙上保持的语义（fsync/rename 原子性等），并指出鸿蒙文件 API 需要核实的点（核实交给别人，你只列清单）。
   - **B6 互通验证建议**：怎样用黄金样本（golden fixtures）验证与桌面版互通：需要哪些样本文件、如何生成（桌面版哪些操作）、断言什么。
2. `tools/audit/extract-schema.mjs`：一键重跑脚本（Node v22，仅标准库），从 `src/db/*.ts` 等抽取所有 `CREATE TABLE|INDEX|VIRTUAL TABLE|TRIGGER` 语句与 `ALTER TABLE`，输出 `docs/audit/schema.sql` 与 `docs/audit/schema-summary.md`（表名→文件:行号→字段）。
3. `tools/audit/scan-storage.mjs`：扫 `src` 的 `plugin-store` 键（`Store.load('xxx.json')` 的文件名、`.get('key')`/`.set('key')` 的键）与浏览器存储用法，输出 `docs/audit/store-keys.md`。

## 纪律
- 只读上游；只写 `docs/audit/` 与 `tools/audit/` 下属于你的文件；不 `git add/commit`。
- 结论必须来自你读到的代码；没读懂就写"未验证"。引用要精确到文件与行号。
- 涉及 HarmonyOS 平台行为的结论需官方文档依据（`tools/doc-search.ps1`、`tools/doc-fetch.ps1`，用法见脚本头；输出到文件再读，控制台是 GBK 会乱码）；不查就标"未验证"。
- 完成后用一段话汇报：写了哪些文件、最关键的 5 个发现（尤其是会破坏互通的风险）、未验证项。
