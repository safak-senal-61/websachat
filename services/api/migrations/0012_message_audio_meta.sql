-- Store audio message duration and waveform peaks for WhatsApp-style playback.

alter table messages
    add column if not exists duration_ms integer
-- @@
alter table messages
    add column if not exists waveform jsonb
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
            'created_at', m.created_at,
            'mine', m.sender_id = uid
        ) order by m.created_at), '[]'::jsonb)
        from (select * from messages where conversation_id = cid order by created_at desc limit 100) m));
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
    insert into messages (conversation_id, sender_id, body, kind, media_id, duration_ms, waveform)
    values (cid, uid, txt, k, mid, dur, wf);
    update conversation_members set last_read_at = now() where conversation_id = cid and user_id = uid;
    return rpc_dm_thread(uid, a);
end
$$
-- @@
comment on function app_rpc(text, uuid, jsonb) is 'v11';
