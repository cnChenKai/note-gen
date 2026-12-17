# 任务 B：数据格式 / 数据库 / 文件布局 / 同步协议 / 持久化现状 审计

- 审计对象：`upstream/`，基线 `5247db2 release: v0.41.0`（`src-tauri/tauri.conf.json:4` version 0.41.0）。工作树 HEAD 为 `5a8d0a6`（本项目加的 ohos 平台垫片提交，与本审计无关）。
- 引用格式：`路径:行号` 均相对 `upstream/`。**只写读到的事实**；没读到/没验证的写"未验证"。
- 重跑脚本：`node tools/audit/extract-schema.mjs`（产出 `docs/audit/schema.sql`、`schema-summary.md`）；`node tools/audit/scan-storage.mjs`（产出 `docs/audit/store-keys.md`）。两者仅用 Node 标准库，启发式，限制写在脚本头。
- 平台（鸿蒙）侧能力**一律未核实**，本文只列"需要什么"。唯一的外部核验：plugin-sql / plugin-store / sqlx 的行为取自其 GitHub 源码（见 §B1.1、§B5），不是本机构建产物，也不是华为文档。

---

## 0. 先看这些（最关键的发现）

1. **没有 schema 版本号，迁移 = 每次启动重放"幂等 DDL + try/catch ALTER + 重建触发器"。** 全仓库无 `user_version`/迁移表（`git grep user_version` 零命中；初始化顺序 `src/db/index.ts:142-188`）。含义：鸿蒙端若直接复用同一份 TS 初始化代码，库文件天然互通；若在原生侧另写一套建表，必须逐字对齐（含触发器），否则桌面版打开会"补列/重建触发器"并可能覆盖。见 §B1.4。
2. **`note.db` 的位置在上游自己就不一致**：`tauri-plugin-sql` 把 `sqlite:note.db` 解析到 `app_config_dir()`（plugin 源码 `plugins/sql/src/wrapper.rs`，v2 分支），`src-tauri/src/database_recovery.rs:10-14` 也用 config 目录；但 Rust 里的 `self_hosted_*` 命令（`self_hosted_files.rs:103-105,220-222,260-261,309-310,401-402,637-639,652-653`）和备份（`backup_manager.rs:390,425`）一律拼 `app_data_dir()/note.db`。Windows/macOS 上两个目录相同所以没暴露，Linux 上不同（`initial_setup.rs:155-175,219-221` 自己也同时检查两个路径）。**鸿蒙垫片必须让 config/data 两个目录指向同一处，或统一 DB 路径**，否则自托管同步的文件日志（`create_if_missing(false)`，`self_hosted_files.rs:734-738`）会直接报错、备份会备出空库。
3. **向量索引用的是 BLOB(f64 小端)，不是 JSON**：`vector_documents.embedding` 实际存 `f64::to_le_bytes` 拼接（`vector_search.rs:17-19`），读出时才转成 JSON 字符串（`vector_search.rs:41-77`）；旧数据可能仍是 JSON 文本（`vector_search.rs:8-15`、`:119-123`）。跨设备的知识库快照（`.data/rag/*`）用的是 JSON 文本 embedding。**`read/write_vector_documents`、`search_vector_documents`、`execute_record_transaction`、`replace_bm25_source`、`search_article_fuzzy` 等 Rust 命令在鸿蒙端都要有等价实现**（TS 侧直接 `invoke`）。
4. **自托管同步（selfHosted）的线格式是自带的加密协议**：XChaCha20-Poly1305，`packed = nonce(24) || ciphertext||tag`，全部 Base64URL 无填充，AAD 为固定字符串，对象 ID 为 UUIDv5（命名空间=workspaceId，名称=NFC 规范化路径或 `domain/localKey`）。服务端 OpenAPI **不在仓库里**（`src/lib/self-hosted-sync/generated/openapi.ts` 只是占位 `Record<string, never>`），真实协议只能从 `protocol.ts`/`client.ts` 反推；官方服务端 `https://sync.notegen.top`（`service-source.ts:1`）。"managed" 模式下工作区密钥是客户端生成后**明文 Base64URL 发给服务端**（`profile.ts:213-232`，`client.ts:218-231`），不是端到端加密；`argon2id/x25519/HKDF` 的包装密钥命令已实现但 TS 侧当前**没有调用点**。
5. **持久化可靠性有几处"非原子"**：`tauri-plugin-store` 的 `save()` 是 `fs::write`（截断重写，无 fsync、无临时文件，plugin 源码 `plugins/store/src/store.rs`），而 `store.json` 里存着全部设置与明文凭据；编辑器写笔记用 `plugin-fs` 的 `writeTextFile`（`src/lib/editor-text-save.ts:19-53`，非原子）；`cloud_folder_sync.rs:355-382` 在 Windows 上"先删再改名"。只有自托管同步的写文件路径有"journal + 临时文件 + fsync + 原子替换/NOREPLACE + 恢复"（`self_hosted_files.rs:75-190,651-735`）。鸿蒙端的垫片应至少让 `store.json` 与 `.ngbackup` 走原子写。见 §B5。
6. **`store.json` 与 `.ngbackup` 含明文密钥**（`accessToken`、`giteeAccessToken`、`gitlabAccessToken`、S3 `secretAccessKey`、WebDAV `password`、`aiModelList[].apiKey`、`webSearch.apiKey`、`oneDriveAuthTokens` 等，键清单见 `docs/audit/store-keys.md`）。同步时靠 `excludeSensitiveConfig`（默认 true）过滤（`src/config/sync-exclusions.ts:244-315`），但本地备份/`export_app_data` 会把 `store.json` 整个打进 zip（`backup_manager.rs:207-262`、`backup.rs:116-140`）。

---

## B1 SQLite

### B1.1 数据库文件

| 文件 | 位置 | 谁打开 | 说明 |
|---|---|---|---|
| `note.db`（+`-wal` `-shm`） | plugin-sql 解析到 `app_config_dir()/note.db`（见上 §0-2）；Rust 自写命令拼 `app_data_dir()/note.db` | TS：`Database.load('sqlite:note.db')`（`src/db/index.ts:24`）。Rust：`tauri_plugin_sql::Builder::default()`（`lib.rs:126`、`main.rs:157`）持有连接池，键 `"sqlite:note.db"`（`record_transaction.rs:46`）；另有独立 sqlx 单连接直开文件：`self_hosted_files.rs:734-738`（`create_if_missing(false)`）、`backup_manager.rs:116-141`（只读 + `VACUUM INTO`）、`initial_setup.rs:127-153`（只读） | 主库：笔记元数据、记录、聊天、同步状态、知识库登记。 |
| `bm25.db`（+`-wal -shm -journal`） | 同样由 plugin-sql 解析（config 目录） | TS：`Database.load('sqlite:bm25.db')`（`src/lib/bm25-disk.ts:10`）；Rust：`bm25_index.rs:25`（池键 `"sqlite:bm25.db"`） | **本地缓存**，可重建；备份/同步/云盘迁移都显式排除（`backup.rs:15-21`、`sync-exclusions.ts:21-23`、`backup_manager.rs:164`）。 |

- **驱动与 SQLite 版本**：`Cargo.toml` 的 `sqlx = { version = "0.8.6", default-features = false, features = ["runtime-tokio","sqlite"] }` + `tauri-plugin-sql`(`features=["sqlite"]`)，`Cargo.lock` 解析为 `sqlx-sqlite 0.8.6`、`libsqlite3-sys 0.30.1`、`tauri-plugin-sql 2.3.0`、`tauri-plugin-store 2.3.0`。sqlx 0.8.6 的 `sqlite` feature = `sqlx-sqlite/bundled`（sqlx `Cargo.toml` v0.8.6）→ **自带编译的 SQLite，不用系统库**；具体 SQLite 版本号 **未验证**（`libsqlite3-sys 0.30.1` 对应的内置版本需在构建产物里查 `select sqlite_version()`）。
- **PRAGMA / 日志模式**：应用代码**不设置** `journal_mode`/`synchronous`/`busy_timeout`/`foreign_keys`（`git grep -i "pragma"` 只命中 `table_info`、`quick_check`、bm25 的 `auto_vacuum`/`incremental_vacuum`）。实际取决于 sqlx 0.8.6 默认值（核验来源：sqlx GitHub `v0.8.6/sqlx-sqlite/src/options/mod.rs`、`migrate.rs`、`lib.rs`）：
  - `foreign_keys = ON`（每条连接）。`self_hosted_*` 表有 `references ... on delete cascade`，所以**外键约束是生效的**，鸿蒙端的 SQLite 连接必须同样开启，否则级联删除行为会不同。
  - `journal_mode` 不主动设置；新建库时 `Sqlite::create_database` 在 `CREATE_DB_WAL=true`（默认）时以 **WAL** 创建，WAL 是库文件级持久属性。本仓库 `database_recovery.rs:6` 把 `note.db-wal`/`note.db-shm` 列为数据库文件，与此一致。**plugin-sql 是否走 `create_database` 未逐行核对**（`ensure_database::<Sqlite>` 函数体未读）→ WAL 属**推断**。
  - `synchronous` 默认 FULL；`busy_timeout` 5 秒。
  - `bm25.db` 额外 `PRAGMA auto_vacuum = INCREMENTAL`（`bm25-disk.ts:12`）与 `PRAGMA incremental_vacuum`（`:127`）。
- **迁移机制**：见 §B1.4。无版本号。

### B1.2 note.db 全部表（最终有效结构）

约定：时间戳均为 JS `Date.now()` 毫秒整数（`julianday('now')` 换算同一单位，例如 `src/db/index.ts:78`）；布尔多为 `integer 0/1`，少数 `boolean` 列声明；`$N` 占位符由 plugin-sql 绑定。完整原始 DDL（逐条 + 行号）见 `docs/audit/schema.sql`，字段摘要见 `docs/audit/schema-summary.md`。下表的"来源"是建表语句位置；"+ALTER"是后续补列（均在启动时 try/catch 幂等执行）。

**同步参与度**图例：**F** = 文件型后端（GitHub/Gitee/GitLab/Gitea/S3/WebDAV/云盘）经 `.data/*` JSON 同步；**S** = 自托管协议同步；**L** = 仅本地（缓存/索引/设备状态，不同步）。

