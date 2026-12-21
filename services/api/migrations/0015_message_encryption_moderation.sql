-- Server-side direct-message encryption and moderation alerts.
--
-- Ciphertext is stored as `enc:v1:` followed by base64-encoded pgcrypto output.
-- The key is passed by the Worker from MESSAGE_ENCRYPTION_KEY and is never
-- written to the database. Empty keys preserve the old plaintext behaviour so
-- existing deployments keep working until the secret is configured.

create extension if not exists pgcrypto
-- @@
drop function if exists chat_encrypt(text, text)
-- @@
create or replace function chat_encrypt(body text, key text) returns text
language plpgsql as $$
begin
    if body is null then return null; end if;
    if coalesce(btrim(key), '') = '' then return body; end if;
    return 'enc:v1:' || encode(pgp_sym_encrypt(body, key, 'cipher-algo=aes256'), 'base64');
end
$$
-- @@
drop function if exists chat_decrypt(text, text)
-- @@
create or replace function chat_decrypt(body text, key text) returns text
language plpgsql as $$
begin
    if body is null then return null; end if;
    if left(body, 7) <> 'enc:v1:' then return body; end if;
    if coalesce(btrim(key), '') = '' then return null; end if;
    begin
        return pgp_sym_decrypt(decode(substr(body, 8), 'base64'), key);
    exception when others then
        return null;
    end;
end
$$
-- @@
-- Ciphertext is longer than plaintext. The application still validates the
-- visible message at 4000 characters; this wider limit is only for storage.
alter table messages drop constraint if exists messages_body_length
-- @@
alter table messages add constraint messages_body_length
    check (char_length(btrim(body)) between 1 and 20000)
-- @@
create table if not exists moderation_alerts (
    id uuid primary key default gen_random_uuid(),
    user_id uuid references profiles (id) on delete set null,
    source text not null default 'messages',
    category text not null,
    severity text not null default 'high' check (severity in ('low', 'medium', 'high', 'critical')),
    excerpt text not null default '',
    status text not null default 'open' check (status in ('open', 'resolved')),
    created_at timestamptz not null default now()
)
-- @@
create index if not exists moderation_alerts_created_idx
    on moderation_alerts (created_at desc)
-- @@
create index if not exists moderation_alerts_user_idx
    on moderation_alerts (user_id, created_at desc)
-- @@
-- Scans plaintext before it is encrypted, stores an admin alert and returns
-- whether the caller must reject the message. Keeping the alert in a separate
-- statement avoids losing it when the send itself is rejected.
create or replace function app_moderation_check(uid uuid, source text, body text) returns jsonb
language plpgsql as $$
declare
    clean text := btrim(coalesce(body, ''));
    category text;
    severity text;
    blocked boolean := false;
begin
    if char_length(clean) = 0 then
        return jsonb_build_object('blocked', false);
    end if;
    if clean ~* '\m(amk|amq|aq|orospu|oruspu|oç|oc|piç|pic|sik|siktir|sikeyim|sikik|sikim|yarrak|yarak|amcık|amcik|göt|götveren|ibne|puşt|pust|pezevenk|kahpe|kaltak|sürtük|surtuk|şerefsiz|serefsiz|namussuz|gerizekalı|gerizekali|embesil|aptal|salak|yavşak|yavsak)\M' then
        category := 'Küfür ve hakaret';
        severity := 'high';
        blocked := true;
    elsif clean ~* '\m(öldürürüm|oldururum|öldürür|oldurur|seni bulurum|seni gebertirim|gebertirim|seni bıçaklarım|seni bicaklarim|kafanı kırarım|kafani kirarim|vururum)\M' then
        category := 'Şiddet tehdidi';
        severity := 'high';
        blocked := true;
    end if;
    if category is not null then
        insert into moderation_alerts (user_id, source, category, severity, excerpt)
        values ((select id from profiles where id = uid), left(source, 40), category, severity, left(clean, 240));
    end if;
    return jsonb_build_object('blocked', blocked, 'category', category, 'severity', severity);
end
$$
-- @@
drop function if exists chat_send_message(uuid, uuid, text, text)
-- @@
create or replace function chat_send_message(
    cid uuid,
    uid uuid,
    txt text,
    key text
) returns table (id uuid, body text)
language plpgsql as $$
declare
    new_id uuid;
    clean text := btrim(coalesce(txt, ''));
