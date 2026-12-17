-- 自动生成: tools/audit/extract-schema.mjs  (上游: C:\Users\yxxck\Workspaces\NoteGen-Harmony\upstream)
-- 每条语句前注释为 文件:行号。语句按源码原样抽取(未执行), [dynamic] 表示含 ${} 插值。

-- src-tauri/src/bm25_index.rs:99
CREATE TEMP TABLE IF NOT EXISTS bm25_defs
        (id INTEGER PRIMARY KEY, content TEXT NOT NULL, length INTEGER NOT NULL, terms TEXT NOT NULL);

-- src-tauri/src/bm25_index.rs:103
CREATE TEMP TABLE IF NOT EXISTS bm25_occurrences
        (ordinal INTEGER PRIMARY KEY, def INTEGER NOT NULL, chunk INTEGER);

-- src-tauri/src/bm25_index.rs:108
CREATE INDEX IF NOT EXISTS temp.bm25_by_def ON bm25_occurrences(def);

-- src/db/activity.ts:52
create table if not exists activity_events (
      id integer primary key autoincrement,
      source text not null,
      title text not null,
      description text default null,
      path text default null,
      tagId integer default null,
      dedupeKey text default null,
      createdAt integer not null
    );

-- src/db/activity.ts:66
create unique index if not exists idx_activity_events_dedupe
      on activity_events(dedupeKey)
      where dedupeKey is not null;

-- src/db/activity.ts:74
create index if not exists idx_activity_events_created_at
    on activity_events(createdAt desc);

-- src/db/activity.ts:79
create index if not exists idx_activity_events_source_path_created_at
    on activity_events(source, path, createdAt desc);

-- src/db/bm25-source-revisions.ts:26
create table if not exists bm25_source_revisions (source_key text primary key, revision text not null);

-- src/db/bm25-source-revisions.ts:38 [dynamic]
create trigger if not exists bm25_${type}_insert_v1 after insert on ${table}
       begin ${writeToken} end;

-- src/db/bm25-source-revisions.ts:40 [dynamic]
create trigger if not exists bm25_${type}_update_v1 after update of ${columns} on ${table}
       begin ${writeToken} end;

-- src/db/bm25-source-revisions.ts:42 [dynamic]
create trigger if not exists bm25_${type}_delete_v1 after delete on ${table}
       begin delete from bm25_source_revisions where source_key = '${type}:' || old.id; end;

-- src/db/canvases.ts:121
create table if not exists canvases (
      id text primary key,
      title text not null,
      canvasType text not null,
      schemaVersion integer not null default 1,
      content text not null,
      undoStack text not null default '[]',
      redoStack text not null default '[]',
      thumbnailPath text default null,
      createdAt integer not null,
      updatedAt integer not null,
      pinnedAt integer default null,
      deletedAt integer default null
    );

-- src/db/canvases.ts:138
alter table canvases add column pinnedAt integer default null;

-- src/db/canvases.ts:141
alter table canvases add column undoStack text not null default '[]';

-- src/db/canvases.ts:144
alter table canvases add column redoStack text not null default '[]';

-- src/db/chat-schedules.ts:8
create table if not exists chat_schedules (
    workspace text not null, syncId text not null, draft text not null,
    enabled integer not null, nextAt integer, updatedAt integer not null,
    lastAt integer, lastSuccessAt integer, lastStatus text, lastSummary text,
    failures integer not null default 0,
    runId text, runOwner text, scheduledAt integer, preview integer not null default 0,
    primary key (workspace, syncId)
  );

-- src/db/chat-schedules.ts:17
create trigger if not exists pause_archived_chat_schedules
    after update of archivedAt on conversations when new.archivedAt is not null
    begin
      update chat_schedules set enabled = 0, nextAt = null, updatedAt = max(updatedAt + 1, new.archivedAt)
      where syncId = new.syncId and (enabled = 1 or runId is not null);
    end;

