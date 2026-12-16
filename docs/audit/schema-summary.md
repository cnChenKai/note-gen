# Schema 摘要（自动生成）

由 `tools/audit/extract-schema.mjs` 生成；完整语句见 `schema.sql`。

## 表

| 表 | 类型 | 文件:行 | 字段/定义 |
|---|---|---|---|
| `bm25_defs` | table | src-tauri/src/bm25_index.rs:99 | id INTEGER PRIMARY KEY<br>content TEXT NOT NULL<br>length INTEGER NOT NULL<br>terms TEXT NOT NULL |
| `bm25_occurrences` | table | src-tauri/src/bm25_index.rs:103 | ordinal INTEGER PRIMARY KEY<br>def INTEGER NOT NULL<br>chunk INTEGER |
| `activity_events` | table | src/db/activity.ts:52 | id integer primary key autoincrement<br>source text not null<br>title text not null<br>description text default null<br>path text default null<br>tagId integer default null<br>dedupeKey text default null<br>createdAt integer not null |
| `bm25_source_revisions` | table | src/db/bm25-source-revisions.ts:26 | source_key text primary key<br>revision text not null |
| `canvases` | table | src/db/canvases.ts:121 | id text primary key<br>title text not null<br>canvasType text not null<br>schemaVersion integer not null default 1<br>content text not null<br>undoStack text not null default '[]'<br>redoStack text not null default '[]'<br>thumbnailPath text default null<br>createdAt integer not null<br>updatedAt integer not null<br>pinnedAt integer default null<br>deletedAt integer default null |
| `chat_schedules` | table | src/db/chat-schedules.ts:8 | workspace text not null<br>syncId text not null<br>draft text not null<br>enabled integer not null<br>nextAt integer<br>updatedAt integer not null<br>lastAt integer<br>lastSuccessAt integer<br>lastStatus text<br>lastSummary text<br>failures integer not null default 0<br>runId text<br>runOwner text<br>scheduledAt integer<br>preview integer not null default 0<br>primary key (workspace, syncId) |
| `chats` | table | src/db/chats.ts:75 | id integer primary key autoincrement<br>tagId integer not null<br>content text default null<br>role text not null<br>type text not null<br>image text default null<br>images text default null<br>imageAnalyses text default null<br>attachments text default null<br>inserted boolean default false<br>createdAt integer not null<br>ragSources text default null<br>agentHistory text default null<br>thinking text default null<br>quoteData text default null<br>uiBlocks text default null |
| `conversation_compactions` | table | src/db/conversation-compactions.ts:27 | id integer primary key autoincrement<br>conversationId integer not null<br>summary text not null<br>coveredThroughChatId integer not null<br>tailStartChatId integer default null<br>sourceTokenCount integer not null<br>summaryTokenCount integer not null<br>model text not null<br>promptVersion integer not null<br>revision integer not null<br>createdAt integer not null |
| `conversation_sync_tombstones` | table | src/db/conversation-sync-state.ts:15 | entityType text not null<br>syncId text not null<br>conversationSyncId text default null<br>deletedAt integer not null<br>primary key (entityType, syncId) |
| `conversation_sync_clock` | table | src/db/conversation-sync-state.ts:28 | id integer primary key check (id = 1)<br>value integer not null |
| `conversations` | table | src/db/conversations.ts:51 | id integer primary key autoincrement<br>title text not null<br>createdAt integer not null<br>updatedAt integer not null<br>messageCount integer default 0<br>isPinned integer default 0<br>archivedAt integer default null<br>archiveUpdatedAt integer default null |
| `image_analysis_cache` | table | src/db/image-analysis-cache.ts:18 | cacheKey text primary key<br>imageHash text not null<br>queryHash text not null<br>ocrText text default null<br>visualAnalysis text default null<br>mimeType text default null<br>width integer default null<br>height integer default null<br>updatedAt integer not null |
| `marks` | table | src/db/index.ts:30 | id integer primary key autoincrement<br>tagId integer not null<br>type text not null<br>content text default null<br>url text default null<br>desc text default null<br>deleted integer default 0<br>createdAt integer<br>sourceId text default null |
| `record_tag_metadata` | table | src/db/index.ts:51 | markId integer primary key<br>tagIds text not null<br>updatedAt integer not null default 0 |
| `knowledge_sources` | table | src/db/knowledge.ts:65 | source_key text primary key<br>source_type text not null<br>source_id text not null<br>title text not null<br>locator text not null default '{}'<br>content_hash text not null<br>indexed_hash text default null<br>status text not null default 'pending'<br>error text default null<br>updated_at integer not null<br>unique(source_type, source_id) |
| `canvas_knowledge_checkpoints` | table | src/db/knowledge.ts:84 | source_key text primary key references knowledge_sources(source_key) on delete cascade<br>revision text not null<br>content_hash text not null |
| `knowledge_source_changes` | table | src/db/knowledge.ts:95 | source_key text primary key<br>revision text not null |
| `memories` | table | src/db/memories.ts:181 | id text primary key<br>content text not null<br>embedding text<br>category text not null check(category in ('preference', 'memory'))<br>replaced_id text<br>access_count integer default 0<br>last_accessed_at integer<br>created_at integer not null<br>updated_at integer not null |
| `memory_jobs` | table | src/db/memories.ts:233 | id integer primary key autoincrement<br>conversation_id integer not null<br>revision integer not null<br>status text not null<br>attempt_count integer not null default 0<br>error text<br>created_at integer not null<br>updated_at integer not null<br>unique(conversation_id, revision) |
| `memory_global_policy` | table | src/db/memory-policy.ts:20 | id integer primary key check(id = 1)<br>use_memories integer not null<br>generate_memories integer not null<br>exclude_external_context integer not null<br>generation_started_at integer not null default 0<br>defaults_version integer not null default 0<br>updated_at integer not null |
| `notes` | table | src/db/notes.ts:21 | id integer primary key autoincrement<br>tagId integer not null<br>content text default null<br>locale text not null<br>count text not null<br>createdAt integer not null |
| `self_hosted_sync_profiles` | table | src/db/self-hosted-sync.ts:8 | id text primary key<br>server_url text not null<br>instance_id text<br>account_id text<br>device_id text<br>access_expires_at integer<br>state text not null default 'disconnected'<br>insecure_http integer not null default 0<br>domain_toggles text not null default '{}'<br>created_at integer not null<br>updated_at integer not null |
| `self_hosted_workspace_bindings` | table | src/db/self-hosted-sync.ts:25 | workspace_id text primary key<br>profile_id text not null references self_hosted_sync_profiles(id) on delete cascade<br>workspace_type text not null check(workspace_type in ('account-data', 'library'))<br>local_root text<br>binding_state text not null default 'pending'<br>access_mode text not null default 'read-write'<br>sync_epoch text<br>bootstrap_id text<br>created_at integer not null<br>updated_at integer not null |
| `self_hosted_workspace_names` | table | src/db/self-hosted-sync.ts:41 | workspace_id text primary key references self_hosted_workspace_bindings(workspace_id) on delete cascade<br>name_ciphertext text not null<br>key_version integer not null |
| `self_hosted_workspace_keys` | table | src/db/self-hosted-sync.ts:47 | workspace_id text not null references self_hosted_workspace_bindings(workspace_id) on delete cascade<br>key_version integer not null<br>secure_storage_key text not null<br>created_at integer not null<br>primary key(workspace_id, key_version) |
| `self_hosted_object_mappings` | table | src/db/self-hosted-sync.ts:55 | workspace_id text not null references self_hosted_workspace_bindings(workspace_id) on delete cascade<br>object_id text not null<br>kind text not null<br>local_identity text not null<br>relative_path text<br>path_casefold text<br>content_hash text<br>blob_refs text not null default '[]'<br>deleted_at integer<br>updated_at integer not null<br>primary key(workspace_id, object_id)<br>unique(workspace_id, kind, local_identity) |
| `self_hosted_tag_identities` | table | src/db/self-hosted-sync.ts:74 | local_tag_id integer primary key<br>stable_id text not null unique |
| `self_hosted_revisions` | table | src/db/self-hosted-sync.ts:79 | workspace_id text not null<br>object_id text not null<br>revision text not null<br>sequence text not null<br>content_hash text not null<br>snapshot text<br>created_at integer not null<br>primary key(workspace_id, object_id, revision) |
| `self_hosted_local_changes` | table | src/db/self-hosted-sync.ts:90 | id integer primary key autoincrement<br>workspace_id text<br>domain text not null<br>local_key text not null<br>operation text not null check(operation in ('upsert', 'delete'))<br>reason text not null<br>state text not null default 'pending'<br>attempt_count integer not null default 0<br>next_attempt_at integer not null default 0<br>last_error_code text<br>created_at integer not null<br>updated_at integer not null |
| `self_hosted_outbox` | table | src/db/self-hosted-sync.ts:108 | command_id text primary key<br>workspace_id text not null<br>source_change_ids text not null<br>command_type text not null<br>payload text not null<br>state text not null default 'pending'<br>attempt_count integer not null default 0<br>next_attempt_at integer not null default 0<br>last_error_code text<br>restore_local_snapshot integer not null default 0<br>created_at integer not null<br>updated_at integer not null |
| `self_hosted_inbox` | table | src/db/self-hosted-sync.ts:126 | workspace_id text not null<br>event_id text not null<br>sequence text not null<br>payload text not null<br>state text not null default 'pending'<br>received_at integer not null<br>applied_at integer<br>error_code text<br>primary key(workspace_id, event_id)<br>unique(workspace_id, sequence) |
| `self_hosted_cursors` | table | src/db/self-hosted-sync.ts:142 | workspace_id text primary key<br>pulled_sequence text not null default '0'<br>applied_sequence text not null default '0'<br>acknowledged_sequence text not null default '0'<br>updated_at integer not null |
| `self_hosted_conflicts` | table | src/db/self-hosted-sync.ts:150 | id text primary key<br>workspace_id text not null<br>object_id text<br>conflict_type text not null<br>local_snapshot text<br>remote_snapshot text<br>base_snapshot text<br>local_copy_path text<br>state text not null default 'unresolved'<br>created_at integer not null<br>resolved_at integer |
| `self_hosted_blob_uploads` | table | src/db/self-hosted-sync.ts:167 | workspace_id text not null<br>blob_id text not null<br>upload_id text<br>local_path text not null<br>expected_size text not null<br>ciphertext_hash text not null<br>uploaded_parts text not null default '[]'<br>state text not null default 'pending'<br>expires_at integer<br>updated_at integer not null<br>primary key(workspace_id, blob_id) |
| `self_hosted_file_journal` | table | src/db/self-hosted-sync.ts:181 | id integer primary key autoincrement<br>workspace_id text not null<br>operation text not null<br>object_id text<br>source_path text<br>target_path text<br>temp_path text<br>expected_hash text<br>state text not null default 'prepared'<br>error_code text<br>created_at integer not null<br>updated_at integer not null |
| `self_hosted_received_folder_moves` | table | src/db/self-hosted-sync.ts:202 | workspace_id text not null<br>source_path text not null<br>target_path text not null<br>primary key(workspace_id, source_path) |
| `self_hosted_remote_objects` | table | src/db/self-hosted-sync.ts:209 | workspace_id text not null<br>object_id text not null<br>kind text not null<br>revision text not null<br>payload text not null<br>updated_at integer not null<br>primary key(workspace_id, object_id) |
| `self_hosted_yjs_updates` | table | src/db/self-hosted-sync.ts:219 | workspace_id text not null<br>document_id text not null<br>document_sequence text not null<br>object_id text<br>key_version integer<br>event_type text not null default 'update'<br>update_id text<br>payload text not null<br>applied integer not null default 0<br>created_at integer not null<br>primary key(workspace_id, document_id, document_sequence) |
| `self_hosted_sync_context` | table | src/db/self-hosted-sync.ts:233 | id integer primary key check(id = 1)<br>suppress_triggers integer not null default 0 |
| `tags` | table | src/db/tags.ts:40 | id integer primary key autoincrement<br>name text not null<br>isLocked boolean DEFAULT false<br>isPin boolean DEFAULT false<br>sortOrder integer DEFAULT 0 |
| `vector_documents` | table | src/db/vector.ts:46 | id integer primary key autoincrement<br>filename text not null<br>chunk_id integer not null<br>content text not null<br>embedding blob not null<br>updated_at integer not null<br>unique(filename, chunk_id) |
| `wiki_sources` | table | src/db/wiki.ts:17 | context_id text not null<br>stable_id text not null<br>source_key text not null<br>content_hash text not null<br>status text not null<br>revision_id text<br>version integer not null<br>payload text not null<br>primary key(context_id, stable_id) |
| `wiki_revisions` | table | src/db/wiki.ts:20 | context_id text not null<br>id text not null<br>source_id text not null<br>input_hash text not null<br>output_hash text not null<br>payload text not null<br>primary key(context_id, id) |
| `wiki_pages` | table | src/db/wiki.ts:24 | context_id text not null<br>id text not null<br>kind text not null<br>status text not null<br>payload text not null<br>primary key(context_id, id) |
| `wiki_jobs` | table | src/db/wiki.ts:28 | context_id text not null<br>id text not null<br>status text not null<br>ready_at integer not null<br>payload text not null<br>primary key(context_id, id) |
| `wiki_segments` | table | src/db/wiki.ts:30 | context_id text not null<br>cache_key text not null<br>payload text not null<br>primary key(context_id, cache_key) |
| `wiki_meta` | table | src/db/wiki.ts:32 | context_id text not null<br>key text not null<br>value text not null<br>primary key(context_id, key) |
| `workspaces` | table | src/lib/bm25-disk.ts:13 | id INTEGER PRIMARY KEY<br>name TEXT NOT NULL UNIQUE<br>generation INTEGER NOT NULL DEFAULT 0<br>revision INTEGER NOT NULL DEFAULT 0 |
| `sources` | table | src/lib/bm25-disk.ts:17 | id INTEGER PRIMARY KEY<br>workspace INTEGER NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE<br>name TEXT NOT NULL<br>signature TEXT NOT NULL<br>chunk_count INTEGER NOT NULL<br>term_count INTEGER NOT NULL<br>UNIQUE(workspace, name) |
| `chunks` | table | src/lib/bm25-disk.ts:22 | id INTEGER PRIMARY KEY<br>source INTEGER NOT NULL REFERENCES sources(id) ON DELETE CASCADE<br>ordinal INTEGER NOT NULL<br>length INTEGER NOT NULL<br>UNIQUE(source, ordinal) |
| `bodies` | table | src/lib/bm25-disk.ts:27 | chunk INTEGER PRIMARY KEY REFERENCES chunks(id) ON DELETE CASCADE<br>content TEXT NOT NULL |
| `postings` | table | src/lib/bm25-disk.ts:30 | workspace INTEGER NOT NULL<br>term TEXT NOT NULL<br>chunk INTEGER NOT NULL REFERENCES chunks(id) ON DELETE CASCADE<br>frequency INTEGER NOT NULL<br>PRIMARY KEY(workspace, term, chunk) |
| `wiki_sync_identity` | table | src/lib/wiki/context.ts:77 | id text primary key<br>value text not null |
| `wiki_pending_uploads` | table | src/lib/wiki/pending-uploads.ts:42 | id integer primary key autoincrement<br>workspace text not null<br>target text not null<br>path text not null<br>hash text not null<br>base_hash text<br>is_index integer not null<br>manual_only integer not null default 0 |

