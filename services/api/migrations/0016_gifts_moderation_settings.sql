-- Gift collection, richer notifications and user moderation appeals.
create index if not exists gift_sends_recipient_gift_idx
    on gift_sends (recipient_id, gift_id, created_at desc)
-- @@
-- Gift notifications already persist in `notifications` while a recipient is
-- offline. The app RPC now also returns the actor card so a gift notification
-- can open the sender profile and show a meaningful avatar.
create or replace function rpc_notifications(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
begin
    return jsonb_build_object(
        'unread', (select count(*) from notifications where user_id = uid and read_at is null),
        'items', (select coalesce(jsonb_agg(jsonb_build_object(
                         'id', n.id,
                         'kind', n.kind,
                         'body', n.body,
                         'ref', n.ref,
                         'actor_id', n.actor_id,
                         'actor', case when n.actor_id is null then null else app_pcard(n.actor_id) end,
                         'created_at', n.created_at,
                         'read', n.read_at is not null
                     ) order by n.created_at desc), '[]'::jsonb)
                  from (select * from notifications where user_id = uid order by created_at desc limit 50) n));
end
$$
-- @@
-- Received gifts are aggregated by catalogue id. The category is mapped to a
-- display rarity on the client; legacy rows without a gift id still match by
-- their stored name.
create or replace function rpc_gift_collection(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    target uuid := coalesce(nullif(a ->> 'user_id', '')::uuid, uid);
begin
    if target is null or not exists (select 1 from profiles where id = target) then
        perform app_fail(404, 'Profil bulunamadı.');
    end if;
    return (
        with received as (
            select
                coalesce(e ->> 'id', g.gift_id, lower(g.gift)) as gift_id,
                coalesce(e ->> 'name', g.gift) as name,
                coalesce(e ->> 'category', 'Sembol') as category,
                coalesce((e ->> 'cost')::int, g.cost) as cost,
                e ->> 'asset' as asset,
                sum(g.qty)::int as count
            from gift_sends g
            left join lateral (
                select value as e
                from jsonb_array_elements(app_gifts())
                where value ->> 'id' = g.gift_id
                   or lower(value ->> 'name') = lower(g.gift)
                limit 1
            ) gift on true
            where g.recipient_id = target
            group by 1, coalesce(e ->> 'name', g.gift), coalesce(e ->> 'category', 'Sembol'),
                     coalesce((e ->> 'cost')::int, g.cost), e ->> 'asset'
        )
        select jsonb_build_object(
            'user_id', target,
            'total_unique', (select count(*) from received),
            'total_received', (select coalesce(sum(count), 0) from received),
            'items', (select coalesce(jsonb_agg(jsonb_build_object(
                          'gift_id', gift_id,
                          'name', name,
                          'category', category,
                          'cost', cost,
                          'asset', asset,
                          'count', count
                      ) order by cost desc, count desc, name), '[]'::jsonb) from received)
        )
    );
end
$$
-- @@
create table if not exists moderation_appeals (
    id uuid primary key default gen_random_uuid(),
    alert_id uuid not null references moderation_alerts (id) on delete cascade,
    user_id uuid not null references profiles (id) on delete cascade,
    body text not null,
    status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
    reviewer_note text,
    reviewed_at timestamptz,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
)
-- @@
create unique index if not exists moderation_appeals_alert_user_idx
    on moderation_appeals (alert_id, user_id)
-- @@
create index if not exists moderation_appeals_user_created_idx
    on moderation_appeals (user_id, created_at desc)
-- @@
create index if not exists moderation_appeals_status_created_idx
    on moderation_appeals (status, created_at desc)
-- @@
create or replace function rpc_moderation_history(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
begin
    return jsonb_build_object(
        'items', (select coalesce(jsonb_agg(jsonb_build_object(
                          'id', x.id,
                          'source', x.source,
                          'category', x.category,
                          'severity', x.severity,
                          'excerpt', x.excerpt,
                          'status', x.status,
                          'created_at', x.created_at,
                          'appeal', case when x.appeal_id is null then null else jsonb_build_object(
                              'id', x.appeal_id,
                              'body', x.appeal_body,
                              'status', x.appeal_status,
                              'reviewer_note', x.reviewer_note,
                              'created_at', x.appeal_created_at,
                              'reviewed_at', x.reviewed_at
                          ) end
                      ) order by x.created_at desc), '[]'::jsonb)
                  from (
                      select al.id, al.source, al.category, al.severity, al.excerpt, al.status, al.created_at,
                             ap.id as appeal_id, ap.body as appeal_body, ap.status as appeal_status,
                             ap.reviewer_note, ap.created_at as appeal_created_at, ap.reviewed_at
                      from moderation_alerts al
                      left join moderation_appeals ap on ap.alert_id = al.id and ap.user_id = al.user_id
                      where al.user_id = uid
                      order by al.created_at desc
                      limit 50
                  ) x)
    );
end
$$
-- @@
create or replace function rpc_moderation_appeal(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    aid uuid := nullif(a ->> 'alert_id', '')::uuid;
    note text := btrim(coalesce(a ->> 'body', ''));
    existing moderation_appeals;
begin
    if aid is null or not exists (
        select 1 from moderation_alerts where id = aid and user_id = uid
    ) then
        perform app_fail(404, 'Moderasyon kaydı bulunamadı.');
    end if;
    if char_length(note) < 10 or char_length(note) > 1000 then
        perform app_fail(422, 'İtiraz metni 10-1000 karakter arasında olmalı.');
    end if;
    select * into existing from moderation_appeals where alert_id = aid and user_id = uid;
    if existing.id is not null and existing.status <> 'pending' then
        perform app_fail(409, 'Bu kayıt için itiraz zaten sonuçlandırılmış.');
    end if;
    insert into moderation_appeals (alert_id, user_id, body)
    values (aid, uid, note)
    on conflict (alert_id, user_id) do update
        set body = excluded.body, updated_at = now()
        where moderation_appeals.status = 'pending';
    return jsonb_build_object('ok', true, 'status', 'pending');
end
$$
-- @@
comment on function app_rpc(text, uuid, jsonb) is 'v15';
