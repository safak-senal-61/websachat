-- Elasticsearch-style fuzzy user search (pg_trgm), Azar matchmaking candidates,
-- and voice/media attachments in direct messages.

create extension if not exists pg_trgm
-- @@
create index if not exists profiles_search_name_trgm_idx
    on profiles using gin (display_name gin_trgm_ops)
-- @@
create index if not exists profiles_search_handle_trgm_idx
    on profiles using gin (handle gin_trgm_ops)
-- @@
alter table messages
    add column if not exists kind text not null default 'text'
-- @@
alter table messages
    drop constraint if exists messages_kind_valid
-- @@
alter table messages
    add constraint messages_kind_valid check (kind in ('text', 'audio', 'image'))
-- @@
alter table messages
    add column if not exists media_id uuid references media_assets (id) on delete set null
-- @@
create or replace function rpc_users_search(uid uuid, a jsonb) returns jsonb
language sql stable as $$
    with q as (
        select btrim(coalesce(a ->> 'q', '')) as term
    )
    select coalesce(jsonb_agg(item.j order by item.score desc, item.online desc, item.created_at desc), '[]'::jsonb)
    from (
        select
            p.created_at,
            (p.last_seen_at > now() - interval '3 minutes') as online,
            (
                case when (select term from q) = '' then 0.0
                     when lower(p.handle) = lower((select term from q)) then 10.0
                     when lower(p.handle) like lower((select term from q)) || '%' then 5.0
                     when lower(p.display_name) like lower((select term from q)) || '%' then 4.0
                     else 0.0
                end
                + greatest(
                    similarity(lower(p.display_name), lower((select term from q))),
                    similarity(lower(p.handle), lower((select term from q)))
                ) * 3.0
            ) as score,
            app_pcard(p.id) || jsonb_build_object(
                'bio', coalesce(p.bio, ''),
                'followed', exists (
                    select 1 from follows f where f.follower_id = uid and f.following_id = p.id
                ),
                'follower_count', (select count(*) from follows f where f.following_id = p.id)
            ) as j
        from profiles p
        where p.id <> uid
          and not app_is_blocked(uid, p.id)
          and (
              (select term from q) = ''
              or lower(p.display_name) like '%' || lower((select term from q)) || '%'
              or lower(p.handle) like '%' || lower((select term from q)) || '%'
              or similarity(lower(p.display_name), lower((select term from q))) > 0.15
              or similarity(lower(p.handle), lower((select term from q))) > 0.15
          )
        order by score desc, online desc, p.last_seen_at desc nulls last
        limit least(greatest(coalesce((a ->> 'limit')::integer, 30), 1), 60)
    ) item
$$
-- @@
create or replace function rpc_match_candidates(uid uuid, a jsonb) returns jsonb
language sql stable as $$
    select coalesce(jsonb_agg(item.j), '[]'::jsonb)
    from (
        select
            app_pcard(p.id) || jsonb_build_object(
                'bio', coalesce(p.bio, ''),
                'interests', coalesce(p.interests, '[]'::jsonb),
                'followed', exists (
                    select 1 from follows f where f.follower_id = uid and f.following_id = p.id
                )
            ) as j
        from profiles p
        where p.id <> uid
          and not app_is_blocked(uid, p.id)
        order by (p.last_seen_at > now() - interval '3 minutes') desc,
                 p.last_seen_at desc nulls last,
                 random()
        limit 25
    ) item
$$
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
    insert into messages (conversation_id, sender_id, body, kind, media_id)
    values (cid, uid, txt, k, mid);
    update conversation_members set last_read_at = now() where conversation_id = cid and user_id = uid;
    return rpc_dm_thread(uid, a);
end
$$
-- @@
comment on function app_rpc(text, uuid, jsonb) is 'v9';
