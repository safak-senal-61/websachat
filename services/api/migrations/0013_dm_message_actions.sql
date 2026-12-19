-- Reply, edit, unsend (for everyone), and delete-for-me support in direct messages.

alter table messages
    add column if not exists reply_to_id uuid references messages (id) on delete set null
-- @@
alter table messages
    add column if not exists edited_at timestamptz
-- @@
alter table messages
    add column if not exists deleted_for uuid[] not null default '{}'
-- @@
create or replace function rpc_dm_thread(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare cid uuid := (a ->> 'conversation_id')::uuid; peer uuid;
begin
    if not exists (select 1 from conversation_members where conversation_id = cid and user_id = uid) then
        perform app_fail(404, 'Sohbet bulunamadı.');
    end if;
    select user_id into peer from conversation_members where conversation_id = cid and user_id <> uid limit 1;
    update conversation_members set last_read_at = now() where conversation_id = cid and user_id = uid;
    return jsonb_build_object('peer', app_pcard(peer), 'messages', (
        select coalesce(jsonb_agg(jsonb_build_object(
            'id', m.id,
            'body', m.body,
            'kind', m.kind,
            'media_id', m.media_id,
            'duration_ms', m.duration_ms,
            'waveform', m.waveform,
            'reply_to_id', m.reply_to_id,
            'reply_preview', (
                select left(r.body, 80) from messages r where r.id = m.reply_to_id
            ),
            'edited', m.edited_at is not null,
            'created_at', m.created_at,
            'mine', m.sender_id = uid
        ) order by m.created_at), '[]'::jsonb)
        from (
            select * from messages
            where conversation_id = cid
              and not (uid = any(deleted_for))
            order by created_at desc
            limit 100
        ) m));
end
$$
-- @@
create or replace function rpc_dm_send(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    cid uuid := (a ->> 'conversation_id')::uuid;
    txt text := btrim(coalesce(a ->> 'body', ''));
    k text := coalesce(nullif(a ->> 'kind', ''), 'text');
    mid uuid := nullif(a ->> 'media_id', '')::uuid;
    dur integer := nullif(a ->> 'duration_ms', '')::integer;
    wf jsonb := a -> 'waveform';
    rid uuid := nullif(a ->> 'reply_to_id', '')::uuid;
    peer uuid;
begin
    if not exists (select 1 from conversation_members where conversation_id = cid and user_id = uid) then
        perform app_fail(404, 'Sohbet bulunamadı.');
    end if;
    if k not in ('text', 'audio', 'image') then
        perform app_fail(422, 'Geçersiz mesaj türü.');
    end if;
    if k = 'text' and (char_length(txt) < 1 or char_length(txt) > 4000) then
        perform app_fail(422, 'Mesaj 1-4000 karakter olmalı.');
    end if;
    if k in ('audio', 'image') and mid is null then
        perform app_fail(422, 'Medya dosyası eksik.');
    end if;
    if mid is not null and not exists (
        select 1 from media_assets where id = mid and owner_id = uid and status = 'ready'
    ) then
        perform app_fail(422, 'Medya yüklemesi tamamlanmadı.');
    end if;
    select user_id into peer from conversation_members where conversation_id = cid and user_id <> uid limit 1;
    if app_is_blocked(uid, peer) then perform app_fail(403, 'Bu kullanıcıyla yazışamazsın.'); end if;
    if txt = '' and k = 'audio' then txt := '🎤 Sesli mesaj'; end if;
    if txt = '' and k = 'image' then txt := '📷 Fotoğraf'; end if;
    insert into messages (conversation_id, sender_id, body, kind, media_id, duration_ms, waveform, reply_to_id)
    values (cid, uid, txt, k, mid, dur, wf, rid);
    update conversation_members set last_read_at = now() where conversation_id = cid and user_id = uid;
    return rpc_dm_thread(uid, a);
end
$$
-- @@
create or replace function rpc_dm_edit(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    mid uuid := nullif(a ->> 'message_id', '')::uuid;
    txt text := btrim(coalesce(a ->> 'body', ''));
    cid uuid;
begin
    if char_length(txt) < 1 or char_length(txt) > 4000 then
        perform app_fail(422, 'Mesaj 1-4000 karakter olmalı.');
    end if;
    select conversation_id into cid from messages where id = mid and sender_id = uid and kind = 'text';
    if cid is null then perform app_fail(404, 'Düzenlenecek mesaj bulunamadı.'); end if;
    update messages set body = txt, edited_at = now() where id = mid;
    return jsonb_build_object('ok', true, 'conversation_id', cid);
end
$$
-- @@
create or replace function rpc_dm_unsend(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    mid uuid := nullif(a ->> 'message_id', '')::uuid;
    cid uuid;
begin
    select conversation_id into cid from messages where id = mid and sender_id = uid;
    if cid is null then perform app_fail(404, 'Geri çekilecek mesaj bulunamadı.'); end if;
    delete from messages where id = mid;
    return jsonb_build_object('ok', true, 'conversation_id', cid);
end
$$
-- @@
create or replace function rpc_dm_delete_for_me(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    mid uuid := nullif(a ->> 'message_id', '')::uuid;
    cid uuid;
begin
    select m.conversation_id into cid
    from messages m
    join conversation_members cm on cm.conversation_id = m.conversation_id and cm.user_id = uid
    where m.id = mid;
    if cid is null then perform app_fail(404, 'Mesaj bulunamadı.'); end if;
    update messages
    set deleted_for = array_append(deleted_for, uid)
    where id = mid and not (uid = any(deleted_for));
    return jsonb_build_object('ok', true, 'conversation_id', cid);
end
$$
-- @@
comment on function app_rpc(text, uuid, jsonb) is 'v12';