begin
    if not exists (
        select 1 from conversation_members
        where conversation_id = cid and user_id = uid
    ) then
        perform app_fail(404, 'Sohbet bulunamadı.');
    end if;
    if char_length(clean) < 1 or char_length(clean) > 4000 then
        perform app_fail(422, 'Mesaj 1 ile 4000 karakter arasında olmalı.');
    end if;
    insert into messages (conversation_id, sender_id, body)
    values (cid, uid, chat_encrypt(clean, key))
    returning messages.id into new_id;
    return query select new_id, clean;
end
$$
-- @@
drop function if exists rpc_dm_list(uuid, jsonb)
-- @@
create or replace function rpc_dm_list(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare k text := coalesce(a ->> '_message_key', '');
begin
    return (select coalesce(jsonb_agg(x.j order by x.last_at desc nulls last), '[]'::jsonb) from (
        select
            (select max(m.created_at) from messages m where m.conversation_id = cm.conversation_id) as last_at,
            jsonb_build_object(
                'conversation_id', cm.conversation_id,
                'peer', app_pcard(o.user_id),
                'last', coalesce(chat_decrypt((select m.body from messages m where m.conversation_id = cm.conversation_id order by m.created_at desc limit 1), k), ''),
                'last_at', (select max(m.created_at) from messages m where m.conversation_id = cm.conversation_id),
                'unread', (select count(*) from messages m where m.conversation_id = cm.conversation_id
                           and m.sender_id <> uid and m.created_at > cm.last_read_at)) as j
        from conversation_members cm
        join conversation_members o on o.conversation_id = cm.conversation_id and o.user_id <> uid
        where cm.user_id = uid and not app_is_blocked(uid, o.user_id)
          and exists (select 1 from messages m where m.conversation_id = cm.conversation_id)) x);
end
$$
-- @@
drop function if exists rpc_dm_thread(uuid, jsonb)
-- @@
create or replace function rpc_dm_thread(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    cid uuid := (a ->> 'conversation_id')::uuid;
    k text := coalesce(a ->> '_message_key', '');
    peer uuid;
begin
    if not exists (select 1 from conversation_members where conversation_id = cid and user_id = uid) then
        perform app_fail(404, 'Sohbet bulunamadı.');
    end if;
    select user_id into peer from conversation_members where conversation_id = cid and user_id <> uid limit 1;
    update conversation_members set last_read_at = now() where conversation_id = cid and user_id = uid;
    return jsonb_build_object('peer', app_pcard(peer), 'messages', (
        select coalesce(jsonb_agg(jsonb_build_object(
            'id', m.id,
            'body', chat_decrypt(m.body, k),
            'kind', m.kind,
            'media_id', m.media_id,
            'duration_ms', m.duration_ms,
            'waveform', m.waveform,
            'reply_to_id', m.reply_to_id,
            'reply_preview', (
                select left(coalesce(chat_decrypt(r.body, k), ''), 80) from messages r where r.id = m.reply_to_id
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
drop function if exists rpc_dm_send(uuid, jsonb)
-- @@
create or replace function rpc_dm_send(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    cid uuid := (a ->> 'conversation_id')::uuid;
    txt text := btrim(coalesce(a ->> 'body', ''));
    k text := coalesce(nullif(a ->> 'kind', ''), 'text');
    key text := coalesce(a ->> '_message_key', '');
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
    values (cid, uid, chat_encrypt(txt, key), k, mid, dur, wf, rid);
    update conversation_members set last_read_at = now() where conversation_id = cid and user_id = uid;
    return rpc_dm_thread(uid, a);
end
$$
-- @@
drop function if exists rpc_dm_edit(uuid, jsonb)
-- @@
create or replace function rpc_dm_edit(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    mid uuid := nullif(a ->> 'message_id', '')::uuid;
    txt text := btrim(coalesce(a ->> 'body', ''));
    key text := coalesce(a ->> '_message_key', '');
    cid uuid;
begin
    if char_length(txt) < 1 or char_length(txt) > 4000 then
        perform app_fail(422, 'Mesaj 1-4000 karakter olmalı.');
    end if;
    select conversation_id into cid from messages where id = mid and sender_id = uid and kind = 'text';
    if cid is null then perform app_fail(404, 'Düzenlenecek mesaj bulunamadı.'); end if;
    update messages set body = chat_encrypt(txt, key), edited_at = now() where id = mid;
    return jsonb_build_object('ok', true, 'conversation_id', cid);
end
$$
-- @@
comment on function app_rpc(text, uuid, jsonb) is 'v14';