-- src/db/chat-schedules.ts:23
create trigger if not exists cleanup_deleted_chat_schedules
    after delete on conversations begin
      delete from chat_schedules where syncId = old.syncId;
    end;

-- src/db/chats.ts:75
create table if not exists chats (
      id integer primary key autoincrement,
      tagId integer not null,
      content text default null,
      role text not null,
      type text not null,
      image text default null,
      images text default null,
      imageAnalyses text default null,
      attachments text default null,
      inserted boolean default false,
      createdAt integer not null,
      ragSources text default null,
      agentHistory text default null,
      thinking text default null,
      quoteData text default null,
      uiBlocks text default null
    );

-- src/db/chats.ts:98
alter table chats add column ragSources text default null;

-- src/db/chats.ts:108
alter table chats add column agentHistory text default null;

-- src/db/chats.ts:115
alter table chats add column uiBlocks text default null;

-- src/db/chats.ts:123
alter table chats add column images text default null;

-- src/db/chats.ts:132
alter table chats add column imageAnalyses text default null;

-- src/db/chats.ts:141
alter table chats add column attachments text default null;

-- src/db/chats.ts:150
alter table chats add column thinking text default null;

-- src/db/chats.ts:159
alter table chats add column quoteData text default null;

-- src/db/chats.ts:168
alter table chats add column ragSourceDetails text default null;

-- src/db/chats.ts:177
alter table chats add column condensedFrom text default null;

-- src/db/chats.ts:186
alter table chats add column originalTokenCount integer default null;

-- src/db/chats.ts:195
alter table chats add column originalMessageCount integer default null;

-- src/db/chats.ts:204
alter table chats add column condensedAt integer default null;

-- src/db/chats.ts:213
alter table chats add column condensedContent text default null;

-- src/db/chats.ts:224
alter table chats add column conversationId integer default null;

-- src/db/chats.ts:231
alter table chats add column syncId text default null;

-- src/db/chats.ts:236
alter table chats add column syncUpdatedAt integer default null;

-- src/db/chats.ts:272
create unique index if not exists idx_chats_sync_id on chats(syncId);

-- src/db/chats.ts:274
create index if not exists idx_chats_conversation_created
    on chats(conversationId, createdAt desc, id desc);

-- src/db/conversation-compactions.ts:27
create table if not exists conversation_compactions (
      id integer primary key autoincrement,
      conversationId integer not null,
      summary text not null,
      coveredThroughChatId integer not null,
      tailStartChatId integer default null,
      sourceTokenCount integer not null,
      summaryTokenCount integer not null,
      model text not null,
      promptVersion integer not null,
      revision integer not null,
      createdAt integer not null
    );

-- src/db/conversation-compactions.ts:47 [dynamic]
alter table conversation_compactions add column ${column};

-- src/db/conversation-compactions.ts:53
create index if not exists idx_conversation_compactions_latest
    on conversation_compactions(conversationId, revision desc);

-- src/db/conversation-sync-state.ts:15
create table if not exists conversation_sync_tombstones (
      entityType text not null,
      syncId text not null,
      conversationSyncId text default null,
      deletedAt integer not null,
      primary key (entityType, syncId)
    );

-- src/db/conversation-sync-state.ts:24
create index if not exists idx_conversation_sync_tombstones_conversation
    on conversation_sync_tombstones(conversationSyncId);

-- src/db/conversation-sync-state.ts:28
create table if not exists conversation_sync_clock (
      id integer primary key check (id = 1),
      value integer not null
    );

-- src/db/conversations.ts:51
create table if not exists conversations (
      id integer primary key autoincrement,
      title text not null,
      createdAt integer not null,
      updatedAt integer not null,
      messageCount integer default 0,
      isPinned integer default 0,
      archivedAt integer default null,
      archiveUpdatedAt integer default null
    );

-- src/db/conversations.ts:65
create index if not exists idx_conversations_created on conversations(createdAt desc);

-- src/db/conversations.ts:68
create index if not exists idx_conversations_updated on conversations(updatedAt desc);