| 表 | 来源 | 字段（类型/约束/默认） | 索引/触发器 | 用途 | 同步 |
|---|---|---|---|---|---|
| `tags` | `src/db/tags.ts:40`，`+ALTER sortOrder` `:54` | `id integer pk autoincrement`, `name text not null`, `isLocked boolean default false`, `isPin boolean default false`, `sortOrder integer default 0` | 触发器 `tags_trash_records_before_delete`（`tags.ts:76`，删 tag 前把该 tag 下记录挪到关联 tag/回收站并改 `record_tag_metadata`）；自托管触发器 `self_hosted_tag_identity_insert/delete`（`self-hosted-sync.ts:411,418`） | 记录标签。首次建库插入锁定标签 `Idea`（`tags.ts:63-73`）。`name` 里 `/` 表示层级（`marks.ts:50-57`）。 | F（`.data/tags.json`）+ S（kind `tag`） |
| `marks` | `src/db/index.ts:30` | `id integer pk autoincrement`, `tagId integer not null`, `type text not null`（`scan/text/image/link/file/recording/todo`，`marks.ts:25`）, `content text`, `url text`, `desc text`, `deleted integer default 0`, `createdAt integer`, `sourceId text` | 唯一部分索引 `idx_marks_source_id on marks(sourceId) where sourceId is not null`（`:47`）；触发器 `record_tags_move/delete/insert/update`（`:63-93`）；`bm25_record_*_v1`（`bm25-source-revisions.ts:38-42`）；自托管 `self_hosted_marks_*`（动态，`self-hosted-sync.ts:445-467`） | "记录"（随手记）。`deleted=1` 是回收站软删除。`sourceId` 是跨设备稳定 UUID（旧行为 NULL，用 `String(id)` 兜底）。 | F（`.data/marks.json`）+ S（kind `mark`） |
| `record_tag_metadata` | `src/db/index.ts:51`，`+ALTER updatedAt` `:59` | `markId integer pk`, `tagIds text not null`（JSON 整数数组，含主标签）, `updatedAt integer not null default 0` | 见 `marks` 触发器 | 一条记录的全部标签。**需要 `json_each/json_group_array`。** | 并入 `marks.json` 的 `tagIds/tagUpdatedAt`（`outbox.ts:929-931`、`marks.ts:59-76`） |
| `notes` | `src/db/notes.ts:21` | `id pk autoincrement`, `tagId integer not null`, `content text`, `locale text not null`, `count text not null`, `createdAt integer not null` | — | 旧版"笔记"表，仍被 `chat-tools.ts`、`auto-memory.ts` 少量引用；未发现独立同步通路（只在自托管切换备份白名单里，`switch-backup.ts:35`）。`initNotesDb` 另会创建 `AppData/article` 目录（`notes.ts:13-16`）。 | 未发现 |
| `chats` | `src/db/chats.ts:75` | `id pk autoincrement`, `tagId integer not null`, `content text`, `role text not null`, `type text not null`, `image text`, `images text`, `imageAnalyses text`, `attachments text`, `inserted boolean default false`, `createdAt integer not null`, `ragSources text`, `agentHistory text`, `thinking text`, `quoteData text`, `uiBlocks text` | `+ALTER`（`chats.ts:98-236`）：`ragSourceDetails text`, `condensedFrom text`, `originalTokenCount integer`, `originalMessageCount integer`, `condensedAt integer`, `condensedContent text`, `conversationId integer`, `syncId text`, `syncUpdatedAt integer`。唯一索引 `idx_chats_sync_id(syncId)`（`:272`），`idx_chats_conversation_created(conversationId, createdAt desc, id desc)`（`:274`）；自托管触发器 `self_hosted_chats_*` | 聊天消息（多个字段是 JSON 文本）。`syncId` 由 UUIDv5 补齐，命名空间 `50fe78e8-9e50-4ef0-b7fb-7274bf2dd454`（`chats.ts:13`）。 | F（`.data/conversations/items/{syncId}.json`）+ S（kind `message`） |
| `conversations` | `src/db/conversations.ts:51` | `id pk autoincrement`, `title text not null`, `createdAt integer not null`, `updatedAt integer not null`, `messageCount integer default 0`, `isPinned integer default 0`, `archivedAt integer`, `archiveUpdatedAt integer` | `+ALTER syncId text, syncUpdatedAt integer`（`:81,86`）。索引 `idx_conversations_created/updated`（`:65,68`），唯一 `idx_conversations_sync_id(syncId)`（`:126`）；触发器 `pause_archived_chat_schedules`、`cleanup_deleted_chat_schedules`（`chat-schedules.ts:17,23`）；自托管 `self_hosted_conversations_*` | 会话。旧聊天迁移时创建默认会话（`conversations.ts:132-`）。`syncId` = UUIDv5，命名空间 `da62245d-39f7-4135-936f-792b8da63706`（`conversations.ts:11`），名称 `JSON.stringify(['conversation', id, createdAt])`（`:114-117`）。 | F + S（kind `conversation`） |
| `conversation_compactions` | `src/db/conversation-compactions.ts:27` | `id pk autoincrement`, `conversationId integer not null`, `summary text not null`, `coveredThroughChatId integer not null`, `tailStartChatId integer`, `sourceTokenCount integer not null`, `summaryTokenCount integer not null`, `model text not null`, `promptVersion integer not null`, `revision integer not null`, `createdAt integer not null`；`+ALTER retainedTurnCount/prunedToolResultCount/prunedToolTokenCount integer not null default 0`（`:42-47`） | 索引 `idx_conversation_compactions_latest(conversationId, revision desc)` | 对话压缩摘要。 | F（并入会话 item 的 `compaction`，`conversation-sync.ts:76-89,102`）；S 未单列 |
| `conversation_sync_tombstones` | `src/db/conversation-sync-state.ts:15` | `entityType text not null`, `syncId text not null`, `conversationSyncId text`, `deletedAt integer not null`，`pk(entityType, syncId)` | 索引 `idx_conversation_sync_tombstones_conversation` | 会话/消息删除墓碑。 | F（`index.json` 的 `deleted`） |
| `conversation_sync_clock` | `conversation-sync-state.ts:28` | `id integer pk check(id=1)`, `value integer not null` | — | 单行逻辑时钟。 | L |
| `chat_schedules` | `src/db/chat-schedules.ts:8` | `workspace text not null`, `syncId text not null`, `draft text not null`, `enabled integer not null`, `nextAt integer`, `updatedAt integer not null`, `lastAt integer`, `lastSuccessAt integer`, `lastStatus text`, `lastSummary text`, `failures integer not null default 0`, `runId text`, `runOwner text`, `scheduledAt integer`, `preview integer not null default 0`，`pk(workspace, syncId)` | 见 `conversations` 触发器 | 会话定时任务（调度器声明"在 SQLite 里 claim 到期任务"，`app_setup.rs:53`）。 | L（同步目录未引用） |
| `canvases` | `src/db/canvases.ts:121` | `id text pk`, `title text not null`, `canvasType text not null`, `schemaVersion integer not null default 1`, `content text not null`, `undoStack text not null default '[]'`, `redoStack text not null default '[]'`, `thumbnailPath text`, `createdAt integer not null`, `updatedAt integer not null`, `pinnedAt integer`, `deletedAt integer`（`pinnedAt/undoStack/redoStack` 另有旧库补列 `:138-144`） | `bm25_canvas_*_v1` 触发器 | 画布。 | F（`.data/canvases/index.json` + `items/{id}.json`）+ S（kind `canvas`，Yjs） |
| `memories` | `src/db/memories.ts:181` | `id text pk`, `content text not null`, `embedding text`, `category text not null check(category in ('preference','memory'))`, `replaced_id text`, `access_count integer default 0`, `last_accessed_at integer`, `created_at integer not null`, `updated_at integer not null`；`+ALTER`（`:194-207`）：`kind text default 'fact'`, `scope_type text default 'global'`, `scope_id text`, `apply_mode text default 'relevant'`, `status text default 'active'`, `origin text default 'manual'`, `confidence real default 1`, `conflict_key text`, `embedding_model text`, `embedding_dimensions integer`, `indexing_status text default 'pending'`, `sensitivity text default 'normal'`, `last_recall_reason text`, `archived_at integer` | 5 个索引（`:223-227`）；`drop table if exists memory_evidence`、`delete where status='superseded'`（`:229-230`，**每次启动执行**）；自托管 `self_hosted_memories_*` | AI 记忆。 | F（`.data/memories.json`）+ S（kind `memory`） |
| `memory_jobs` | `memories.ts:233` | `id pk autoincrement`, `conversation_id integer not null`, `revision integer not null`, `status text not null`, `attempt_count integer not null default 0`, `error text`, `created_at`, `updated_at`，`unique(conversation_id, revision)` | `idx_memory_jobs_status` | 记忆提取任务队列。 | L |
| `memory_global_policy` | `src/db/memory-policy.ts:20` | `id integer pk check(id=1)`, `use_memories integer not null`, `generate_memories integer not null`, `exclude_external_context integer not null`, `generation_started_at integer not null default 0`, `defaults_version integer not null default 0`, `updated_at integer not null` | — | 单行策略。 | 并入 `memories.json` 的 `policy`（`auto-data-sync-queue.ts:2502-2535`）；自托管并入 `setting` 对象的 `memoryPolicy`（`outbox.ts:888-895`） |
| `activity_events` | `src/db/activity.ts:52` | `id pk autoincrement`, `source text not null`, `title text not null`, `description text`, `path text`, `tagId integer`, `dedupeKey text`, `createdAt integer not null` | 唯一部分索引 `idx_activity_events_dedupe(dedupeKey) where dedupeKey is not null`；`idx_activity_events_created_at(createdAt desc)`；`idx_activity_events_source_path_created_at` | 活动流。 | L |
| `image_analysis_cache` | `src/db/image-analysis-cache.ts:18` | `cacheKey text pk`, `imageHash text not null`, `queryHash text not null`, `ocrText text`, `visualAnalysis text`, `mimeType text`, `width integer`, `height integer`, `updatedAt integer not null` | `image_analysis_cache_hash(imageHash, updatedAt desc)` | OCR/识图缓存。 | L |
| `vector_documents` | `src/db/vector.ts:46` | `id pk autoincrement`, `filename text not null`, `chunk_id integer not null`, `content text not null`, `embedding blob not null`, `updated_at integer not null`，`unique(filename, chunk_id)` | `idx_vector_documents_filename`；每次启动执行 `update ... set filename='article:'||filename where filename not like 'article:%' and not like 'record:%' and not like 'canvas:%'`（`:65-71`） | RAG 向量块。`filename` 是知识源键：`article:<相对路径>` / `record:<id>` / `canvas:<id>`。embedding = f64 小端 BLOB（见 §0-3）。 | L；用户手动"上传知识库快照"才发布到 `.data/rag/*`（`rag-sync.ts:19-22,156-209`），格式为 JSON embedding 分页 |
| `knowledge_sources` | `src/db/knowledge.ts:65` | `source_key text pk`, `source_type text not null`, `source_id text not null`, `title text not null`, `locator text not null default '{}'`, `content_hash text not null`, `indexed_hash text`, `status text not null default 'pending'`, `error text`, `updated_at integer not null`，`unique(source_type, source_id)` | `idx_knowledge_sources_type_status`；触发器 `knowledge_revision_*`、`knowledge_tag_renamed_v1`（`knowledge.ts:99,104`） | 知识源登记（索引状态）。 | L |
| `canvas_knowledge_checkpoints` | `knowledge.ts:84` | `source_key text pk references knowledge_sources(source_key) on delete cascade`, `revision text not null`, `content_hash text not null` | — | | L |
| `knowledge_source_changes` | `knowledge.ts:95` | `source_key text pk`, `revision text not null` | — | | L |
| `bm25_source_revisions` | `src/db/bm25-source-revisions.ts:26` | `source_key text pk`, `revision text not null` | `bm25_{record,canvas}_{insert,update,delete}_v1` 触发器写 `hex(randomblob(16))` | 记录/画布没有修改时间，用随机令牌标记变更。 | L |
| `wiki_sources` `wiki_revisions` `wiki_pages` `wiki_jobs` `wiki_segments` `wiki_meta` | `src/db/wiki.ts:17-32` | 每表均为 `context_id text not null` + 业务键 + `payload text`（JSON）；`wiki_pages` 有**表达式部分索引** `wiki_pages_file_path on wiki_pages(context_id, json_extract(payload,'$.filePath')) where json_valid(payload)`（`:26`）；`wiki_revisions_input` 索引 | — | LLM Wiki 的编译状态（本地派生数据）。Wiki 的**成果**是工作区里的 `Wiki/` Markdown 文件，随普通文件同步。 | L |
| `wiki_sync_identity` | `src/lib/wiki/context.ts:77` | `id text pk`, `value text not null` | — | | L |
| `wiki_pending_uploads` | `src/lib/wiki/pending-uploads.ts:42` | `id pk autoincrement`, `workspace text`, `target text`, `path text`, `hash text`, `base_hash text`, `is_index integer`, `manual_only integer default 0`（均 not null 除 base_hash） | — | Wiki 文件待上传队列。 | L |