## 索引

| 文件:行 | 语句 |
|---|---|
| src-tauri/src/bm25_index.rs:108 | `CREATE INDEX IF NOT EXISTS temp.bm25_by_def ON bm25_occurrences(def)` |
| src/db/activity.ts:66 | `create unique index if not exists idx_activity_events_dedupe on activity_events(dedupeKey) where dedupeKey is not null` |
| src/db/activity.ts:74 | `create index if not exists idx_activity_events_created_at on activity_events(createdAt desc)` |
| src/db/activity.ts:79 | `create index if not exists idx_activity_events_source_path_created_at on activity_events(source, path, createdAt desc)` |
| src/db/chats.ts:272 | `create unique index if not exists idx_chats_sync_id on chats(syncId)` |
| src/db/chats.ts:274 | `create index if not exists idx_chats_conversation_created on chats(conversationId, createdAt desc, id desc)` |
| src/db/conversation-compactions.ts:53 | `create index if not exists idx_conversation_compactions_latest on conversation_compactions(conversationId, revision desc)` |
| src/db/conversation-sync-state.ts:24 | `create index if not exists idx_conversation_sync_tombstones_conversation on conversation_sync_tombstones(conversationSyncId)` |
| src/db/conversations.ts:65 | `create index if not exists idx_conversations_created on conversations(createdAt desc)` |
| src/db/conversations.ts:68 | `create index if not exists idx_conversations_updated on conversations(updatedAt desc)` |
| src/db/conversations.ts:126 | `create unique index if not exists idx_conversations_sync_id on conversations(syncId)` |
| src/db/image-analysis-cache.ts:31 | `create index if not exists image_analysis_cache_hash on image_analysis_cache(imageHash, updatedAt desc)` |
| src/db/index.ts:48 | `create unique index if not exists idx_marks_source_id on marks(sourceId) where sourceId is not null` |
| src/db/knowledge.ts:80 | `create index if not exists idx_knowledge_sources_type_status on knowledge_sources(source_type, status)` |
| src/db/memories.ts:223 | `create index if not exists idx_memories_category on memories(category)` |
| src/db/memories.ts:224 | `create index if not exists idx_memories_access_count on memories(access_count)` |
| src/db/memories.ts:225 | `create index if not exists idx_memories_scope_status on memories(scope_type, scope_id, status)` |
| src/db/memories.ts:226 | `create index if not exists idx_memories_conflict_key on memories(conflict_key)` |
| src/db/memories.ts:227 | `create index if not exists idx_memories_updated_at on memories(updated_at desc)` |
| src/db/memories.ts:245 | `create index if not exists idx_memory_jobs_status on memory_jobs(status, updated_at)` |
| src/db/self-hosted-sync.ts:22 | `create unique index if not exists idx_self_hosted_sync_profiles_identity on self_hosted_sync_profiles(server_url, instance_id, account_id)` |
| src/db/self-hosted-sync.ts:38 | `create unique index if not exists idx_self_hosted_workspace_bindings_profile_root on self_hosted_workspace_bindings(profile_id, local_root) where local_root is not null` |
| src/db/self-hosted-sync.ts:70 | `create unique index if not exists idx_self_hosted_object_mapping_path on self_hosted_object_mappings(workspace_id, path_casefold) where path_casefold is not null and deleted_at is null` |
| src/db/self-hosted-sync.ts:105 | `create index if not exists idx_self_hosted_local_changes_pending on self_hosted_local_changes(state, domain, local_key, id)` |
| src/db/self-hosted-sync.ts:123 | `create index if not exists idx_self_hosted_outbox_pending on self_hosted_outbox(state, next_attempt_at, created_at)` |
| src/db/self-hosted-sync.ts:139 | `create index if not exists idx_self_hosted_inbox_pending on self_hosted_inbox(workspace_id, state, received_at)` |
| src/db/self-hosted-sync.ts:164 | `create index if not exists idx_self_hosted_conflicts_open on self_hosted_conflicts(state, created_at)` |
| src/db/self-hosted-sync.ts:196 | `create index if not exists idx_self_hosted_file_journal_recovery on self_hosted_file_journal(state, created_at)` |
| src/db/self-hosted-sync.ts:199 | `create index if not exists idx_self_hosted_file_journal_received_move on self_hosted_file_journal(workspace_id, object_id) where operation = 'received-move'` |
| src/db/self-hosted-sync.ts:371 | `create index if not exists idx_self_hosted_local_changes_pending on self_hosted_local_changes(state, workspace_id, domain, local_key, id)` |
| src/db/self-hosted-sync.ts:375 | `create index if not exists idx_self_hosted_outbox_ready on self_hosted_outbox(workspace_id, state, next_attempt_at, created_at)` |
| src/db/self-hosted-sync.ts:404 | `create index if not exists idx_self_hosted_local_changes_retry on self_hosted_local_changes(state, workspace_id, next_attempt_at, attempt_count, id)` |
| src/db/vector.ts:59 | `create index if not exists idx_vector_documents_filename on vector_documents(filename)` |
| src/db/wiki.ts:23 | `create index if not exists wiki_revisions_input on wiki_revisions(context_id, input_hash, output_hash)` |
| src/db/wiki.ts:26 | `create index if not exists wiki_pages_file_path on wiki_pages(context_id,json_extract(payload,'$.filePath')) where json_valid(payload)` |
| src/lib/bm25-disk.ts:35 | `CREATE INDEX IF NOT EXISTS postings_by_chunk ON postings(chunk)` |