-- src/db/conversations.ts:74
alter table chats add column conversationId integer default null;

-- src/db/conversations.ts:81
alter table conversations add column syncId text default null;

-- src/db/conversations.ts:86
alter table conversations add column syncUpdatedAt integer default null;

-- src/db/conversations.ts:94 [dynamic]
alter table conversations add column ${name} integer default null;

-- src/db/conversations.ts:126
create unique index if not exists idx_conversations_sync_id on conversations(syncId);

-- src/db/image-analysis-cache.ts:18
create table if not exists image_analysis_cache (
      cacheKey text primary key,
      imageHash text not null,
      queryHash text not null,
      ocrText text default null,
      visualAnalysis text default null,
      mimeType text default null,
      width integer default null,
      height integer default null,
      updatedAt integer not null
    );

-- src/db/image-analysis-cache.ts:31
create index if not exists image_analysis_cache_hash
    on image_analysis_cache(imageHash, updatedAt desc);

-- src/db/index.ts:30
create table if not exists marks (
      id integer primary key autoincrement,
      tagId integer not null,
      type text not null,
      content text default null,
      url text default null,
      desc text default null,
      deleted integer default 0,
      createdAt integer,
      sourceId text default null
    );

-- src/db/index.ts:45
alter table marks add column sourceId text default null;

-- src/db/index.ts:48
create unique index if not exists idx_marks_source_id on marks(sourceId) where sourceId is not null;

-- src/db/index.ts:51
create table if not exists record_tag_metadata (
      markId integer primary key,
      tagIds text not null,
      updatedAt integer not null default 0
    );

-- src/db/index.ts:59
alter table record_tag_metadata add column updatedAt integer not null default 0;

-- src/db/index.ts:70
create trigger if not exists record_tags_move after update of tagId on marks
    when OLD.tagId != NEW.tagId
    begin
      update record_tag_metadata set tagIds = (
        select json_group_array(value) from (
          select cast(value as integer) as value from json_each(tagIds) where value != OLD.tagId
          union select NEW.tagId
        )
      ), updatedAt = cast((julianday('now') - 2440587.5) * 86400000 as integer) where markId = NEW.id;
      insert into record_tag_metadata (markId, tagIds, updatedAt)
      select NEW.id, json_array(NEW.tagId), cast((julianday('now') - 2440587.5) * 86400000 as integer)
      where not exists (select 1 from record_tag_metadata where markId = NEW.id);
    end;

-- src/db/index.ts:85
create trigger if not exists record_tags_delete after delete on marks
    begin delete from record_tag_metadata where markId = OLD.id; end;

-- src/db/index.ts:90 [dynamic]
create trigger if not exists record_tags_${operation} after ${operation} on record_tag_metadata
      begin update marks set sourceId = sourceId where id = NEW.markId; end;

-- src/db/knowledge.ts:65
create table if not exists knowledge_sources (
      source_key text primary key,
      source_type text not null,
      source_id text not null,
      title text not null,
      locator text not null default '{}',
      content_hash text not null,
      indexed_hash text default null,
      status text not null default 'pending',
      error text default null,
      updated_at integer not null,
      unique(source_type, source_id)
    );

-- src/db/knowledge.ts:80
create index if not exists idx_knowledge_sources_type_status
    on knowledge_sources(source_type, status);

-- src/db/knowledge.ts:84
create table if not exists canvas_knowledge_checkpoints (
    source_key text primary key references knowledge_sources(source_key) on delete cascade,
    revision text not null, content_hash text not null);

-- src/db/knowledge.ts:95
create table if not exists knowledge_source_changes (source_key text primary key, revision text not null);

-- src/db/knowledge.ts:99 [dynamic]
create trigger if not exists knowledge_revision_${action} after ${action} on bm25_source_revisions begin
        insert into knowledge_source_changes (source_key, revision) values (${row}.source_key, ${revision})
        on conflict(source_key) do update set revision = excluded.revision; end;