**自托管协议状态表（均为 L，设备本地）**：`self_hosted_sync_profiles`、`_workspace_bindings`、`_workspace_names`、`_workspace_keys`、`_object_mappings`、`_tag_identities`、`_revisions`、`_local_changes`、`_outbox`、`_inbox`、`_cursors`、`_conflicts`、`_blob_uploads`、`_file_journal`、`_received_folder_moves`、`_remote_objects`、`_yjs_updates`、`_sync_context`，定义在 `src/db/self-hosted-sync.ts:8-239`（原始 DDL 见 `schema.sql`），ALTER 补列 `:387-436`。要点：
- 事务性"发件箱/收件箱"：`self_hosted_local_changes`（由 5 张业务表上的触发器写入，域 `tag/mark/conversation/message/memory`，`self-hosted-sync.ts:241-252,445-467`；触发器带 `when (select suppress_triggers from self_hosted_sync_context where id=1)=0` 的开关）→ `self_hosted_outbox`（`command_id` 为主键的待发命令，`payload` 是已加密的命令 JSON）→ 服务端；服务端事件 → `self_hosted_inbox` → 应用；游标 `self_hosted_cursors(pulled/applied/acknowledged_sequence)`，**序号是十进制字符串**。
- 文件/文件夹/资源（`file/folder/asset` 域）的变更不是触发器写入，而是文件监听/编辑器代码调用 `enqueueFileSnapshot/enqueueAssetSnapshot/enqueueFolderSnapshot`（`outbox.ts:53-148`）；`canvas` 由 `enqueueCanvasSnapshot`（`outbox.ts:202`）。
- 迁移每次启动**先 drop 再重建 5 组业务触发器**（`self-hosted-sync.ts:454-467`），并 drop 旧触发器/索引（`:369,384,437-440`）。

**bm25.db 表**（`src/lib/bm25-disk.ts:13-52`）：`workspaces(id pk, name unique, generation, revision)`、`sources(id, workspace→workspaces cascade, name, signature, chunk_count, term_count, unique(workspace,name))`、`chunks(id, source→sources cascade, ordinal, length, unique(source,ordinal))`、`bodies(chunk pk→chunks cascade, content)`、`postings(workspace, term, chunk→chunks cascade, frequency, pk(workspace,term,chunk)) WITHOUT ROWID`（`schema-summary.md` 未体现 `WITHOUT ROWID`，以 `schema.sql` 为准）、索引 `postings_by_chunk`、触发器 `reset_workspace`（`AFTER UPDATE OF generation`）、视图 `source_removal` + `INSTEAD OF INSERT` 触发器 `remove_sources`（带 `RAISE(ABORT, 'BM25_SOURCE_CHANGED')` 的乐观并发控制）。Rust 侧另用 **TEMP 表** `temp.bm25_defs`/`temp.bm25_occurrences` + `json_each` 批量展开（`bm25_index.rs:99-141`）。

### B1.3 鸿蒙侧"需要什么"：SQL 方言/能力清单

（以下均来自代码，行号取各类首例；"命中数"来自本次扫描，会含少量文案误报，仅作量级参考）

| 能力 | 用法证据 | 最低 SQLite 版本（SQLite 官方发行说明的通用知识，**未在本项目核验**） |
|---|---|---|
| **JSON1**：`json_each`(116)、`json_extract`(106)、`json_valid/json_type`(29)、`json_group_array`、`json_array/json_object`、`json_set`(6)、`json_remove/insert/patch`(4) | `index.ts:73-80`、`marks.ts:43-47`、`wiki.ts:26,58`、`chats.ts:398`；**触发器内也用**（`index.ts:70-83`） | 3.9 起可用；3.38 起默认内置 |
| **`INSERT ... ON CONFLICT(...) DO UPDATE`**（upsert，57 处）、`INSERT OR IGNORE/REPLACE`(28) | `blob.ts:83-88`、`vector_search.rs:106`、`activity.ts:100` | 3.24 |
| **`RETURNING`** | `bm25_index.rs:64-69,86-87`（`UPDATE ... RETURNING id`、`INSERT ... RETURNING id`） | 3.35 |
| **窗口函数** `count() over (partition by ...)`、`row_number() over` | `wiki.ts:369-371` | 3.25 |
| **CTE**（`with ... as`，含 UNION；未见 `with recursive`） | `tags.ts:111`、`chats.ts:421` | 3.8.3 |
| **部分索引**、**表达式索引** | `index.ts:47`（部分）、`wiki.ts:26`（表达式+部分，且依赖 `json_extract` 为确定性函数） | 3.8.0 / 3.9.0 |
| **`WITHOUT ROWID`** | `bm25-disk.ts:30-34` | 3.8.2 |
| **外键 + `ON DELETE CASCADE`**（需连接级 `PRAGMA foreign_keys=ON`） | `self_hosted_*`、`bm25-disk.ts:18-32` | — |
| **触发器**：`AFTER INSERT/UPDATE [OF col]/DELETE`、`BEFORE DELETE`、`WHEN`、**多语句体**、`INSTEAD OF INSERT ON <view>`、`RAISE(ABORT,…)` | `index.ts:69-93`、`tags.ts:76`、`bm25-disk.ts:36-52` | — |
| **视图**（仅 bm25.db） | `bm25-disk.ts:42-43` | — |
| **TEMP 表/索引**（Rust） | `bm25_index.rs:99-110` | — |
| **`VACUUM INTO`**（备份快照） | `backup_manager.rs:130` | 3.27 |
| `PRAGMA table_info(...)`、`PRAGMA quick_check`、`PRAGMA auto_vacuum=INCREMENTAL`、`PRAGMA incremental_vacuum` | §B1.1 | — |
| **内置标量函数**：`hex(randomblob(16))`、`julianday('now')`、`cast`、`coalesce/nullif`、`instr(lower(..),lower(..))`、`substr`、`rtrim/ltrim`、`glob`、`max(a,b)` 标量重载、`length`、`lower` | `knowledge.ts:98`、`index.ts:78`、`chats.ts:384-427`、`marks.ts:351`、`knowledge.ts:195-196` | — |
| **`lower()` 只处理 ASCII**（SQLite 默认，未编译 ICU 时）：`chats.ts` 的对话搜索依赖 `instr(lower(content), lower($1))`（`:384-427`），若鸿蒙系统 SQLite 带 ICU 或不带，非 ASCII 大小写搜索行为会不同 | 同上 | — |
| **二进制 BLOB 绑定与读取**（embedding） | `vector_search.rs` | — |
| **未使用**：FTS3/4/5、`sqlite-vec` 或任何 `load_extension`、`COLLATE`、`group_concat`、生成列、`STRICT`、`->`/`->>` 运算符（`git grep` 零命中） | — | — |

**占位符**：plugin-sql 约 1000 处使用 `$1..$N`（编号占位符），Rust 自写语句使用 `?`。鸿蒙侧的 SQL 垫片（如果自己实现 `plugin:sql|*`）必须同时支持两种，并保持 `lastInsertId`/`rowsAffected` 返回语义（TS 用 `lastInsertId` 约 45 处，例：`control-image.tsx:277`）。

### B1.4 迁移机制（"没有版本号"的具体含义）

- 启动入口 `initAllDatabases()`（`src/db/index.ts:192-201`）→ `initializeAllDatabases()`（`:142-189`）按固定顺序：chats → conversations → conversation_compactions → conversation_sync_state → image_analysis_cache → marks → notes → tags → vector → memories → canvases → activity → knowledge → wiki → self-hosted-sync，再初始化 Wiki 偏好、`bootstrapStructuredKnowledgeRegistry()`，最后写 `store.json` 的 `conversationSyncInitialized`（`:181-188`）。
- `getDb()` 里（`:19-96`）先同步完成 `marks`、`record_tag_metadata` 与 4 个触发器；注释说明"先于连接返回，因为之后 ALTER 会使 SQLx 缓存的 `select *` 元数据失效"（`:26-28`）。**鸿蒙 SQL 垫片若缓存预编译语句，需处理同类失效**。
- 补列模式（四种，均幂等）：`try { select col ... } catch { alter table add column }`（`index.ts:42-46`、`tags.ts:49-61`）；`pragma table_info` 判断后 ALTER（`index.ts:57-60`、`self-hosted-sync.ts:378-436`）；无条件 ALTER 并吞异常（`memories.ts:169-207`、`conversation-compactions.ts:36-48`）；并发窗口只吞 "duplicate column name"（`conversations.ts:90-99`）。
- **数据修复式迁移**每次启动都会再跑：`memories` 的 `update ... set kind=case ...`（`memories.ts:209-221`）、`delete from memories where status='superseded'`、`vector_documents` 的 `filename` 前缀补全、`self_hosted_tag_identities` 的 `insert or ignore ... select ... from tags`（`self-hosted-sync.ts:406-409`）。
- 触发器**按名字检测并按内容重建**：`index.ts:63-68` 读取 `sqlite_master.sql`，若旧版触发器含 `insert or ignore into record_tag_metadata` 则 `drop trigger record_tags_move` 后重建。意味着触发器**文本**是迁移的一部分。

### B1.5 与桌面版互通对 DB 的约束

- 同一份 `note.db` 可被桌面版/鸿蒙版交替打开（如通过备份还原）。**只要鸿蒙端运行同一份 TS 初始化代码、SQLite 满足 §B1.3，建库结果相同。**
- 备份还原 `.ngbackup`：恢复时只做头 16 字节 `SQLite format 3\0` + `PRAGMA quick_check` 校验（`backup_manager.rs:699-720`），不检查 schema 版本；还原后由 TS 初始化补齐。因此**桌面→鸿蒙还原一份比鸿蒙代码新的库**时，若新库含鸿蒙代码不认识的列/触发器，行为未知（未验证）。
- 嵌入式 `embedding` 列类型声明为 `blob not null`，但旧库可能是 `text`，SQLite 按行存储类；读取代码按 `type_info().name()=="BLOB"` 分支（`vector_search.rs:9-15`）。鸿蒙端的向量读写实现必须同样**按行判断存储类**。

---

## B2 文件布局

### B2.1 根目录与来源

- `app_data_dir()`：Tauri 默认 `<系统数据目录>/<identifier>`，identifier = `com.codexu.NoteGen`（`tauri.conf.json:5`）。`store.json` 与 `initial-setup.json` 在此（`backup_manager.rs:782-790`、`initial_setup.rs:215-232` 读 `data_dir.join("store.json")`）。TS 的 `BaseDirectory.AppData` 即此目录（`workspace.ts:77-79`）。
- `app_config_dir()`：`note.db`/`bm25.db` 经 plugin-sql 落在这里（§0-2）。
- 默认工作区 = `<appData>/article`（`workspace.ts:44-47,103`；`article_search.rs:150`；`backup_manager.rs:432`）。`store.json.workspacePath` 非空则用自定义**绝对路径**（可在应用外，如 iOS 书签目录、Android `content://`）。

### B2.2 一个典型数据目录（推导自代码，**未实机对照**）

```
<app_data_dir>/                              # com.codexu.NoteGen
├── store.json                               # plugin-store 主设置 (键清单见 §B2.5)
├── initial-setup.json                       # 首次引导状态 (initial_setup.rs:10)
├── editor-windows.json / sponsored-model-usage.json / app-lock.json / browser.json
│   chat-schedule-preferences.json / self-hosted-sync-ui.json / print-export.json
│   desktop-screenshot.json / agent_debug_logs.json                       # 其他 plugin-store 文件
├── sync_config.json  sync_logs.json  sync_timing_logs.json
│   sync_file_proofs.json  sync_remote_content_cache.json
│   workspace_path_moves.json  github_path_moves.json                     # 同步附属状态 (设备本地)
│   cloud_folder_file_tree_cache.json  onedrive_pending_uploads.json  onedrive_data_sync_recovery.json
├── note.db  note.db-wal  note.db-shm        # 仅当 config 目录 == data 目录时; 见 §0-2
├── .note.db.restore-pending                 # 还原待生效的 DB (backup_manager.rs:25,722-760)
├── article/                                 # 默认工作区根
│   ├── <笔记>.md  <文件夹>/…                # 普通 Markdown, 无强制 frontmatter
│   ├── <各笔记所在目录>/assets/…            # 笔记图片 (assetsPath, 默认 'assets', 相对每个笔记目录)
│   ├── Wiki/…                               # 生成的 Wiki (保留根, WIKI_ROOT_FOLDER)
│   ├── skills/<id>/SKILL.md                 # 工作区级技能 (skills.rs:151)
│   └── .notegen/                            # 本地专用, 同步/备份排除
├── image/  screenshot/  recordings/  link-assets/  conversation-assets/
│   record-inline-assets/<markId>/<uuid>.<ext>   # "记录"附件, 始终在 AppData 下 (见 §B2.4)
├── skills/<id>/…                            # 全局技能 (skills.rs:148)
├── plugins/  plugins.json  plugin-data.json # 插件 (备份显式跳过, backup_manager.rs:78-85)
├── workspaces/self-hosted/<uuid | 名称--hash>/…       # 托管的自托管库根 (managed-workspace.ts:14-16)
├── restored-workspaces/<ts>[-<uuid>] | self-hosted-<ts>-<uuid>[/<n>]/…   # 还原/切换产生的工作区副本
├── self-hosted-switch-backups/<ts>-<uuid>/{manifest.json, personal-data.json, files/<n>/…}
├── self-hosted-secrets.json  .self-hosted-secrets.json.tmp   # 旧版明文凭据, 迁移到系统凭据库后删除 (self_hosted_security.rs:126,194)
├── .notegen-sync-credentials/               # Apple 平台专用私有凭据目录, 禁止被备份/导入/当工作区 (backup.rs:12,24-31)
└── temp_import/  temp_import.zip            # 旧版导入临时物 (backup.rs)
```