## 触发器

| 文件:行 | 语句 |
|---|---|
| src/db/bm25-source-revisions.ts:38 | `create trigger if not exists bm25_${type}_insert_v1 after insert on ${table} begin ${writeToken} end` |
| src/db/bm25-source-revisions.ts:40 | `create trigger if not exists bm25_${type}_update_v1 after update of ${columns} on ${table} begin ${writeToken} end` |
| src/db/bm25-source-revisions.ts:42 | `create trigger if not exists bm25_${type}_delete_v1 after delete on ${table} begin delete from bm25_source_revisions where source_key = '${type}:' \|\| old.id; end` |
| src/db/chat-schedules.ts:17 | `create trigger if not exists pause_archived_chat_schedules after update of archivedAt on conversations when new.archivedAt is not null begin update chat_schedules set enabled = 0, nextAt = null, updatedAt = max(updatedAt + 1, new.archivedAt) where syncId = new.syncId and (enabled = 1 or runId is not null); end` |
| src/db/chat-schedules.ts:23 | `create trigger if not exists cleanup_deleted_chat_schedules after delete on conversations begin delete from chat_schedules where syncId = old.syncId; end` |
| src/db/index.ts:70 | `create trigger if not exists record_tags_move after update of tagId on marks when OLD.tagId != NEW.tagId begin update record_tag_metadata set tagIds = ( select json_group_array(value) from ( select cast(value as integer) as value from json_each(tagIds) where value != OLD.tagId union select NEW.tagId ) ), updatedAt = cast((julianday('now') - 2440587.5) * 86400000 as integer) where markId = NEW.id; insert into record_tag_metadata (markId, tagIds, updatedAt) select NEW.id, json_array(NEW.tagId), cast((julianday('now') - 2440587.5) * 86400000 as integer) where not exists (select 1 from record_tag_metadata where markId = NEW.id); end` |
| src/db/index.ts:85 | `create trigger if not exists record_tags_delete after delete on marks begin delete from record_tag_metadata where markId = OLD.id; end` |
| src/db/index.ts:90 | `create trigger if not exists record_tags_${operation} after ${operation} on record_tag_metadata begin update marks set sourceId = sourceId where id = NEW.markId; end` |
| src/db/knowledge.ts:99 | `create trigger if not exists knowledge_revision_${action} after ${action} on bm25_source_revisions begin insert into knowledge_source_changes (source_key, revision) values (${row}.source_key, ${revision}) on conflict(source_key) do update set revision = excluded.revision; end` |
| src/db/knowledge.ts:104 | `create trigger if not exists knowledge_tag_renamed_v1 after update of name on tags when old.name <> new.name begin update bm25_source_revisions set revision = hex(randomblob(16)) where source_key in ( select 'record:' \|\| id from marks where tagId = new.id and deleted = 0 union all select 'record:' \|\| t.markId from record_tag_metadata t where exists (select 1 from json_each(t.tagIds) where value = new.id) ); end` |
| src/db/self-hosted-sync.ts:411 | `create trigger if not exists self_hosted_tag_identity_insert after insert on tags begin insert or ignore into self_hosted_tag_identities(local_tag_id, stable_id) values (NEW.id, lower(hex(randomblob(16)))); end` |
| src/db/self-hosted-sync.ts:418 | `create trigger if not exists self_hosted_tag_identity_delete after delete on tags begin delete from self_hosted_tag_identities where local_tag_id = OLD.id; end` |
| src/db/self-hosted-sync.ts:455 | `create trigger ${name} after ${event} on ${trigger.table} when (select suppress_triggers from self_hosted_sync_context where id = 1) = 0 begin insert into self_hosted_local_changes(workspace_id, domain, local_key, operation, reason, created_at, updated_at) values (${ACTIVE_ACCOUNT_DATA_WORKSPACE}, '${trigger.domain}', ${key}, ${operation}, '${trigger.table}:${event}', cast((julianday('now') - 2440587.5) * 86400000 as integer), cast((julianday('now') - 2440587.5) * 86400000 as integer)); end` |
| src/db/tags.ts:76 | `create trigger if not exists tags_trash_records_before_delete before delete on tags when coalesce(old.isLocked, 0) = 0 begin update marks set tagId = case when tagId = old.id then coalesce(( select cast(related.value as integer) from record_tag_metadata metadata, json_each(metadata.tagIds) related join tags available on available.id = related.value where metadata.markId = marks.id and related.value != old.id order by available.id limit 1 ), ( select id from tags where id != old.id order by isLocked desc, id limit 1 )) else tagId end, deleted = 1, createdAt = case when deleted = 0 then cast((julianday('now') - 2440587.5) * 86400000 as integer) else createdAt end where tagId = old.id or exists ( select 1 from record_tag_metadata metadata, json_each(metadata.tagIds) related where metadata.markId = marks.id and related.value = old.id ); update record_tag_metadata set tagIds = (select json_group_array(value) from json_each(tagIds) where value != old.id), updatedAt = cast((julianday('now') - 2440587.5) * 86400000 as integer) where exists (select 1 from json_each(tagIds) where value = old.id); end` |
| src/lib/bm25-disk.ts:36 | `CREATE TRIGGER IF NOT EXISTS reset_workspace AFTER UPDATE OF generation ON workspaces BEGIN DELETE FROM sources WHERE workspace = NEW.id; END` |
| src/lib/bm25-disk.ts:44 | `CREATE TRIGGER IF NOT EXISTS remove_sources INSTEAD OF INSERT ON source_removal BEGIN SELECT CASE WHEN ${staleGeneration} OR EXISTS ( SELECT 1 FROM json_each(NEW.signatures) AS old_source WHERE (SELECT signature FROM sources WHERE workspace = ${workspaceId} AND name = old_source.key) IS NOT old_source.value ) THEN RAISE(ABORT, '${writeConflict}') END; DELETE FROM sources WHERE workspace = ${workspaceId} AND name IN (SELECT key FROM json_each(NEW.signatures)); UPDATE workspaces SET revision = revision + 1 WHERE id = ${workspaceId}; END` |