-- src/db/knowledge.ts:104
create trigger if not exists knowledge_tag_renamed_v1 after update of name on tags
      when old.name <> new.name begin
        update bm25_source_revisions set revision = hex(randomblob(16)) where source_key in (
          select 'record:' || id from marks where tagId = new.id and deleted = 0
          union all select 'record:' || t.markId from record_tag_metadata t
            where exists (select 1 from json_each(t.tagIds) where value = new.id)
        );
      end;

-- src/db/marks.ts:436
alter table marks add column deleted integer default 0;

-- src/db/memories.ts:172 [dynamic]
alter table memories add column ${columnSql};

-- src/db/memories.ts:181
create table if not exists memories (
      id text primary key,
      content text not null,
      embedding text,
      category text not null check(category in ('preference', 'memory')),
      replaced_id text,
      access_count integer default 0,
      last_accessed_at integer,
      created_at integer not null,
      updated_at integer not null
    );

-- src/db/memories.ts:223
create index if not exists idx_memories_category on memories(category);

-- src/db/memories.ts:224
create index if not exists idx_memories_access_count on memories(access_count);

-- src/db/memories.ts:225
create index if not exists idx_memories_scope_status on memories(scope_type, scope_id, status);

-- src/db/memories.ts:226
create index if not exists idx_memories_conflict_key on memories(conflict_key);

-- src/db/memories.ts:227
create index if not exists idx_memories_updated_at on memories(updated_at desc);

-- src/db/memories.ts:233
create table if not exists memory_jobs (
      id integer primary key autoincrement,
      conversation_id integer not null,
      revision integer not null,
      status text not null,
      attempt_count integer not null default 0,
      error text,
      created_at integer not null,
      updated_at integer not null,
      unique(conversation_id, revision)
    );

-- src/db/memories.ts:245
create index if not exists idx_memory_jobs_status on memory_jobs(status, updated_at);

-- src/db/memory-policy.ts:20
create table if not exists memory_global_policy (
          id integer primary key check(id = 1),
          use_memories integer not null,
          generate_memories integer not null,
          exclude_external_context integer not null,
          generation_started_at integer not null default 0,
          defaults_version integer not null default 0,
          updated_at integer not null
        );

-- src/db/memory-policy.ts:32
alter table memory_global_policy add column generation_started_at integer not null default 0;

-- src/db/memory-policy.ts:39
alter table memory_global_policy add column defaults_version integer not null default 0;

-- src/db/notes.ts:21
create table if not exists notes (
      id integer primary key autoincrement,
      tagId integer not null,
      content text default null,
      locale text not null,
      count text not null,
      createdAt integer not null
    );

-- src/db/self-hosted-sync.ts:8
create table if not exists self_hosted_sync_profiles (
    id text primary key,
    server_url text not null,
    instance_id text,
    account_id text,
    device_id text,
    access_expires_at integer,
    state text not null default 'disconnected',
    insecure_http integer not null default 0,
    domain_toggles text not null default '{}',
    created_at integer not null,
    updated_at integer not null
  );

-- src/db/self-hosted-sync.ts:22
create unique index if not exists idx_self_hosted_sync_profiles_identity
    on self_hosted_sync_profiles(server_url, instance_id, account_id);

-- src/db/self-hosted-sync.ts:25
create table if not exists self_hosted_workspace_bindings (
    workspace_id text primary key,
    profile_id text not null references self_hosted_sync_profiles(id) on delete cascade,
    workspace_type text not null check(workspace_type in ('account-data', 'library')),
    local_root text,
    binding_state text not null default 'pending',
    access_mode text not null default 'read-write',
    sync_epoch text,
    bootstrap_id text,
    created_at integer not null,
    updated_at integer not null
  );

-- src/db/self-hosted-sync.ts:38
create unique index if not exists idx_self_hosted_workspace_bindings_profile_root
    on self_hosted_workspace_bindings(profile_id, local_root) where local_root is not null;