用户指定的备份目录里：`NoteGen-backup-<毫秒>.ngbackup`（及 `.NoteGen-backup-….ngbackup.tmp`），`backup_manager.rs:409-411`。

### B2.3 工作区内容（笔记）

- **笔记 = 磁盘上的普通 `.md` 文件**，目录树即文件夹；没有数据库里的笔记正文（`notes` 表是旧物）。
- **frontmatter**：普通笔记**不要求也不写** frontmatter。三类例外：
  1. Wiki 生成页/索引页（`Wiki/` 下）：YAML 头 `---\nnotegen-wiki-origin: "<id>"\nnotegen-wiki-data: {JSON envelope}\n[notegen-wiki-source-date: [...]]\n---\n\n<body>\n`，envelope 用 zod 严格校验（`schema: 2`、`kind: page|index`、`marker`、`generatedBodyHash` …），正文分区用 HTML 注释 `<!-- notegen-wiki:<token>:<section>:start|end -->`（`src/lib/wiki/file-format.ts:105-124,147-151,172-174`）。
  2. 技能 `SKILL.md`（YAML frontmatter：name/description/license/compatibility/metadata/allowed-tools/version/author/model/userInvocable，`src/lib/skills/parser.ts:119-167`；Rust `skills.rs:1142-1181`）。
  3. 用户自己写的 frontmatter（编辑器保留其它 YAML 字段，`file-format.ts:570` 注释）。
- **编码**：UTF-8；读取时去掉 UTF-8 BOM（`self-hosted-sync/files.ts:109` 注释；`wiki/file-format.ts:154` `.replace(/^\uFEFF/,'')`）。同步对非文本扩展名走字节通路，文本判定见 `src/lib/sync/file-content.ts:15-39`。
- **路径规范**：同步用 `/` 分隔、NFC 规范化（`path.ts:39-47`、`self_hosted_files.rs:870-889`）；**可移植文件名规则**（`validate_portable_name`，`self_hosted_files.rs:890-910`）：拒绝 Windows 保留名 `CON/PRN/AUX/NUL/COM1-9/LPT1-9`、结尾 `.`/空格、控制字符与 `<>:"/\|?*`。
- **本地冲突副本**：`<stem>.conflict-<uuid><ext>`（`editor-text-save.ts:41-48`；文件名超 255 字节则 `notegen-conflict-<uuid>.md`）。
- **临时文件**：`.<name>.notegen-sync-<uuid>.tmp`（`self_hosted_files.rs:107-111`）、`.notegen-write-<uuid>.tmp`、`.notegen-probe-<uuid>.tmp`（`cloud_folder_sync.rs:359,444`）；同步排除规则 `*.tmp *.bak *.swp *.lock Thumbs.db .DS_Store .notegen/`（`sync-exclusions.ts:11-20`）。

### B2.4 附件/图片目录（相对 `AppData`，不随自定义工作区移动）

| 目录 | 内容 | 证据 |
|---|---|---|
| `image/` | 记录的图片 | `record-assets.ts:46-48`（`image/${fileName}`） |
| `screenshot/` | 截图记录 | `control-scan.tsx:44,306,386-392`；`record-assets.ts:42-45` |
| `recordings/` | 录音 | `control-recording.tsx:127` |
| `link-assets/<id>/<file>` | 链接记录的抓取资源 | `record-assets.ts:61-64`（正则 `link-assets/[a-zA-Z0-9_-]+/[a-zA-Z0-9._-]+`） |
| `record-inline-assets/<markId>/<uuidv4>.<ext>` | 记录正文内嵌图片，路径严格匹配正则 | `record-inline-images.ts:3-10` |
| `conversation-assets/<sha256hex>.<ext>` | 聊天附件，文件名即内容 SHA-256 | `conversation-assets.ts:1-10` |
| 工作区内 `<笔记目录>/<assetsPath>/…` | 笔记内图片，`assetsPath` 默认 `assets`，可嵌套/相对 | `writing-assets-path.ts:1-41` |

自托管"个人资产"白名单正是这 6 个根目录（`switch-backup.ts:63`）。

### B2.5 `store.json` 与其它 plugin-store 文件

- 形式：tauri-plugin-store 2.x 的单层 JSON 对象，`键 → 任意 JSON`（`store.rs` `cache: HashMap<String, JsonValue>`，`save()` = `fs::write` 整体序列化）。Rust 侧也直接读写（`backup_manager.rs:575-597,782-790`、`initial_setup.rs`）。
- **实际键清单、归属与出现位置：`docs/audit/store-keys.md`（脚本生成：20 个 store 文件，293 个不同键，1350 处调用）**。人工复核注意：脚本的键归属是启发式（同文件内 `Store.load` 的文件名集合），`config/entries/defaults/state/history/credential` 等泛名键是误报或来自非 `store.json` 的局部对象。
- 按语义分类（人工归纳，键名均取自扫描结果）：
  - **设备本地、不应同步、含状态/路径**：`workspacePath`、`workspaceHistory`、`workspaceSyncRepos`、`iosWorkspaceFolderAccess[History]`、`primaryBackupMethod`、`platformSwitchRecovery`、`managedBackup*`、`deviceId`、`selfHostedDeviceId`、`syncedFileShas`、`lastSyncTimes`、`lastRestoreTimes`、`autoDataSync*`（含按 `[provider, repo]` 拼接的作用域键）、`conversationSyncVersions:<…>`、`openTabs`、`activeFilePath`、各 `…Visible`/页面布局键。`preserve_device_local_settings` 在还原备份时会**保留当前设备的** `primaryBackupMethod platformSwitchRecovery managedBackup* deviceId developerMode developerPerformanceInfo assetsPath iosWorkspaceFolderAccess[History] workspaceHistory workspaceSyncRepos {github,gitee,gitlab,gitea}CustomSyncRepo`（`backup_manager.rs:615-634`）。
  - **含密钥（明文）**：`accessToken`、`giteeAccessToken`、`gitlabAccessToken`、`giteaConnection.token`、`githubImageAccessToken`、`s3SyncConfig/s3Config`（`secretAccessKey`）、`webdavSyncConfig`（`password`）、`oneDriveAuthTokens`、`aiModelList[].apiKey`、`webSearch.apiKey(s)`、各图床配置（`picgo smms lsky…ImageConfig`）。同步过滤规则：`sync-exclusions.ts:244-315`（字段名含 `accesstoken/password/secret/token…` 即视为敏感）。
  - **可同步的用户偏好**：外观/编辑器/记录/画布偏好、`aiModelList` 结构（不含密钥时）、`promptList`、`templateList`、快捷键等，经 `.data/settings.json`（文件型）或 `setting` 对象（自托管，且官方服务器只允许一个封闭白名单 `official-settings.ts:16-34`）。
- 其它 store 文件用途（来自 §B2.2 清单所在源文件）：`sync_config.json`（`SyncConfig{autoSync,autoPushOnSave,autoPullOnOpen,conflictPolicy}`，`sync-manager.ts:42-55,108-135`）、`sync_file_proofs.json`（`file-sync-proof.ts:45`）、`sync_remote_content_cache.json`、`workspace_path_moves.json`/`github_path_moves.json`（路径移动日志，`workspace-path-moves.ts:86,98`）、`sponsored-model-usage.json`（官方额度）、`app-lock.json`（应用锁）等。

### B2.6 `.ngbackup` 格式（互通对象）

ZIP（Deflate）：根上 `manifest.json`（`{format:"notegen-backup", version:1, createdAt, appVersion, reason, workspaceIncluded, workspaceWasCustom}`，驼峰）、`plugin-user-data.json`、`app-data/…`（app_data_dir 镜像，跳过 `note.db*`、`temp_import*`、`initial-setup.json`、`.note.db.restore-*`、插件本地态、BM25 缓存、`.notegen-sync-credentials`、`self-hosted-secrets.json`；`note.db` 用 `VACUUM INTO` 快照单独放回 `app-data/note.db`）、`workspace/…`（仅自定义工作区，排除 `.notegen`）。`backup_manager.rs:18-25,94-114,207-262,381-460`。还原流程见 §B5。另有旧版 `export_app_data/import_app_data*`（`backup.rs`），直接 zip 整个 app_data_dir，不带 manifest。

---

## B3 同步协议

### B3.0 总览

- 同步平台枚举：`local | github | gitee | gitlab | gitea | s3 | webdav | cloudFolder | selfHosted`（`src/types/sync.ts:1-14`），当前选择存 `store.json.primaryBackupMethod`。
- **两条平面**：
  - **文件型后端**（github/gitee/gitlab/gitea/s3/webdav/cloudFolder）：(a) 工作区文件**逐文件 1:1 镜像**到远端；(b) 应用数据（记录/标签/画布/会话/设置/记忆/RAG）导出成 `.data/*` JSON 同样上传。远端没有服务端逻辑，**同步元数据全部在本地 store**，各设备靠"本地记录的上次远端版本号"比对。
  - **selfHosted**：独立的 HTTP+WebSocket 协议、客户端加密、事务性发件箱/收件箱，对象化（note/folder/asset/canvas/tag/mark/conversation/message/memory/setting + Yjs 文档）。
- 共同点：**版本比较不是同一个哈希**。本地内容哈希 = SHA-256 十六进制（`auto-sync.ts:129-134`）；远端版本 = 各提供方自己的（Git blob SHA / S3·WebDAV ETag / 云盘 etag），本地记录在 `store.json.syncedFileShas[key]`，`key = JSON.stringify([workspaceKey, provider, repo, path])`（`sync-context.ts:38-46`，`workspaceKey = 规范化的 workspacePath 或 "__default__"`；默认工作区还兼容旧的"仅 path"键，`auto-sync.ts:76-88`）。
- 排除：`*.tmp *.bak *.swp *.lock Thumbs.db .DS_Store .notegen/`，以及 `bm25.db*`（`sync-exclusions.ts:11-31`）。

### B3.1 文件型后端（逐个）

> 通用入口：`src/lib/sync/sync-manager.ts`（推/拉调度，`SyncConfig.conflictPolicy: 'ask'|'local'|'remote'`，`:42-55`）、`auto-sync.ts`（比对，`compareFileVersions` `:313-`，S3/WebDAV 各有专用比对 `:1106,1191`）、`sync-push-queue.ts`（推送队列）、`remote-library.ts`（对 `.data/*` 与资产的统一读写分发）、`conflict-resolution.ts`。

**冲突策略（文件型，已读部分）**：先比"本地记录的远端版本" vs "当前远端版本"，不一致 → 判定远端更新 → 拉取（`auto-sync.ts:332-346`）；一致则不动；若无本地记录则记录远端版本（`:347-353`）；其后才比修改时间（`:395-`）。冲突时由 `conflictPolicy` 决定询问/保本地/保远端；编辑器未保存内容与磁盘不一致时落 `.conflict-<uuid>` 副本（`editor-text-save.ts`）。S3/WebDAV 的写使用 `If-Match`/`If-None-Match: *` 条件请求并有"能否重放"判定（`s3.ts:500-506,701`、`webdav.ts:579-582,776`）。`conflict-resolution.ts`、`guarded-workspace-upload.ts`、`remote-mutation-recovery.ts` 的细节**未深读**。