## 视图

| 文件:行 | 语句 |
|---|---|
| src/lib/bm25-disk.ts:42 | `CREATE VIEW IF NOT EXISTS source_removal(workspace_name, generation, signatures) AS SELECT NULL, NULL, NULL WHERE 0` |

## ALTER TABLE

| 文件:行 | 语句 |
|---|---|
| src/db/canvases.ts:138 | `alter table canvases add column pinnedAt integer default null` |
| src/db/canvases.ts:141 | `alter table canvases add column undoStack text not null default '[]'` |
| src/db/canvases.ts:144 | `alter table canvases add column redoStack text not null default '[]'` |
| src/db/chats.ts:98 | `alter table chats add column ragSources text default null` |
| src/db/chats.ts:108 | `alter table chats add column agentHistory text default null` |
| src/db/chats.ts:115 | `alter table chats add column uiBlocks text default null` |
| src/db/chats.ts:123 | `alter table chats add column images text default null` |
| src/db/chats.ts:132 | `alter table chats add column imageAnalyses text default null` |
| src/db/chats.ts:141 | `alter table chats add column attachments text default null` |
| src/db/chats.ts:150 | `alter table chats add column thinking text default null` |
| src/db/chats.ts:159 | `alter table chats add column quoteData text default null` |
| src/db/chats.ts:168 | `alter table chats add column ragSourceDetails text default null` |
| src/db/chats.ts:177 | `alter table chats add column condensedFrom text default null` |
| src/db/chats.ts:186 | `alter table chats add column originalTokenCount integer default null` |
| src/db/chats.ts:195 | `alter table chats add column originalMessageCount integer default null` |
| src/db/chats.ts:204 | `alter table chats add column condensedAt integer default null` |
| src/db/chats.ts:213 | `alter table chats add column condensedContent text default null` |
| src/db/chats.ts:224 | `alter table chats add column conversationId integer default null` |
| src/db/chats.ts:231 | `alter table chats add column syncId text default null` |
| src/db/chats.ts:236 | `alter table chats add column syncUpdatedAt integer default null` |
| src/db/conversation-compactions.ts:47 | `alter table conversation_compactions add column ${column}` |
| src/db/conversations.ts:74 | `alter table chats add column conversationId integer default null` |
| src/db/conversations.ts:81 | `alter table conversations add column syncId text default null` |
| src/db/conversations.ts:86 | `alter table conversations add column syncUpdatedAt integer default null` |
| src/db/conversations.ts:94 | `alter table conversations add column ${name} integer default null` |
| src/db/index.ts:45 | `alter table marks add column sourceId text default null` |
| src/db/index.ts:59 | `alter table record_tag_metadata add column updatedAt integer not null default 0` |
| src/db/marks.ts:436 | `alter table marks add column deleted integer default 0` |
| src/db/memories.ts:172 | `alter table memories add column ${columnSql}` |
| src/db/memory-policy.ts:32 | `alter table memory_global_policy add column generation_started_at integer not null default 0` |
| src/db/memory-policy.ts:39 | `alter table memory_global_policy add column defaults_version integer not null default 0` |
| src/db/self-hosted-sync.ts:387 | `alter table self_hosted_outbox add column restore_local_snapshot integer not null default 0` |
| src/db/self-hosted-sync.ts:390 | `alter table self_hosted_sync_profiles add column access_expires_at integer` |
| src/db/self-hosted-sync.ts:393 | `alter table self_hosted_local_changes add column workspace_id text` |
| src/db/self-hosted-sync.ts:401 | `alter table self_hosted_local_changes add column ${name} ${definition}` |
| src/db/self-hosted-sync.ts:425 | `alter table self_hosted_object_mappings add column blob_refs text not null default '[]'` |
| src/db/self-hosted-sync.ts:434 | `alter table self_hosted_yjs_updates add column ${name} ${definition}` |
| src/db/tags.ts:54 | `alter table tags add column sortOrder integer DEFAULT 0` |