-- src/db/self-hosted-sync.ts:41
create table if not exists self_hosted_workspace_names (
    workspace_id text primary key references self_hosted_workspace_bindings(workspace_id) on delete cascade,
    name_ciphertext text not null,
    key_version integer not null
  );

-- src/db/self-hosted-sync.ts:47
create table if not exists self_hosted_workspace_keys (
    workspace_id text not null references self_hosted_workspace_bindings(workspace_id) on delete cascade,
    key_version integer not null,
    secure_storage_key text not null,
    created_at integer not null,
    primary key(workspace_id, key_version)
  );

-- src/db/self-hosted-sync.ts:55
create table if not exists self_hosted_object_mappings (
    workspace_id text not null references self_hosted_workspace_bindings(workspace_id) on delete cascade,
    object_id text not null,
    kind text not null,
    local_identity text not null,
    relative_path text,
    path_casefold text,
    content_hash text,
    blob_refs text not null default '[]',
    deleted_at integer,
    updated_at integer not null,
    primary key(workspace_id, object_id),
    unique(workspace_id, kind, local_identity)
  );

-- src/db/self-hosted-sync.ts:70
create unique index if not exists idx_self_hosted_object_mapping_path
    on self_hosted_object_mappings(workspace_id, path_casefold)
    where path_casefold is not null and deleted_at is null;

-- src/db/self-hosted-sync.ts:74
create table if not exists self_hosted_tag_identities (
    local_tag_id integer primary key,
    stable_id text not null unique
  );

-- src/db/self-hosted-sync.ts:79
create table if not exists self_hosted_revisions (
    workspace_id text not null,
    object_id text not null,
    revision text not null,
    sequence text not null,
    content_hash text not null,
    snapshot text,
    created_at integer not null,
    primary key(workspace_id, object_id, revision)
  );

-- src/db/self-hosted-sync.ts:90
create table if not exists self_hosted_local_changes (
    id integer primary key autoincrement,
    workspace_id text,
    domain text not null,
    local_key text not null,
    operation text not null check(operation in ('upsert', 'delete')),
    reason text not null,
    state text not null default 'pending',
    attempt_count integer not null default 0,
    next_attempt_at integer not null default 0,
    last_error_code text,
    created_at integer not null,
    updated_at integer not null
  );

-- src/db/self-hosted-sync.ts:105
create index if not exists idx_self_hosted_local_changes_pending
    on self_hosted_local_changes(state, domain, local_key, id);

-- src/db/self-hosted-sync.ts:108
create table if not exists self_hosted_outbox (
    command_id text primary key,
    workspace_id text not null,
    source_change_ids text not null,
    command_type text not null,
    payload text not null,
    state text not null default 'pending',
    attempt_count integer not null default 0,
    next_attempt_at integer not null default 0,
    last_error_code text,
    restore_local_snapshot integer not null default 0,
    created_at integer not null,
    updated_at integer not null
  );

-- src/db/self-hosted-sync.ts:123
create index if not exists idx_self_hosted_outbox_pending
    on self_hosted_outbox(state, next_attempt_at, created_at);

-- src/db/self-hosted-sync.ts:126
create table if not exists self_hosted_inbox (
    workspace_id text not null,
    event_id text not null,
    sequence text not null,
    payload text not null,
    state text not null default 'pending',
    received_at integer not null,
    applied_at integer,
    error_code text,
    primary key(workspace_id, event_id),
    unique(workspace_id, sequence)
  );

-- src/db/self-hosted-sync.ts:139
create index if not exists idx_self_hosted_inbox_pending
    on self_hosted_inbox(workspace_id, state, received_at);

-- src/db/self-hosted-sync.ts:142
create table if not exists self_hosted_cursors (
    workspace_id text primary key,
    pulled_sequence text not null default '0',
    applied_sequence text not null default '0',
    acknowledged_sequence text not null default '0',
    updated_at integer not null
  );