| 后端 | 入口 | 远端布局 | 版本/元数据 | 认证 |
|---|---|---|---|---|
| **GitHub** | `src/lib/sync/github.ts`（REST `https://api.github.com/repos/{user}/{repo}/contents/{path}`；读取走 `git/blobs/{sha}`；历史走 `commits?path=`，`:237,253,359`） | 仓库根 = 工作区根（相对路径原样）。仓库名：**默认工作区**用 `note-gen-sync`（`github.types.ts` `RepoNames.sync`；图床 `note-gen-image-sync`）；**自定义工作区必须显式配置仓库**，否则报错（`repo-utils.ts:50-63`）。应用数据 `.data/*` **始终**放在"默认工作区的仓库"（`repo-utils.ts:67-72` `getDataSyncRepoName`）。 | 每文件远端版本 = Git blob `sha`；PUT 带 `sha`、`branch`（默认分支经 `githubMutationBranch` 解析，空仓库特殊处理 `:78-100`）；有"写后核对/重放"（`reconcileGithubMutation`） | `Authorization: Bearer <accessToken>`，`X-GitHub-Api-Version: 2022-11-28`（`:139-141`）；用户名 `githubUsername` |
| **Gitee** | `gitee.ts`（`https://gitee.com/api/v5/repos/{user}/{repo}/…`，token 放请求体 `access_token` 与 `Authorization: Bearer`，`:212,245,328`） | 同上，默认分支 `master` 兜底（`:325-326`） | blob `sha` | `giteeAccessToken` |
| **GitLab** | `gitlab.ts`（`…/projects/{id}/repository/files/…`，项目 ID 缓存键 `gitlab_{repo}_project_id`；官方/自建由 `gitlabInstanceType`/`gitlabCustomUrl` 决定，`:56-59`） | 同上，默认分支 `main` 兜底（`:46`）；分支可由 `gitlabBranch` 配置（`auto-sync.ts:58-65`）；目录不存在时先传 `.gitkeep`（`mark.ts:488-497`） | 文件 SHA | 头 `PRIVATE-TOKEN`（`:91`） |
| **Gitea** | `gitea.ts`、`gitea-connection.ts`（`{endpoint}/api/v1`，头 `Authorization: token <token>`，`:38,53`） | 同上；多连接用 `repositoryScope` 区分（`workspace-repos.ts:30-50`） | blob `sha` | `giteaConnection`（含 token） |
| **S3 类** | `s3.ts`（手写 SigV4：`AWS4-HMAC-SHA256`，`:62,107-118,159-197`）；虚拟主机式/路径式自适应，R2 强制路径式（`:211-257`）；`ListObjectsV2`（`list-type=2`，`:740,1041`） | 键 = `{pathPrefix}/{相对路径}`（`:218-220`）；`.data/*` 也在同一前缀下 | `ETag` 作版本；写支持 `If-Match`、`If-None-Match:*`；路径移动用自定义头 `x-amz-meta-notegen-path-move`（`:1130,1195`） | `S3Config{accessKeyId,secretAccessKey,region,bucket,endpoint,pathPrefix,customDomain?}`（`types/sync.ts:16-24`） |
| **WebDAV** | `webdav.ts`（`PROPFIND Depth:0/1`、`MKCOL`、`PUT/GET/DELETE`；Rust 依赖 `reqwest_dav =0.2.1`，TS 侧自行用 `plugin-http`） | `{pathPrefix}/{相对路径}`，先逐级 `MKCOL`（`:434-490`），NAS 挂载点 MKCOL 报错时容忍（`:385`） | `ETag`；`If-Match` 条件写 | `Authorization: Basic`（`buildAuthHeader`）；`WebDAVConfig{url,username,password,pathPrefix}` |
| **cloudFolder / folder** | `cloud-folder.ts` → Rust `cloud_folder_sync.rs`（桌面/iOS 直接读写本地目录；iOS 用安全作用域书签 `bookmarkBase64`；Android 走 SAF `content://`，`android_cloud_folder.rs`） | **应用数据与"工作区同步"分离**：`.data/*` 等同步键放在 `<root>/.notegen/sync-v1/<key>`（`cloud_folder_sync.rs:112`、`cloud-folder.ts:67-70`），目录探针写 `provider.json = {"format":"notegen-cloud-folder-sync","version":1}`（`cloud_folder_sync.rs:435-442`）。**工作区本身可直接迁入该云目录**（`migrate_workspace_to_cloud_folder`，`:546-`）。 | etag = 文件内容 SHA-256 十六进制，modifiedAt = 文件 mtime 毫秒（`cloud_folder_sync.rs:77-84,192-194,426-432`）；写入 = 临时文件+rename（Windows 先删再改名，`:355-382`） | 无（系统文件权限）；路径含符号链接一律拒绝（`:90-105,149-171`） |
| **OneDrive**（`provider:'oneDrive'` 的云盘） | `onedrive.ts`（Microsoft Graph `https://graph.microsoft.com/v1.0`，`/me/drive/special/approot:/{key}:/content`，`:15,692`；`createUploadSession` 大文件；OAuth `login.microsoftonline.com/common/oauth2/v2.0`，scope `offline_access Files.ReadWrite`，`:16-20`）。`.data/*` 同样映射到 `.notegen/sync-v1/…`（`cloud-folder.ts:69-70`） | approot 下 | etag；`If-Match` 条件写（`:341` 注释：绝不用 cTag/itemId 冒充） | 令牌存 `store.json.oneDriveAuthTokens`（Rust 端 `microsoft_oauth.rs`） |

**`.data/*` 远端文件格式（文件型后端共用，均相对远端根；云盘前缀 `.notegen/sync-v1/`）**

| 路径 | 内容 | 证据 |
|---|---|---|
| `.data/meta.json` | `{schemaVersion:3, updatedAt(ISO), updatedAtMs, deviceId, provider, domains:['records','settings','conversations'], lastUploadedDomains, domainStates:{<domain>:{updatedAt,updatedAtMs,deviceId}}, files:{records:[…],settings:[…],conversations:[…],meta}, appVersion}`，`JSON.stringify(..., null, 2)` | `auto-data-sync-queue.ts:1923-1940` |
| `.data/tags.json` | `JSON.stringify(Tag[])` | `stores/tag.ts:104-` |
| `.data/marks.json` | `JSON.stringify(Mark[])`；Mark 含 `tagIds`、`tagUpdatedAt`、`sourceId`（`db/marks.ts:19-32`） | `stores/mark.ts:439-449` |
| `.data/settings.json` | 过滤后的 `store.json` 全部条目，`JSON.stringify(...,null,2)` | `stores/settingsSync.ts:95-110` |
| `.data/memories.json` | `{schemaVersion:1, memories:[…], policy:{useMemories,generateMemories,excludeExternalContext,generationStartedAt,updatedAt}}`，严格校验字段（`kind/scopeType/applyMode/status/origin/confidence 0..1/sensitivity…`） | `auto-data-sync-queue.ts:2502-2560` |
| `.data/canvases/index.json` + `.data/canvases/items/{id}.json` | 索引 `{format:"notegen-canvases-index", version:1, updatedAt, canvases:[{id,title,canvasType,schemaVersion,createdAt,updatedAt,pinnedAt,deletedAt,path}], purged:[{id,purgedAt}]}`；旧版单文件 `.data/canvases.json` 仅兼容读 | `canvas-sync.ts:14-48` |
| `.data/conversations/index.json` + `.data/conversations/items/{syncId}.json` | 索引 `{format:"notegen-conversations-index", version:1, updatedAt, conversations:[…], deleted:[tombstone…]}`；条目 `{format:"notegen-conversation", version:1, syncId, syncUpdatedAt, title, createdAt, updatedAt, isPinned, messages:[…], messageTombstones, compaction, archive 字段}`；消息字段见 `ConversationSyncMessage`；旧版 `.data/chats.json` 仅兼容读；资源在 `.data/assets/conversations/…` | `conversation-sync.ts:32-122` |
| `.data/assets/records/<本地相对路径>` | 记录附件（`image/…`、`screenshot/…`、`recordings/…`、`link-assets/…`、`record-inline-assets/…`），按字节上传 | `record-assets.ts:22-24,68-70` |
| `.data/rag/manifest.json` + `.data/rag/pages/{article|record|canvas}-{00001}.json` | 手动发布的知识库快照；manifest `{schemaVersion:2, appVersion, generatedAt, embeddingModel, embeddingDimension, chunkSize, chunkOverlap, documentCount, vectorCount, pages[], sources[]}`；页内是 `VectorDocumentSnapshot[]`（JSON 文本 embedding），每页 ≤ 750 KiB | `rag-sync.ts:19-22,166-209` |

增量算法（文件型）：`auto-data-sync-queue.ts` 按域（`records/settings/conversations`）排队，防抖默认 1 s，远端 meta 轮询间隔 `[10s,30s,60s,5min]`（`:101-103`）；上传前读远端 `meta.json` 判断远端是否更新（`upload/pull/merge` 三种决策，`:21-30`）；"远端记录为空而本地有记录"时**拒绝自动拉取**以防抹数据（`:158-159` `AUTO_DATA_SYNC_REMOTE_RECORD_ERASE_MESSAGE`）；每个域最多保留 5 个本地快照（`:160`）。记忆按 `id` 逐条取 `updatedAt` 较大者合并（`:2596-2611`）。会话按 `syncId`/`syncUpdatedAt` 版本合并并带墓碑。

### B3.2 selfHosted 协议

**入口**：`src/lib/self-hosted-sync/`（`client.ts` HTTP；`runtime.ts` 调度 3520 行；`outbox.ts` 发件；`conflicts.ts`；`collaboration.ts`/`markdown-collaboration.ts`/`canvas-collaboration.ts` Yjs 协作；`profile.ts` 登录与凭据；`workspaces.ts` 库管理；`blob.ts` 资产；`switch-*.ts` 与文件型后端互切）；Rust：`self_hosted_crypto.rs`、`self_hosted_files.rs`、`self_hosted_security.rs`。

**与 OpenAPI 的关系**：`generated/openapi.ts` 为占位（`export type paths = Record<string, never>`，注释称由 `pnpm sync:self-hosted-schema` 在协议冻结时从服务端 `/openapi.json` 生成）。**运行时代码不依赖它**，线协议以手写门面 `protocol.ts`（`SELF_HOSTED_PROTOCOL_VERSION = 1`）+ `client.ts` 为准。**服务端实现与完整 OpenAPI 不在本仓库 → 未验证。**

**传输与认证**：
- 基址 = 用户配置的服务器 URL（`https` 必须，除非 `insecure_http`），官方实例 `https://sync.notegen.top`，对其 WebSocket 只接受 `wss://sync.notegen.top`（`service-source.ts:1-17`；`runtime.ts:697-702`）。
- 请求头 `authorization: Bearer <accessToken>`；JSON；错误体 `ApiErrorBody{code,message,requestId,retryable,details?}`（`protocol.ts:186-192`）；响应头 `x-request-id`、`retry-after`（`client.ts:556-572`）。
- 登录：`POST /v1/auth/login`（`{login,password,totpCode?,deviceId,deviceName,platform,encryptionPublicKey?}`，返回 `ClientSession{accountId,deviceId,accessToken,refreshToken,accessTokenExpiresIn}`）；`POST /v1/auth/refresh`（`{refreshToken, deviceId, refreshRequestId}`，`refreshRequestId` 用于幂等重放）；设备授权码流 `POST /v1/device-authorizations`、`/token`、`/cancel`；`GET /v1/capabilities`（`ServerCapabilities{service:'note-gen-server', instanceId, syncEpoch, protocol:{minimum,maximum}, features,…}`）；`GET /v1/account`；健康检查 `GET /health/ready`。
- 设备身份：首次生成 X25519 密钥对（`self_hosted_generate_device_key_pair`），私钥/公钥/deviceId 存系统凭据库键 `device.identity.private-key/public-key/id`（`profile.ts:855-870`）。

**同步对象与端点**（`client.ts:215-526`）：
- 工作区：`GET/POST /v1/workspaces`，`POST /v1/workspaces/default`（"个人数据" account-data 工作区），`PATCH/DELETE /v1/workspaces/{id}`，`GET /v1/workspaces/{id}/keys|members|invitations`，邀请/成员管理若干。`workspace_type ∈ {'account-data','library'}`（`protocol.ts:3`）。
- 同步会话与增量：`GET /v1/workspaces/{id}/sync/session?cursor=…&protocolVersion=…`（返回 `SyncSession`：`cursor.state ∈ valid|ahead|expired`、`bootstrap.required` 及原因 `cursor_ahead|cursor_expired|device_uninitialized|lag_too_large`、`limits{maxCommandsPerBatch,maxEventsPerPage,maxBootstrapObjectsPerPage,maxDocumentUpdatesPerPage,maxObjectBytes}`、`keyVersions`、`syncEpoch`、`websocketUrl`）；`GET …/sync/events?cursor=…`（`SyncEventsPage`）；`POST …/sync/commands`（`{commands, expectedSyncEpoch}`，结果 `SyncCommandResult{status: applied|conflict|rejected, duplicate, sequence, revision, documentSequence, conflictId, code, retryable}`）；`POST …/sync/ack`（`{through, expectedSyncEpoch}`）；`GET …/sync/bootstrap`（分页对象快照，`DELETE …/sync/bootstrap/{snapshotId}` 释放）；`GET …/sync/objects/{id}/versions|current`；`GET …/documents/{documentId}/updates`。
- Blob：`POST …/blobs/uploads`（`{blobId, expectedSize, ciphertextHash, expectedSyncEpoch}`；`alreadyExists` 则免传）→ `PUT …/uploads/{uploadId}/parts/{n}`（分片，`partBytes` 由服务端给）→ `POST …/uploads/{uploadId}/complete`；下载 `GET …/blobs/{blobId}`（客户端校验 `SHA-256(ciphertext)==blobId`，`blob.ts:140-148`）。**`blobId == ciphertextHash`（内容寻址）**。
- 命令类型（`outbox`/`switch-document`/`conflicts`）：`upsert-object`、`delete-object`、`initialize-document`、`append-update`、`commit-checkpoint`、`create-conflict`、`resolve-conflict`。`upsert-object` 字段：`commandId(uuid) objectId kind parentObjectId nameCiphertext nameBlindIndex baseRevision blobRefs[] keyVersion ciphertext ciphertextHash`（`outbox.ts:612-626`）；`delete-object` 另带 `expectedDocumentSequence conflictId conflictCiphertext conflictCiphertextHash`（`:508-525`）。乐观并发：`baseRevision`。
- 对象 kind：`note | folder | asset | canvas | tag | mark | conversation | message | memory | setting | yjs-checkpoint | yjs-update`（`protocol.ts:11-14`）。库（library）里的 `note/folder/asset` 对应工作区文件；账户数据空间里的 `tag/mark/conversation/message/memory/canvas/setting` 对应本地 DB 行（`outbox.ts:274-281` `STRUCTURED_DOMAINS`）。
- 实时：`WebSocket(websocketUrl)`，首包 `{type:'authenticate', accessToken, workspaceIds[], expectedSyncEpoch}`；服务端回 `authenticated`、`workspace.changed`、`workspace.members-changed`、`workspace.metadata-changed`、`workspace.access-revoked`；客户端发 `{type:'document.subscribe', workspaceId, documentId}`，presence 消息（`runtime.ts:703-749`）。断线重连退避 1 s 起（`#socketRetryDelay`）。**WebSocket 仅作唤醒**，数据仍走 HTTP。
- `syncEpoch`：服务端纪元；不匹配 → `SELF_HOSTED_SYNC_EPOCH_REVIEW_REQUIRED`（`runtime.ts:680`）。

**元数据/版本**：`revision`（服务端对象版本，字符串）、`sequence`（工作区全局递增，十进制字符串）、`documentSequence`（Yjs 文档内递增）、`keyVersion`；本地映射表 `self_hosted_object_mappings(object_id, kind, local_identity, relative_path, path_casefold, content_hash, blob_refs, deleted_at)` 与 `self_hosted_revisions`、`self_hosted_remote_objects`；`path_casefold` 上有唯一部分索引防止大小写冲突路径（`self-hosted-sync.ts:70-73`）。

**增量算法**：`syncSession` → 若 `bootstrap.required` 则分页拉全量快照（含 Yjs checkpoint+updates）→ 否则 `events(cursor)` 分页拉 → 入 `self_hosted_inbox`（`unique(workspace_id, sequence)`）→ 应用到本地（文件写入走 `self_hosted_atomic_write` 等带日志的 Rust 命令）→ `ack(appliedThrough)`；上行：本地触发器/文件事件 → `self_hosted_local_changes` → 批（≤`maxCommandsPerBatch`）冻结为 `self_hosted_outbox` 命令（`outbox.ts:480-660`）→ `POST commands`。失败按 `attempt_count/next_attempt_at/last_error_code` 退避重试（表字段）。

**冲突策略**：服务端返回 `status:'conflict'` + `conflictId`；客户端把本地/远端/基础快照存 `self_hosted_conflicts(local_snapshot, remote_snapshot, base_snapshot, local_copy_path, state)`，必要时把本地版本另存为本地副本文件，由 UI 解决后发 `resolve-conflict`（`conflicts.ts`、`runtime.ts:1417-1450`）。笔记正文走 **Yjs CRDT**（`yjs 13.6.31` 固定版本，`package.json`），根结构：笔记 `markdown`(Text)、`markdown-v2`(Map<Text>)、`markdown-v3`(Text)、`markdown-v3-meta`(Map)；画布 `nodes/edges/metadata`(Map)（`switch-document.ts:38-50`）；更新/检查点载荷为 `{format:'yjs-v1', update: <Base64URL(Y.encodeStateAsUpdate)>}`（`switch-document.ts:32-36`、`collaboration.ts:375`）。**Yjs 更新的二进制格式必须与桌面端 yjs 版本一致**。

**加密（`self_hosted_crypto.rs`，全部可复核）**：
- 算法 **XChaCha20-Poly1305**（`chacha20poly1305 0.10`），密钥 32 字节、nonce 24 字节随机（`:13-14,231-247`）。
- 编码一律 **Base64URL 无填充**（`URL_SAFE_NO_PAD`，`:2,275-288`）。
- `self_hosted_encrypt` 输出 `EncryptedPayload{nonce, ciphertext, ciphertextHash, packedCiphertext, packedCiphertextHash}`（驼峰）：`ciphertext = AEAD(plaintext, aad)`（**密文末尾含 16 字节 Poly1305 标签**）；`ciphertextHash = b64url(SHA-256(ciphertext))`；**packed = nonce(24B) ‖ ciphertext**；`packedCiphertextHash = b64url(SHA-256(packed))`。
- 明文：对象载荷 = `JSON.stringify(payload)` 的 UTF-8（`crypto.ts:21-27`，`self_hosted_encrypt` 取 `plaintext.as_bytes()`）；资产/二进制 = 原字节（`self_hosted_encrypt_bytes` 接收 Base64URL 的字节）。
- **AAD（逐字节必须一致）**：
  - 对象：`notegen:sync:v1:{workspaceId}:{objectId}:{kind}`（`crypto.ts:14`）。
  - 资产/blob：`notegen:blob:v1:{workspaceId}:{relativePath}`（`blob.ts:194`）；**重命名后仍用加密时记录的 `associatedData`**（载荷里的 `associatedData` 字段，`blob.ts:150-155` 注释），解密前强制前缀校验 `notegen:blob:v1:{workspaceId}:`。
  - 工作区名称：固定字符串 `workspace-name:v1`（`profile.ts:219-221`、`workspaces.ts:51,67`）；`nameCiphertext` 的线格式是 **`JSON.stringify(EncryptedPayload)`**（含 nonce/ciphertext/hash 等全部字段，`profile.ts:219-223`）。
  - 密钥包装（未使用，见下）：AAD 由调用方给定。