-- src/db/self-hosted-sync.ts:150
create table if not exists self_hosted_conflicts (
    id text primary key,
    workspace_id text not null,
    object_id text,
    conflict_type text not null,
    local_snapshot text,
    remote_snapshot text,
    base_snapshot text,
    local_copy_path text,
    state text not null default 'unresolved',
    created_at integer not null,
    resolved_at integer
  );

-- src/db/self-hosted-sync.ts:164
create index if not exists idx_self_hosted_conflicts_open
    on self_hosted_conflicts(state, created_at);

-- src/db/self-hosted-sync.ts:167
create table if not exists self_hosted_blob_uploads (
    workspace_id text not null,
    blob_id text not null,
    upload_id text,
    local_path text not null,
    expected_size text not null,
    ciphertext_hash text not null,
    uploaded_parts text not null default '[]',
    state text not null default 'pending',
    expires_at integer,
    updated_at integer not null,
    primary key(workspace_id, blob_id)
  );

-- src/db/self-hosted-sync.ts:181
create table if not exists self_hosted_file_journal (
    id integer primary key autoincrement,
    workspace_id text not null,
    operation text not null,
    object_id text,
    source_path text,
    target_path text,
    temp_path text,
    expected_hash text,
    state text not null default 'prepared',
    error_code text,
    created_at integer not null,
    updated_at integer not null
  );

-- src/db/self-hosted-sync.ts:196
create index if not exists idx_self_hosted_file_journal_recovery
    on self_hosted_file_journal(state, created_at);

-- src/db/self-hosted-sync.ts:199
create index if not exists idx_self_hosted_file_journal_received_move
    on self_hosted_file_journal(workspace_id, object_id) where operation = 'received-move';

-- src/db/self-hosted-sync.ts:202
create table if not exists self_hosted_received_folder_moves (
    workspace_id text not null,
    source_path text not null,
    target_path text not null,
    primary key(workspace_id, source_path)
  );

-- src/db/self-hosted-sync.ts:209
create table if not exists self_hosted_remote_objects (
    workspace_id text not null,
    object_id text not null,
    kind text not null,
    revision text not null,
    payload text not null,
    updated_at integer not null,
    primary key(workspace_id, object_id)
  );

-- src/db/self-hosted-sync.ts:219
create table if not exists self_hosted_yjs_updates (
    workspace_id text not null,
    document_id text not null,
    document_sequence text not null,
    object_id text,
    key_version integer,
    event_type text not null default 'update',
    update_id text,
    payload text not null,
    applied integer not null default 0,
    created_at integer not null,
    primary key(workspace_id, document_id, document_sequence)
  );

-- src/db/self-hosted-sync.ts:233
create table if not exists self_hosted_sync_context (
    id integer primary key check(id = 1),
    suppress_triggers integer not null default 0
  );

-- src/db/self-hosted-sync.ts:371
create index if not exists idx_self_hosted_local_changes_pending
     on self_hosted_local_changes(state, workspace_id, domain, local_key, id);

-- src/db/self-hosted-sync.ts:375
create index if not exists idx_self_hosted_outbox_ready
     on self_hosted_outbox(workspace_id, state, next_attempt_at, created_at);

-- src/db/self-hosted-sync.ts:387
alter table self_hosted_outbox add column restore_local_snapshot integer not null default 0;

-- src/db/self-hosted-sync.ts:390
alter table self_hosted_sync_profiles add column access_expires_at integer;

-- src/db/self-hosted-sync.ts:393
alter table self_hosted_local_changes add column workspace_id text;

-- src/db/self-hosted-sync.ts:401 [dynamic]
alter table self_hosted_local_changes add column ${name} ${definition};

-- src/db/self-hosted-sync.ts:404
create index if not exists idx_self_hosted_local_changes_retry
    on self_hosted_local_changes(state, workspace_id, next_attempt_at, attempt_count, id);

-- src/db/self-hosted-sync.ts:411
create trigger if not exists self_hosted_tag_identity_insert after insert on tags
    begin
      insert or ignore into self_hosted_tag_identities(local_tag_id, stable_id)
      values (NEW.id, lower(hex(randomblob(16))));
    end;