- 命令/事件里的 `ciphertext` 字段 = **packedCiphertext**，`ciphertextHash` = **packedCiphertextHash**（`outbox.ts:624-625`）；Blob 的 `blobId` = `packedCiphertextHash`（`blob.ts:57-60,73`）。
- 密钥：`managed` 模式（当前 TS 唯一使用的模式）——客户端 `self_hosted_generate_workspace_key`（32 随机字节，Base64URL）→ 随创建请求 `managedKey` **明文**上传（`client.ts:218-231`）→ 其它设备 `GET /v1/workspaces/{id}/keys` 取 `envelopes[type=='managed'].wrappedKey`，**直接作为密钥使用**（`profile.ts:229-234`、`workspaces.ts:670-676`）。密钥本地存系统凭据库，键 `workspace.{workspaceId}.key.{keyVersion}`（`profile.ts:596-598`），并在 `self_hosted_workspace_keys` 里记录该键名（不是密钥本身）。
- **Rust 已实现但 TS 暂无调用点**：`self_hosted_derive_argon2id_key`（Argon2id v0x13，`memory_kib/iterations/parallelism` 由调用方给，盐 ≥16 字节，输出 32 字节，`self_hosted_crypto.rs:157-179`）；`self_hosted_wrap_workspace_key / unwrap`（X25519 ECDH + HKDF-SHA256，salt = `notegen-workspace-key-v1`，info = AAD，再 XChaCha20-Poly1305 包装，`:181-229,260-266`）。服务端 `envelopes.type` 另有 `passphrase|recovery|device`（`client.ts:255`），**这些模式的线格式细节未在客户端体现 → 未验证**。
- 其它哈希：`self_hosted_sha256(value)` = b64url(SHA-256(**字符串的 UTF-8 字节**))（`:152-154`，注意不是对 Base64 解码后的字节）；文件内容哈希 `expected_hash` = b64url(SHA-256(字节))（`self_hosted_files.rs:97-98`）。
- **对象 ID 规则（必须逐字节一致，否则跨端对不上同一对象）**：`UUIDv5(namespace = workspaceId(UUID), name = normalizedPath.as_bytes())`（`self_hosted_import_object_id`，`self_hosted_files.rs:38-45`）；结构化对象 `name = NFC("{domain}/{localKey}")`，若它恰好是合法可移植相对路径则用规范化结果，否则用原串（`:48-64`，注释"保留原始导入器产生的 UUID"）；域白名单 `tag|mark|conversation|message|memory|canvas|setting`。`marks` 的 `localKey` 优先 `sourceId`，否则 `String(id)`。
- **路径规范化**（`validate_relative_path`）：NFC → `\`→`/` → 逐段不得为 `..`/`.`/空/绝对 → 可移植名校验；大小写折叠键 = `normalized.to_lowercase()`（`:24-31`；**Rust `to_lowercase` 是完整 Unicode 小写，不等同于 JS `toLowerCase` 的所有边角**，对照需测）。

**凭据存储（设备本地）**：`self_hosted_secure_set/get/delete`，键命名空间 `self-hosted-sync.{key}`（键仅 `[A-Za-z0-9._-]`，≤128，`self_hosted_security.rs:104-110`）；Windows/Linux：`keyring`，service=`{identifier}.self-hosted-sync`，account=`shs.{b64url(SHA-256(namespacedKey))}`（`:188-190,241-244`）；Android：自有 Keystore 桥；Apple：`apple_sync_credentials.rs`；其它平台返回错误"no supported system sync credential store"（`:277-279` 等）。**鸿蒙需要等价的安全存储，且无该后端时整个自托管同步不可用。** 旧版明文 `self-hosted-secrets.json` 迁移规则：逐条复制并回读校验，写完成标记 `self-hosted-sync.legacy-migration-v1=complete`，再删明文（`:196-233`）。会话令牌键：`profile.{profileId}.access-token / refresh-token / refresh-request-id`（`:64-95`、`profile.ts:601-603`）。

**自托管写文件的 Rust 命令（鸿蒙需等价实现）**：`self_hosted_portable_path`、`self_hosted_move_source_path`、`self_hosted_import_object_id`、`self_hosted_structured_object_id`、`self_hosted_atomic_write`、`self_hosted_delete_file`、`self_hosted_create_directory`、`self_hosted_delete_directory`、`self_hosted_move_path`、`self_hosted_pending_file_journal`、`self_hosted_recover_file_journal`、`self_hosted_flush_switch_data`（`lib.rs:~330`）。

### B3.3 官方桌面版互通：**必须字节兼容清单**

| # | 对象 | 兼容要求 | 依据 |
|---|---|---|---|
| 1 | `note.db` 结构与触发器 | 表/列/类型/默认值/索引/触发器文本；时间戳毫秒；`tagIds` 为 JSON 整数数组；`sourceId`/`syncId` UUID 及 UUIDv5 命名空间（`50fe78e8-…`、`da62245d-…`）；embedding = f64 小端 BLOB | §B1 |
| 2 | 工作区 Markdown | UTF-8（读时去 BOM）、`/` 分隔、NFC 路径、可移植文件名规则；Wiki 页头 `notegen-wiki-origin/-data` 与注释标记；`.conflict-<uuid>` 命名 | §B2.3 |
| 3 | 附件目录名与命名规则 | `image/ screenshot/ recordings/ link-assets/<id>/ conversation-assets/<sha256>.<ext> record-inline-assets/<markId>/<uuid>.<ext>`；笔记内 `assetsPath` | §B2.4 |
| 4 | `.data/*` JSON | `meta.json schemaVersion:3`、`tags.json`、`marks.json`、`settings.json`、`memories.json (schemaVersion:1)`、`canvases/index.json + items`、`conversations/index.json + items`（`format`/`version` 常量值）、`assets/records|conversations`、`rag/manifest.json (schemaVersion:2)` 与分页 | §B3.1 |
| 5 | 云盘目录 | `.notegen/sync-v1/` 前缀；`provider.json {"format":"notegen-cloud-folder-sync","version":1}`；etag = 内容 SHA-256 十六进制 | `cloud_folder_sync.rs:112,435-442,192` |
| 6 | 文件同步基线键 | `syncedFileShas` 键 = `JSON.stringify([workspaceKey, provider, repo, path])`；仅影响本设备，但**从桌面备份还原 `store.json` 时会被带入**，键格式不同会让所有文件被判定为"远端更新" | `sync-context.ts:38-46` |
| 7 | 自托管线协议 | `/v1/*` 路径与 JSON 字段（`protocol.ts`/`client.ts`）；`syncEpoch`/`sequence` 为字符串；`protocol` 版本 1 | §B3.2 |
| 8 | 自托管加密 | XChaCha20-Poly1305；nonce 24B；packed = nonce‖ct‖tag；Base64URL 无填充；各 AAD 字符串；`ciphertextHash/blobId` = SHA-256(packed) 的 Base64URL；`nameCiphertext` = `JSON.stringify(EncryptedPayload)` | `self_hosted_crypto.rs`、`crypto.ts`、`blob.ts` |
| 9 | 自托管对象 ID | UUIDv5 规则（见上）；路径/大小写折叠规则 | `self_hosted_files.rs:24-64` |
| 10 | Yjs 载荷 | `yjs 13.6.31` 的 `encodeStateAsUpdate`（v1 编码）、根类型名 `markdown / markdown-v2 / markdown-v3 / markdown-v3-meta / nodes / edges / metadata`；信封 `{format:'yjs-v1', update}` | `switch-document.ts:32-50` |
| 11 | 载荷 JSON 形状 | 文件对象 `{version:1, domain:'file', relativePath, content}`（超过 `maxObjectBytes` 时改为资产元数据 `{blobId,plaintextHash,size,associatedData}`）；文件夹 `{version:1,domain:'folder',relativePath}`；资产 `{version:1,domain:'asset',relativePath,blobId,plaintextHash,size,associatedData}`；结构化 `{version:1,domain,localKey,value,references}`；删除 `{version:1,domain,relativePath,deleted:true}`；设置（官方服务器）`{version:1,domain:'setting',localKey:'all',value:<白名单>}` | `outbox.ts:846-935,507-509,582-612`、`official-settings.ts` |
| 12 | `.ngbackup` | ZIP 目录/文件名与 manifest 字段（驼峰）、`app-data/note.db`（VACUUM INTO 快照）、`workspace/` | §B2.6 |

---

## B4 浏览器存储现状（`localStorage / sessionStorage / indexedDB / cookie`）

完整逐处清单（60 处）：`docs/audit/store-keys.md` §3。**未发现任何 `indexedDB` 使用，也未使用 zustand `persist`/`localforage`/`idb` 等把状态落到浏览器存储的库**（`package.json` 无相关依赖；`git grep indexedDB` 零命中）。结论：**业务数据都在 SQLite / 文件 / plugin-store，浏览器存储只放 UI 偏好与少量草稿。**

| 键 | 位置 | 用途 | 是否核心业务数据 | 丢了会怎样 | 建议去向 |
|---|---|---|---|---|---|
| `quick-record-draft` | `src/app/quick-record/page.tsx:20,40-46,100-111` | 快捷记录窗口的**未保存草稿**（`{text, tagId, pending}`，`pending` 含保存请求 id 用于"不确定是否已保存"的去重） | **是（用户输入草稿 + 幂等状态）** | 丢草稿；`pending` 丢失会失去"可能已保存"的提示，存在重复保存/误判风险 | 改存 plugin-store（或 SQLite），写入需原子；鸿蒙 WebView 的 localStorage 在应用被杀/清缓存后是否保留**未验证** |
| `canvas-custom-components` | `canvas-editor.tsx:186,532,1606,1614` | 用户**自定义画布组件**库 | 半业务（用户创作物，不随同步走） | 丢用户自建组件 | 迁到 plugin-store 或 SQLite（并考虑是否应同步） |
| `notegen-record-tag-layout` | `mark/tag-manage.tsx:57,334,355` | 标签管理布局 | 否 | 布局恢复默认 | 可留 localStorage，或并入 store |
| `react-resizable-panels:main-layout:*` | `core/main/page.tsx:26-43` | 面板尺寸 | 否 | 恢复默认 | 留 localStorage（`error-recovery.tsx:227-232` 本身也会清这些键） |
| `leftSidebarVisible / centerPanelVisible / rightSidebarVisible / leftSidebarTab` | `stores/sidebar.ts:55-230` | 侧栏状态 | 否（`sync-exclusions.ts` 把同名字段列为"永不同步"） | 恢复默认 | 留 localStorage |
| `app-language` | `i18n/config.ts:7`，`NextIntlProvider.tsx:26`，`useI18n.ts:15-24`，`ai/utils.ts:266` | 界面语言 | 否 | 回到默认语言 | 建议同时写 store（`store.json` 已有 `locale/language` 键），避免 WebView 存储被清后语言回退 |
| `canvas-manager-view-mode` / `-sort-mode` | `stores/setting.ts:774,786` | 旧版偏好迁移读取 | 否 | 无 | 无需处理 |
| `notegen:code-block-renderers`、`plugin-theme` | `lib/plugins/code-block-renderers.ts:18-44`、`resources.ts:11-64` | 插件渲染器偏好/主题选择（写入失败有内存兜底） | 否 | 偏好丢失 | 可留 |
| `selfHostedLoginHistory:<serverUrl>` | `self-hosted-sync/login-history.ts:10-66` | 最近 8 个登录账号提示 | 否 | 登录时少一条提示 | 可留 |
| `notegen.agent.debug` | `agent/debug-log.ts:27` | 调试开关 | 否 | 无 | 无 |
| `sessionStorage`：`mobile-me-*` | `mobile/components/mobile-me-sheet.tsx`、`mobile/setting/**` | 移动端"我的"页返回/滚动恢复 | 否 | 返回后位置/抽屉状态丢失 | 无需持久化 |
| `document.cookie`：侧栏 | `components/ui/sidebar.tsx:85` | shadcn 侧栏折叠 | 否 | 无 | 无 |

---

## B5 持久化可靠性相关代码

### B5.1 现状如何保证"不丢数据"

| 机制 | 做法（证据） | 保证 | 缺口 |
|---|---|---|---|
| **SQLite 事务（跨语句原子）** | `executeRecordTransaction` → Rust `execute_record_transaction`：从**同一个池**取一条连接 `pool.begin()`，顺序执行，`expectedRows` 不符返回错误并回滚（`record_transaction.rs:54-93`）。注释：plugin-sql 每次 invoke 会换连接，所以触发器副作用也要放进同一事务（`:52-53`）。bm25 的 `replace_bm25_source` 用首条语句 `UPDATE workspaces ... RETURNING id` 同时获取写锁和比对签名（`bm25_index.rs:62-79`） | 多语句+触发器原子；乐观并发 | 鸿蒙的 SQL 垫片必须提供"同连接事务"接口；否则触发器链（`record_tags_*`、自托管 outbox 触发器）会被拆开 |
| **WAL + FULL 同步** | 依赖 sqlx 默认（§B1.1） | 提交即落盘（FULL） | 属推断；鸿蒙 SQLite 的默认 `synchronous`/`journal_mode` 需自行显式设置 |
| **自托管文件写：日志+临时文件+原子替换** | `self_hosted_atomic_write`（`self_hosted_files.rs:75-190`）：校验 SHA-256 → 在 `self_hosted_file_journal` 插入 `prepared`（独立 sqlx 连接，`:734-738`）→ `create_new` 临时文件 `.<name>.notegen-sync-<uuid>.tmp` → `write_all` + **`sync_all`**（`:133-136`）→ 守卫比对（`target_snapshot`，防覆盖本地新编辑，失败返回 `remote_asset_local_activity` 并删临时文件）→ `rename_without_overwriting`（Linux/macOS/Android/iOS：`renameat2(RENAME_NOREPLACE)`，`:549-553`；Windows：`MoveFileExW(MOVEFILE_WRITE_THROUGH)` 且**不带** `MOVEFILE_REPLACE_EXISTING`，`:555-568`）或 `atomic_replace`（POSIX `rename`；Windows `ReplaceFileW`，`:809-836`）→ 对父目录 `sync_all`（`:157-163`，错误被忽略）→ 日志置 `committed`/`rolled-back`/`failed`。**启动恢复** `self_hosted_recover_file_journal`（`:651-688`）按操作类型判断是否已完成（`recover_write` 校验目标哈希或用临时文件补完；`guarded-*`/`received-move` 一律回滚交给收件箱重试） | 崩溃后可判定/补完；不覆盖本地新编辑 | 仅覆盖自托管路径；删除走回收站（桌面 `trash::delete`）而移动端直接 `remove_file`（`:358-377`） |
| **符号链接/越界防护** | `safe_workspace_root`、`safe_target`、`reject_symlink_path`、`is_sync_credential_path`（`:790-870`） | 同步不跟随符号链接，不写出工作区，不碰凭据目录 | 鸿蒙文件 API 是否暴露 lstat/symlink 语义需核实 |
| **大小写/NFC 移动** | `case_only_move_state`（`:506-547`）枚举真实目录项判断"仅大小写改名" | 在大小写不敏感文件系统上正确重命名 | 依赖 `read_dir` 返回真实大小写 |
| **备份** | 见 §B2.6、`backup_manager.rs`：DB 用 `VACUUM INTO`（一致性快照，`:116-141`）；归档先写 `.NoteGen-backup-<ts>.ngbackup.tmp` 再 `fs::rename` 到终名（`:409-411,458-460`），失败清理临时文件；`prune_backups` 只删能读出合法 manifest 的归档，保留 1..100 份（`:353-378`）；备份目录不得位于 app_data 内、不得在凭据目录内（`:392-407`） | 不会产生半截备份文件被当作成品；DB 快照一致 | 归档 `zip.finish()` 后**没有 `sync_all`**，rename 前不保证落盘；`tempfile` 位于同目录所以 rename 同卷 |
| **还原** | `restore_managed_backup`（`:764-880`）：互斥锁；解压到 `app_cache_dir/restore-<uuid>`（拒绝含 `..` 的条目 `enclosed_name`，跳过凭据与 bm25）；DB 校验（头 + `quick_check`，`:699-720`）；拷到 `.note.db.restore-<uuid>` + **`sync_all`**（`:811`）；先保存当前设备本地设置到待还原的 `store.json`（`preserve_device_local_settings`）；拷贝 app-data（跳过 `article/ workspaces/ restored-workspaces/ note.db* …`，`:521-559`）；工作区还原到 `restored-workspaces/<createdAt>-<uuid>` **而不覆盖**当前工作区；最后把 DB 改名为 `.note.db.restore-pending`；**下次启动**由 `managed-backup-startup` 插件在任何 SQLite 连接打开前把旧 `-wal/-shm` 移开并 `rename` 成 `note.db`（`:722-760`），失败回滚侧车文件 | 还原不会半途破坏现用库 | 若此插件在 plugin-sql 之后初始化则失效（顺序在 `main.rs`/`lib.rs` 的 builder 链，**未核对**）；还原期间 `store.json` 的内存缓存要 `reload` 再 `save`（`:823-838` 做了） |
| **凭据迁移** | 复制→回读校验→写完成标记→才删明文（`self_hosted_security.rs:196-233`） | 崩溃不丢旧密钥 | 仅非 Apple 平台 |
| **云盘写** | `cloud_folder_sync.rs:355-382`：临时文件 + `sync_all` + `rename`；Windows 先 `remove_file(目标)` 再 `rename`（`:367-372`） | POSIX 原子 | **Windows 路径非原子**（先删后改名之间崩溃会丢目标）；无父目录 fsync |
| **`plugin-store` 保存** | `StoreInner::save` = `create_dir_all` + `fs::write(path, bytes)`（plugin 源码 `store.rs`，**v2 分支头，未精确到 2.3.0**）；`autoSave` 默认防抖（TS 里 `{autoSave:false}` 的仅 9 个小 store，`store.json` 用默认 + 大量显式 `store.save()`） | 无 | **非原子、无 fsync**：崩溃可得到截断/空 `store.json`，而它含全部设置与凭据；Rust 启动时 `read_json` 解析失败会被 `initial_setup` 当作"已有用户"处理（`initial_setup.rs:248-251`，`unwrap_or_else(...true)`） |
| **编辑器保存** | `plugin-fs` `writeTextFile` 直写（`editor-text-save.ts`、`stores/article.ts` 等 10+ 处）；磁盘内容与编辑器基线不一致时写 `.conflict-<uuid>` 副本，**不覆盖** | 不丢用户未保存编辑 | **非原子**：写入中途崩溃会得到截断文件 |
| **更新类 RAG/索引** | 只是缓存，可重建 | — | — |

### B5.2 需要在鸿蒙上保持的语义（清单；**核实交给他人**）

1. SQLite：`foreign_keys=ON`；`journal_mode=WAL`（含 `-wal/-shm` 共享内存文件在应用沙箱内可用）；`synchronous` ≥ NORMAL（桌面实际为 FULL）；`busy_timeout` ≈ 5 s；"同一连接事务"接口；`VACUUM INTO`；多连接并发读写同一 `note.db`（plugin 连接池 + Rust 单连接 + 备份只读连接）。
2. 文件：**同目录 `rename` 覆盖的原子性**；**`rename` 不覆盖语义（NOREPLACE）或等价的"原子创建若不存在"**；`fsync` 文件；`fsync` 目录（`fs::File::open(dir).sync_all()`）是否可用；`create_new`（O_EXCL）；`lstat`/符号链接识别；`read_dir` 返回的真实大小写与 NFC/NFD；文件名保留字符/长度（255 字节）；大文件读写与目录遍历性能。
3. 路径：用户选择的工作区（系统文件选择器）返回的是路径还是 URI/句柄；沙箱外目录能否被 Rust/原生层以普通路径读写；持久化授权（相当于 iOS 书签/Android SAF `takePersistableUriPermission`）。
4. 凭据库：存取任意 ≤ 数 KB 字符串、按 service/account 命名、卸载/迁移行为；无该能力则自托管同步与 OneDrive 令牌需另案。
5. 备份：临时目录与目标目录同卷（保证 `rename`）；ZIP Deflate；压缩文件落盘后的 fsync。
6. 时间：`mtime` 精度（毫秒）与时区无关；`Date.now()` 毫秒。
7. WebView：`fetch`/`WebSocket` 可用性与证书校验、`crypto.subtle`（SHA-256/HMAC，`s3.ts` 手写 SigV4 与 `blob.ts` 依赖）、`TextEncoder`、`BigInt`（序号比较）。
8. 垃圾：`trash::delete`（桌面回收站）在移动端本来就降级为直接删除，鸿蒙应沿用"直接删除"。

---

## B6 互通验证建议（黄金样本 golden fixtures）

目标：**同一份样本，桌面版产出 → 鸿蒙版读取/修改 → 桌面版再读取**，三向一致；反向同理。样本放 `tests/fixtures/golden/`（建议），带生成说明与 SHA-256 清单。

| 样本 | 如何生成（桌面版操作） | 断言 |
|---|---|---|
| **G1 `note.db` 小库** | 全新安装→创建 3 个标签（含 `a/b` 层级、1 个置顶、1 个锁定）、5 条记录（每种 `type` 一条，其中 1 条多标签、1 条回收站软删除、1 条带内嵌图片）、2 个会话（1 归档、1 置顶；含图片/附件消息与压缩摘要）、1 张画布、3 条记忆（preference/memory）、1 个知识源并计算一次向量；用管理备份导出 `.ngbackup`，取其中 `app-data/note.db` | ① 鸿蒙端打开后 `sqlite_master` 的 DDL（表/索引/触发器文本）与桌面一致；② 逐表行数、主键、`tagIds` JSON、`sourceId/syncId` 相等；③ `vector_documents.embedding` 用 f64 小端解码后维度/数值与桌面 JSON 快照一致；④ 鸿蒙启动一次后（重放初始化）DDL 不变、数据不变（幂等性）；⑤ `PRAGMA foreign_key_check`、`quick_check` 为空/ok |
| **G2 `.ngbackup`** | 桌面"管理备份"创建（含自定义工作区的与默认工作区的各一份） | ① `manifest.json` 字段/版本；② 鸿蒙还原后 `store.json` 保留了本设备的设备本地键（§B2.5 列表）；③ 工作区落在 `restored-workspaces/<ts>-<uuid>` 且字节一致；④ 鸿蒙生成的 `.ngbackup` 桌面版可列出（`valid:true`）并还原 |
| **G3 工作区目录** | 含：中文/emoji 文件名、NFD 与 NFC 同名、仅大小写不同的两文件、嵌套 `assets/`、带 BOM 的 `.md`、`Wiki/` 生成页（跑一次 Wiki）、一张二进制图片、`.conflict-*.md`、保留名 `CON.md` | ① 文件树枚举结果（含排序）一致；② 对每个路径 `self_hosted_portable_path` 的 `normalized/caseFolded` 输出与 Rust 版一致（需桌面版导出一份黄金 JSON）；③ `self_hosted_import_object_id(workspaceId, path)` 的 UUIDv5 一致；④ BOM/CRLF 往返不变 |
| **G4 `.data/*`（文件型后端）** | 对 WebDAV 或"文件夹云盘"后端，勾选记录/设置/会话域，各上传一次；另在 GitHub 测试仓库做一份 | ① 远端目录树与 §B3.1 表一致；② `meta.json` `schemaVersion:3`；③ 鸿蒙端下载后落库的 `marks/tags/conversations/canvases/memories` 与 G1 一致；④ 鸿蒙端上传后桌面端拉取无冲突提示；⑤ `syncedFileShas` 基线键格式一致 |
| **G5 自托管加解密向量** | 在桌面版构造固定输入（需要能固定 nonce 的测试入口，或直接用 Rust 单测导出）：32 字节全 `0x01` 的密钥；`workspaceId=00000000-0000-4000-8000-000000000001`；AAD 各一例（对象/blob/`workspace-name:v1`）；明文含中文 | ① **解密侧**：桌面产出的 `{nonce, ciphertext, packedCiphertext}` 鸿蒙能解、AAD 改一字节必失败；② **哈希**：`ciphertextHash`/`packedCiphertextHash` 与 `blobId` 一致；③ `self_hosted_sha256("abc")` = `ungWv48Bz-pBQUDeXa4iI7ADYaOWF3qctBD_YfIAFa0`（SHA-256("abc") 的 Base64URL；本次用 Node `crypto` 已核对该值，但未对 Rust 命令本身执行） |
| **G6 自托管服务端回放** | 用官方实例或自建 `note-gen-server`（本仓库没有，**未验证**）在测试账号上：创建库、写 1 个笔记、1 个文件夹、1 个资产、1 个标签+记录、1 次冲突（两端离线改同一笔记）；抓取 HTTP 交互 | ① 桌面产生的 `commands` JSON 形状与 §B3.3-11 一致；② 鸿蒙收到的对象解密后与桌面一致；③ Yjs：桌面写入、鸿蒙读取同一 `documentId` 的文本一致；④ 冲突记录生成并可解决；⑤ `syncEpoch` 变化路径 |
| **G7 云盘目录** | 桌面选一个本地空文件夹做"云盘同步"，上传一次 | `.notegen/sync-v1/provider.json` 内容 `{"format":"notegen-cloud-folder-sync","version":1}` 与目录布局一致（该文件的精确字节含换行和缩进：`"{\n  \"format\": \"notegen-cloud-folder-sync\",\n  \"version\": 1\n}\n"`，`cloud_folder_sync.rs:439-440`） |
| **G8 持久化故障注入** | 在桌面构造：`self_hosted_file_journal` 留一条 `prepared` 的 `write` 记录 + 临时文件 | 鸿蒙 `recover` 的结果（`committed/rolled-back/failed`）与桌面规则一致（§B5.1 表中 `recover_*`） |

建议自动化：把"桌面端黄金输出"用一个 Node 脚本固化（基于 `tools/audit/extract-schema.mjs` 输出的 `schema.sql` 做 DDL 逐行 diff，基于 `store-keys.md` 做键集合 diff），CI 比对鸿蒙构建产物的数据。

---

## 未验证 / 不确定项清单

1. 内置 SQLite 具体版本（`libsqlite3-sys 0.30.1` 对应版本未在本机核实）；plugin-sql 建库是否走 `create_database` 以致 `note.db` 为 WAL（属推断）。
2. `tauri-plugin-sql`/`tauri-plugin-store` 的行为取自 GitHub `v2` 分支源码，**不是 `Cargo.lock` 的 2.3.0 精确版本**。
3. 自托管服务端协议：仓库内无服务端与 OpenAPI；`passphrase/recovery/device` 三种密钥信封的线格式、WebSocket 的全部消息类型、`insecure_http` 的完整约束均未验证。
4. `conflict-resolution.ts`、`guarded-workspace-upload.ts`、`remote-mutation-recovery.ts`、`workspace-path-moves.ts`、`remote-library.ts`、`onedrive.ts`（1549 行）、`gitlab/gitee/gitea` 的细节、`runtime.ts` 3520 行中非主干部分只做了抽样阅读。
5. `managed-backup-startup` 插件与 plugin-sql 的初始化先后顺序（决定"还原时 DB 替换发生在任何连接打开之前"是否成立）未在 `main.rs/lib.rs` 逐行核对。
6. `store-keys.md` 的键归属是启发式；`aiModelList` 内部字段、各图床配置的内部结构未展开。
7. 鸿蒙文件 API、SQLite、安全存储、WebView 存储持久性、后台任务等**平台行为全部未查官方文档**（本任务不要求，已在 §B5.2 列清单）。
8. Windows 之外平台上 `app_config_dir()` 与 `app_data_dir()` 是否相同：仅 Windows/macOS 推断为相同（依据 Tauri 路径约定，**未在代码里验证**）；Linux 不同已由 `initial_setup.rs` 对两个路径的双重检查旁证。
9. `getDb()` 之外的 Rust 命令是否还有对 `note.db` 的其它访问（`article_search.rs` 等）只做了 grep 级确认。