-- src/db/self-hosted-sync.ts:418
create trigger if not exists self_hosted_tag_identity_delete after delete on tags
    begin delete from self_hosted_tag_identities where local_tag_id = OLD.id; end;

-- src/db/self-hosted-sync.ts:425
alter table self_hosted_object_mappings add column blob_refs text not null default '[]';

-- src/db/self-hosted-sync.ts:434 [dynamic]
alter table self_hosted_yjs_updates add column ${name} ${definition};

-- src/db/self-hosted-sync.ts:455 [dynamic]
create trigger ${name}
          after ${event} on ${trigger.table}
          when (select suppress_triggers from self_hosted_sync_context where id = 1) = 0
          begin
            insert into self_hosted_local_changes(workspace_id, domain, local_key, operation, reason, created_at, updated_at)
            values (${ACTIVE_ACCOUNT_DATA_WORKSPACE}, '${trigger.domain}', ${key}, ${operation}, '${trigger.table}:${event}',
              cast((julianday('now') - 2440587.5) * 86400000 as integer), cast((julianday('now') - 2440587.5) * 86400000 as integer));
          end;

-- src/db/tags.ts:40
create table if not exists tags (
      id integer primary key autoincrement,
      name text not null,
      isLocked boolean DEFAULT false,
      isPin boolean DEFAULT false,
      sortOrder integer DEFAULT 0
    );

-- src/db/tags.ts:54
alter table tags add column sortOrder integer DEFAULT 0;

-- src/db/tags.ts:76
create trigger if not exists tags_trash_records_before_delete
    before delete on tags
    when coalesce(old.isLocked, 0) = 0
    begin
      update marks set
        tagId = case when tagId = old.id then coalesce((
          select cast(related.value as integer)
          from record_tag_metadata metadata, json_each(metadata.tagIds) related
          join tags available on available.id = related.value
          where metadata.markId = marks.id and related.value != old.id
          order by available.id limit 1
        ), (
          select id from tags where id != old.id order by isLocked desc, id limit 1
        )) else tagId end,
        deleted = 1,
        createdAt = case when deleted = 0
          then cast((julianday('now') - 2440587.5) * 86400000 as integer)
          else createdAt end
      where tagId = old.id or exists (
        select 1 from record_tag_metadata metadata, json_each(metadata.tagIds) related
        where metadata.markId = marks.id and related.value = old.id
      );

      update record_tag_metadata set
        tagIds = (select json_group_array(value) from json_each(tagIds) where value != old.id),
        updatedAt = cast((julianday('now') - 2440587.5) * 86400000 as integer)
      where exists (select 1 from json_each(tagIds) where value = old.id);
    end;

-- src/db/vector.ts:46
create table if not exists vector_documents (
      id integer primary key autoincrement,
      filename text not null,
      chunk_id integer not null,
      content text not null,
      embedding blob not null,
      updated_at integer not null,
      unique(filename, chunk_id)
    );

-- src/db/vector.ts:59
create index if not exists idx_vector_documents_filename
    on vector_documents(filename);

-- src/db/wiki.ts:17
create table if not exists wiki_sources (context_id text not null, stable_id text not null,
        source_key text not null, content_hash text not null, status text not null, revision_id text,
        version integer not null, payload text not null, primary key(context_id, stable_id));

-- src/db/wiki.ts:20
create table if not exists wiki_revisions (context_id text not null, id text not null,
        source_id text not null, input_hash text not null, output_hash text not null,
        payload text not null, primary key(context_id, id));

-- src/db/wiki.ts:23
create index if not exists wiki_revisions_input on wiki_revisions(context_id, input_hash, output_hash);

-- src/db/wiki.ts:24
create table if not exists wiki_pages (context_id text not null, id text not null,
        kind text not null, status text not null, payload text not null, primary key(context_id, id));

-- src/db/wiki.ts:26
create index if not exists wiki_pages_file_path on wiki_pages(context_id,json_extract(payload,'$.filePath'))
        where json_valid(payload);

-- src/db/wiki.ts:28
create table if not exists wiki_jobs (context_id text not null, id text not null,
        status text not null, ready_at integer not null, payload text not null, primary key(context_id, id));

-- src/db/wiki.ts:30
create table if not exists wiki_segments (context_id text not null, cache_key text not null,
        payload text not null, primary key(context_id, cache_key));

-- src/db/wiki.ts:32
create table if not exists wiki_meta (context_id text not null, key text not null,
        value text not null, primary key(context_id, key));

-- src/lib/bm25-disk.ts:13
CREATE TABLE IF NOT EXISTS workspaces (
    id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE,
    generation INTEGER NOT NULL DEFAULT 0, revision INTEGER NOT NULL DEFAULT 0
  );

-- src/lib/bm25-disk.ts:17
CREATE TABLE IF NOT EXISTS sources (
    id INTEGER PRIMARY KEY, workspace INTEGER NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
    name TEXT NOT NULL, signature TEXT NOT NULL, chunk_count INTEGER NOT NULL, term_count INTEGER NOT NULL,
    UNIQUE(workspace, name)
  );

-- src/lib/bm25-disk.ts:22
CREATE TABLE IF NOT EXISTS chunks (
    id INTEGER PRIMARY KEY, source INTEGER NOT NULL REFERENCES sources(id) ON DELETE CASCADE,
    ordinal INTEGER NOT NULL, length INTEGER NOT NULL, UNIQUE(source, ordinal)
  );

-- src/lib/bm25-disk.ts:27
CREATE TABLE IF NOT EXISTS bodies (
    chunk INTEGER PRIMARY KEY REFERENCES chunks(id) ON DELETE CASCADE, content TEXT NOT NULL
  );

-- src/lib/bm25-disk.ts:30
CREATE TABLE IF NOT EXISTS postings (
    workspace INTEGER NOT NULL, term TEXT NOT NULL,
    chunk INTEGER NOT NULL REFERENCES chunks(id) ON DELETE CASCADE, frequency INTEGER NOT NULL,
    PRIMARY KEY(workspace, term, chunk)
  ) WITHOUT ROWID;

-- src/lib/bm25-disk.ts:35
CREATE INDEX IF NOT EXISTS postings_by_chunk ON postings(chunk);

-- src/lib/bm25-disk.ts:36
CREATE TRIGGER IF NOT EXISTS reset_workspace AFTER UPDATE OF generation ON workspaces BEGIN
    DELETE FROM sources WHERE workspace = NEW.id;
  END;

-- src/lib/bm25-disk.ts:42
CREATE VIEW IF NOT EXISTS source_removal(workspace_name, generation, signatures)
    AS SELECT NULL, NULL, NULL WHERE 0;

-- src/lib/bm25-disk.ts:44 [dynamic]
CREATE TRIGGER IF NOT EXISTS remove_sources INSTEAD OF INSERT ON source_removal BEGIN
    SELECT CASE WHEN ${staleGeneration} OR EXISTS (
      SELECT 1 FROM json_each(NEW.signatures) AS old_source
      WHERE (SELECT signature FROM sources WHERE workspace = ${workspaceId} AND name = old_source.key)
        IS NOT old_source.value
    ) THEN RAISE(ABORT, '${writeConflict}') END;
    DELETE FROM sources WHERE workspace = ${workspaceId} AND name IN (SELECT key FROM json_each(NEW.signatures));
    UPDATE workspaces SET revision = revision + 1 WHERE id = ${workspaceId};
  END;

-- src/lib/wiki/context.ts:77
create table if not exists wiki_sync_identity(id text primary key,value text not null);

-- src/lib/wiki/pending-uploads.ts:42
create table if not exists wiki_pending_uploads(
    id integer primary key autoincrement, workspace text not null, target text not null,
    path text not null, hash text not null, base_hash text, is_index integer not null,
    manual_only integer not null default 0);
