-- Gift hub, encrypted backups, notification routing, moderation metrics and
-- two-admin coin approvals.

alter table notifications add column if not exists channel text not null default 'system'
-- @@
create index if not exists notifications_user_channel_idx
    on notifications (user_id, channel, created_at desc)
-- @@
create table if not exists notification_preferences (
    user_id uuid primary key references profiles (id) on delete cascade,
    gifts boolean not null default true,
    messages boolean not null default true,
    calls boolean not null default true,
    social boolean not null default true,
    moderation boolean not null default true,
    updated_at timestamptz not null default now()
)
-- @@
create or replace function app_notification_channel(kind text) returns text
language sql immutable as $$
    select case lower(coalesce(kind, ''))
        when 'gift' then 'gifts'
        when 'message' then 'messages'
        when 'call' then 'calls'
        when 'like' then 'social'
        when 'comment' then 'social'
        when 'follow' then 'social'
        when 'friend' then 'social'
        when 'friend_request' then 'social'
        when 'moderation' then 'moderation'
        else 'system'
    end
$$
-- @@
create or replace function app_notify(target uuid, actor uuid, kind text, body text, ref text)
returns void language plpgsql as $$
declare
    ch text := app_notification_channel(kind);
begin
    if target is null or target = actor then return; end if;
    if ch <> 'system' and exists (
        select 1 from notification_preferences p
        where p.user_id = target and case ch
            when 'gifts' then not p.gifts
            when 'messages' then not p.messages
            when 'calls' then not p.calls
            when 'social' then not p.social
            when 'moderation' then not p.moderation
            else false
        end
    ) then return; end if;
    insert into notifications (user_id, actor_id, kind, body, ref, channel)
    values (target, actor, kind, body, ref, ch);
end
$$
-- @@
create or replace function rpc_notification_prefs(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    p notification_preferences;
begin
    insert into notification_preferences (user_id) values (uid)
    on conflict (user_id) do nothing;
    update notification_preferences set
        gifts = case when a ? 'gifts' then coalesce((a ->> 'gifts')::boolean, gifts) else gifts end,
        messages = case when a ? 'messages' then coalesce((a ->> 'messages')::boolean, messages) else messages end,
        calls = case when a ? 'calls' then coalesce((a ->> 'calls')::boolean, calls) else calls end,
        social = case when a ? 'social' then coalesce((a ->> 'social')::boolean, social) else social end,
        moderation = case when a ? 'moderation' then coalesce((a ->> 'moderation')::boolean, moderation) else moderation end,
        updated_at = now()
    where user_id = uid;
    select * into p from notification_preferences where user_id = uid;
    return jsonb_build_object(
        'gifts', p.gifts,
        'messages', p.messages,
        'calls', p.calls,
        'social', p.social,
        'moderation', p.moderation,
        'updated_at', p.updated_at
    );
end
$$
-- @@
create or replace function rpc_notifications(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
begin
    return jsonb_build_object(
        'unread', (select count(*) from notifications where user_id = uid and read_at is null),
        'items', (select coalesce(jsonb_agg(jsonb_build_object(
                         'id', n.id,
                         'kind', n.kind,
                         'channel', n.channel,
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
-- One generic message notification per conversation every two minutes keeps
-- the inbox useful without a row for every chat line.
create or replace function app_message_notification() returns trigger
language plpgsql as $$
declare
    peer uuid;
    preview text;
begin
    if left(coalesce(new.body, ''), 2) = '🎁' then return new; end if;
    select user_id into peer
    from conversation_members
    where conversation_id = new.conversation_id and user_id <> new.sender_id
    limit 1;
    if peer is null then return new; end if;
    if exists (
        select 1 from notifications
        where user_id = peer and kind = 'message'
          and ref = new.conversation_id::text
          and created_at > now() - interval '2 minutes'
    ) then return new; end if;
    preview := case when new.kind = 'audio' then 'Sesli mesaj'
                    when new.kind = 'image' then 'Fotoğraf'
                    else 'yeni mesaj' end;
    perform app_notify(peer, new.sender_id, 'message', app_name(new.sender_id) || ' sana ' || preview || ' gönderdi.', new.conversation_id::text);
    return new;
end
$$
-- @@
drop trigger if exists app_message_notification_trigger on messages
-- @@
create trigger app_message_notification_trigger
    after insert on messages
    for each row execute function app_message_notification()
-- @@
create or replace function rpc_call_notify(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    target uuid := nullif(a ->> 'to_user', '')::uuid;
    room text := left(coalesce(a ->> 'room', ''), 120);
begin
    if target is null or not exists (select 1 from profiles where id = target) then
        perform app_fail(404, 'Kullanıcı bulunamadı.');
    end if;
    if target = uid then perform app_fail(422, 'Kendini arayamazsın.'); end if;
    if app_is_blocked(uid, target) then perform app_fail(403, 'Bu kullanıcı aranamaz.'); end if;
    if not exists (
        select 1 from notifications
        where user_id = target and kind = 'call' and ref = room
          and created_at > now() - interval '1 minute'
    ) then
        perform app_notify(target, uid, 'call', app_name(uid) || ' seni arıyor.', room);
    end if;
    return jsonb_build_object('ok', true);
end
$$
-- @@
create table if not exists gift_seasons (
    id uuid primary key default gen_random_uuid(),
    slug text not null unique,
    title text not null,
    subtitle text not null default '',
    starts_at timestamptz not null,
    ends_at timestamptz not null,
    reward_gift_id text,
    active boolean not null default true,
    created_at timestamptz not null default now(),
    check (ends_at > starts_at)
)
-- @@
create table if not exists gift_season_items (
    season_id uuid not null references gift_seasons (id) on delete cascade,
    gift_id text not null,
    points integer not null default 1 check (points between 1 and 1000),
    primary key (season_id, gift_id)
)
-- @@
create table if not exists gift_wishlist (
    user_id uuid not null references profiles (id) on delete cascade,
    gift_id text not null,
    note text not null default '',
    created_at timestamptz not null default now(),
    primary key (user_id, gift_id)
)
-- @@
create table if not exists gift_collection_goals (
    id uuid primary key default gen_random_uuid(),
    slug text not null unique,
    title text not null,
    description text not null default '',
    target_unique integer not null check (target_unique between 1 and 10000),
    reward_coins integer not null default 0 check (reward_coins >= 0),
    season_id uuid references gift_seasons (id) on delete set null,
    active boolean not null default true,
    created_at timestamptz not null default now()
)
-- @@
create table if not exists gift_goal_claims (
    user_id uuid not null references profiles (id) on delete cascade,
    goal_id uuid not null references gift_collection_goals (id) on delete cascade,
    reward_coins integer not null default 0,
    claimed_at timestamptz not null default now(),
    primary key (user_id, goal_id)
)
-- @@
insert into gift_seasons (slug, title, subtitle, starts_at, ends_at, reward_gift_id)
values (
    'kis-isiklari-2026',
    'Kış Işıkları',
    'Sezon boyunca topladığın hediyeler koleksiyon hedeflerine sayılır.',
    '2026-12-01T00:00:00+03:00',
    '2027-01-31T23:59:59+03:00',
    'yildiz_koz'
)
on conflict (slug) do nothing
-- @@
insert into gift_season_items (season_id, gift_id, points)
select s.id, v.gift_id, v.points
from gift_seasons s
cross join (values
    ('gul', 1), ('kalp', 2), ('yildiz', 2), ('elmas', 3),
    ('pasta', 1), ('ayicik', 2), ('hediye', 2), ('sampanya', 3)
) as v(gift_id, points)
where s.slug = 'kis-isiklari-2026'
on conflict do nothing
-- @@
insert into gift_collection_goals (slug, title, description, target_unique, reward_coins)
values
    ('ilk-isiklar', 'İlk ışıklar', 'Koleksiyonunda 3 farklı hediye biriktir.', 3, 100),
    ('renkli-koleksiyon', 'Renkli koleksiyon', 'Koleksiyonunda 8 farklı hediye biriktir.', 8, 500),
    ('buyuk-sergi', 'Büyük sergi', 'Koleksiyonunda 15 farklı hediye biriktir.', 15, 1500)
on conflict (slug) do nothing
-- @@
insert into gift_collection_goals (slug, title, description, target_unique, reward_coins, season_id)
select 'kis-koleksiyoncusu', 'Kış koleksiyoncusu', 'Kış Işıkları sezonundaki 5 farklı hediyeyi topla.', 5, 750, s.id
from gift_seasons s
where s.slug = 'kis-isiklari-2026'
on conflict (slug) do nothing
-- @@
create or replace function app_gift_goal_progress(uid uuid, goal_id uuid) returns integer
language sql stable as $$
    select coalesce((
        select case
            when cg.season_id is null then (
                select count(distinct coalesce(g.gift_id, lower(g.gift)))::int
                from gift_sends g
                where g.recipient_id = uid
            )
            else (
                select count(distinct coalesce(g.gift_id, lower(g.gift)))::int
                from gift_sends g
                join gift_seasons s on s.id = cg.season_id
                where g.recipient_id = uid
                  and g.created_at between s.starts_at and s.ends_at
                  and exists (
                      select 1 from gift_season_items si
                      where si.season_id = s.id
                        and si.gift_id = coalesce(g.gift_id, lower(g.gift))
                  )
            )
        end
        from gift_collection_goals cg
        where cg.id = goal_id
    ), 0)
$$
-- @@
create or replace function rpc_gift_hub(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    season gift_seasons;
begin
    select * into season
    from gift_seasons
    where active and now() between starts_at and ends_at
    order by starts_at desc
    limit 1;

    return jsonb_build_object(
        'season', case when season.id is null then null else jsonb_build_object(
            'id', season.id,
            'slug', season.slug,
            'title', season.title,
            'subtitle', season.subtitle,
            'starts_at', season.starts_at,
            'ends_at', season.ends_at,
            'reward', (select e from jsonb_array_elements(app_gifts()) e
                       where e ->> 'id' = season.reward_gift_id limit 1),
            'items', (select coalesce(jsonb_agg(jsonb_build_object(
                          'gift_id', e ->> 'id',
                          'name', e ->> 'name',
                          'category', e ->> 'category',
                          'cost', (e ->> 'cost')::int,
                          'asset', e ->> 'asset',
                          'points', si.points
                      ) order by si.points desc, e ->> 'name'), '[]'::jsonb)
                      from gift_season_items si
                      join jsonb_array_elements(app_gifts()) e on e ->> 'id' = si.gift_id
                      where si.season_id = season.id),
            'target', (select count(*) from gift_season_items where season_id = season.id),
            'progress', (
                select jsonb_build_object(
                    'count', count(distinct coalesce(g.gift_id, lower(g.gift))),
                    'total', coalesce(sum(g.qty), 0),
                    'collected', coalesce(jsonb_agg(distinct coalesce(g.gift_id, lower(g.gift))), '[]'::jsonb)
                )
                from gift_sends g
                join gift_season_items si
                  on si.season_id = season.id
                 and si.gift_id = coalesce(g.gift_id, lower(g.gift))
                where g.recipient_id = uid
                  and g.created_at between season.starts_at and season.ends_at
            )
        ) end,
        'leaderboard', jsonb_build_object(
            'senders', (
                select coalesce(jsonb_agg(jsonb_build_object(
                    'user', app_pcard(x.id), 'score', x.score, 'count', x.count
                ) order by x.score desc), '[]'::jsonb)
                from (
                    select g.sender_id as id, sum(g.cost)::int as score, sum(g.qty)::int as count
                    from gift_sends g
                    where season.id is not null
                      and g.created_at between season.starts_at and season.ends_at
                    group by g.sender_id
                    order by score desc
                    limit 10
                ) x
            ),
            'receivers', (
                select coalesce(jsonb_agg(jsonb_build_object(
                    'user', app_pcard(x.id), 'score', x.score, 'count', x.count
                ) order by x.score desc), '[]'::jsonb)
                from (
                    select g.recipient_id as id, sum(g.cost)::int as score, sum(g.qty)::int as count
                    from gift_sends g
                    where season.id is not null
                      and g.created_at between season.starts_at and season.ends_at
                    group by g.recipient_id
                    order by score desc
                    limit 10
                ) x
            )
        ),
        'goals', (
            select coalesce(jsonb_agg(jsonb_build_object(
                'id', g.id,
                'slug', g.slug,
                'title', g.title,
                'description', g.description,
                'target', g.target_unique,
                'reward_coins', g.reward_coins,
                'progress', app_gift_goal_progress(uid, g.id),
                'claimed', exists (
                    select 1 from gift_goal_claims c
                    where c.user_id = uid and c.goal_id = g.id
                )
            ) order by g.target_unique, g.title), '[]'::jsonb)
            from gift_collection_goals g
            where g.active and (g.season_id is null or g.season_id = season.id)
        ),
        'wishlist', (
            select coalesce(jsonb_agg(jsonb_build_object(
                'gift_id', e ->> 'id',
                'name', e ->> 'name',
                'category', e ->> 'category',
                'cost', (e ->> 'cost')::int,
                'asset', e ->> 'asset',
                'note', w.note,
                'created_at', w.created_at
            ) order by w.created_at desc), '[]'::jsonb)
            from gift_wishlist w
            join jsonb_array_elements(app_gifts()) e on e ->> 'id' = w.gift_id
            where w.user_id = uid
        ),
        'catalog', app_gifts()
    );
end
$$
-- @@
create or replace function rpc_gift_wishlist_toggle(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    gid text := nullif(btrim(coalesce(a ->> 'gift_id', '')), '');
    note text := left(btrim(coalesce(a ->> 'note', '')), 160);
begin
    if gid is null or not exists (
        select 1 from jsonb_array_elements(app_gifts()) e where e ->> 'id' = gid
    ) then
        perform app_fail(422, 'Hediye bulunamadı.');
    end if;
    if exists (select 1 from gift_wishlist where user_id = uid and gift_id = gid) then
        delete from gift_wishlist where user_id = uid and gift_id = gid;
        return jsonb_build_object('wishlist', false, 'gift_id', gid);
    end if;
    insert into gift_wishlist (user_id, gift_id, note) values (uid, gid, note)
    on conflict (user_id, gift_id) do update set note = excluded.note;
    return jsonb_build_object('wishlist', true, 'gift_id', gid);
end
$$
-- @@
create or replace function rpc_gift_goal_claim(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    goal gift_collection_goals;
    progress integer;
    balance integer;
begin
    select * into goal from gift_collection_goals where id = nullif(a ->> 'goal_id', '')::uuid and active;
    if goal.id is null then perform app_fail(404, 'Koleksiyon hedefi bulunamadı.'); end if;
    if exists (select 1 from gift_goal_claims where user_id = uid and goal_id = goal.id) then
        perform app_fail(409, 'Bu hedefin ödülü zaten alındı.');
    end if;
    progress := app_gift_goal_progress(uid, goal.id);
    if progress < goal.target_unique then
        perform app_fail(422, 'Koleksiyon hedefi henüz tamamlanmadı.');
    end if;
    insert into gift_goal_claims (user_id, goal_id, reward_coins)
    values (uid, goal.id, goal.reward_coins);
    if goal.reward_coins > 0 then
        update profiles set coins = coins + goal.reward_coins where id = uid returning coins into balance;
        insert into coin_ledger (user_id, delta, reason, kind)
        values (uid, goal.reward_coins, 'Koleksiyon hedefi: ' || goal.title, 'gift_goal');
    else
        select coins into balance from profiles where id = uid;
    end if;
    return jsonb_build_object('ok', true, 'reward_coins', goal.reward_coins, 'coins', balance);
end
$$
-- @@
create table if not exists user_backups (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references profiles (id) on delete cascade,
    label text not null default 'Mobil yedek',
    payload text not null,
    encrypted boolean not null default false,
    byte_size integer not null default 0,
    created_at timestamptz not null default now()
)
-- @@
create index if not exists user_backups_user_created_idx
    on user_backups (user_id, created_at desc)
-- @@
create or replace function rpc_backup_create(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    data jsonb := a -> 'data';
    key text := coalesce(a ->> '_message_key', '');
    payload text;
    enc boolean;
    label text := left(coalesce(nullif(btrim(a ->> 'label'), ''), 'Mobil yedek'), 80);
    bid uuid;
begin
    if data is null or jsonb_typeof(data) <> 'object' then
        perform app_fail(422, 'Yedek verisi geçersiz.');
    end if;
    if octet_length(data::text) > 65536 then
        perform app_fail(422, 'Yedek verisi çok büyük.');
    end if;
    payload := chat_encrypt(data::text, key);
    if left(payload, 7) <> 'enc:v1:' then
        perform app_fail(503, 'Yedek şifreleme anahtarı yapılandırılmadı.');
    end if;
    enc := true;
    insert into user_backups (user_id, label, payload, encrypted, byte_size)
    values (uid, label, payload, enc, octet_length(data::text))
    returning id into bid;
    delete from user_backups
    where user_id = uid
      and id in (
          select id from (
              select id, row_number() over (order by created_at desc) as rn
              from user_backups where user_id = uid
          ) ranked
          where rn > 20
      );
    return jsonb_build_object('ok', true, 'id', bid, 'encrypted', enc, 'created_at', now());
end
$$
-- @@
create or replace function rpc_backup_list(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
begin
    return jsonb_build_object(
        'items', (select coalesce(jsonb_agg(jsonb_build_object(
                          'id', b.id,
                          'label', b.label,
                          'encrypted', b.encrypted,
                          'byte_size', b.byte_size,
                          'created_at', b.created_at
                      ) order by b.created_at desc), '[]'::jsonb)
                  from (select * from user_backups where user_id = uid order by created_at desc limit 20) b)
    );
end
$$
-- @@
create or replace function rpc_backup_restore(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    bid uuid := nullif(a ->> 'id', '')::uuid;
    key text := coalesce(a ->> '_message_key', '');
    b user_backups;
    plain text;
begin
    select * into b from user_backups where id = bid and user_id = uid;
    if b.id is null then perform app_fail(404, 'Yedek bulunamadı.'); end if;
    plain := chat_decrypt(b.payload, key);
    if plain is null then perform app_fail(409, 'Yedek bu hesapta çözülemedi.'); end if;
    return jsonb_build_object(
        'id', b.id,
        'label', b.label,
        'encrypted', b.encrypted,
        'created_at', b.created_at,
        'data', plain::jsonb
    );
end
$$
-- @@
create or replace function rpc_backup_delete(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    bid uuid := nullif(a ->> 'id', '')::uuid;
begin
    delete from user_backups where id = bid and user_id = uid;
    if not found then perform app_fail(404, 'Yedek bulunamadı.'); end if;
    return jsonb_build_object('ok', true);
end
$$
-- @@
alter table moderation_alerts add column if not exists first_response_at timestamptz
-- @@
alter table moderation_alerts add column if not exists resolved_at timestamptz
-- @@
create or replace function app_moderation_alert_response() returns trigger
language plpgsql as $$
begin
    if new.status = 'resolved' and old.status <> 'resolved' then
        new.first_response_at := coalesce(old.first_response_at, now());
        new.resolved_at := coalesce(old.resolved_at, now());
    end if;
    return new;
end
$$
-- @@
drop trigger if exists moderation_alert_response_trigger on moderation_alerts
-- @@
create trigger moderation_alert_response_trigger
    before update of status on moderation_alerts
    for each row execute function app_moderation_alert_response()
-- @@
create table if not exists moderation_appeal_templates (
    id uuid primary key default gen_random_uuid(),
    category text not null default '*',
    title text not null,
    body text not null,
    active boolean not null default true,
    created_at timestamptz not null default now()
)
-- @@
create unique index if not exists moderation_appeal_templates_category_title_idx
    on moderation_appeal_templates (category, title)
-- @@
insert into moderation_appeal_templates (category, title, body)
values
    ('*', 'Bağlam eksik', 'Mesajımın bağlamı incelenmeden değerlendirildiğini düşünüyorum. Konuşmanın önceki kısmındaki ifadelerle birlikte tekrar incelenmesini rica ediyorum.'),
    ('Küfür ve hakaret', 'Alıntı veya bağlam', 'İfadeyi doğrudan bir kişiye yönelik hakaret amacıyla kullanmadım; konuşma bağlamında alıntılanan bir sözdü. Kaydın bağlamıyla birlikte incelenmesini rica ediyorum.'),
    ('Şiddet tehdidi', 'Yanlış anlaşılma', 'Mesajım tehdit amacı taşımıyordu. İfadenin yanlış yorumlandığını düşünüyorum ve konuşma bağlamıyla birlikte yeniden değerlendirilmesini rica ediyorum.')
on conflict (category, title) do nothing
-- @@
create or replace function rpc_moderation_history(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    score integer;
    level text;
begin
    select coalesce(sum(case severity
        when 'critical' then 8
        when 'high' then 5
        when 'medium' then 3
        else 1 end), 0)::int
    into score
    from moderation_alerts
    where user_id = uid and created_at >= now() - interval '90 days';
    level := case when score >= 15 then 'yüksek' when score >= 6 then 'orta' else 'düşük' end;
    return jsonb_build_object(
        'violation_score', score,
        'violation_level', level,
        'templates', (select coalesce(jsonb_agg(jsonb_build_object(
                          'id', t.id,
                          'category', t.category,
                          'title', t.title,
                          'body', t.body
                      ) order by t.category, t.title), '[]'::jsonb)
                      from moderation_appeal_templates t where t.active),
        'items', (select coalesce(jsonb_agg(jsonb_build_object(
                          'id', x.id,
                          'source', x.source,
                          'category', x.category,
                          'severity', x.severity,
                          'excerpt', x.excerpt,
                          'status', x.status,
                          'created_at', x.created_at,
                          'resolved_at', x.resolved_at,
                          'response_minutes', case when x.resolved_at is null then null
                              else greatest(0, (extract(epoch from (x.resolved_at - x.created_at)) / 60)::int) end,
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
                      select al.id, al.source, al.category, al.severity, al.excerpt, al.status,
                             al.created_at, al.resolved_at,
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
create table if not exists admin_coin_requests (
    id uuid primary key default gen_random_uuid(),
    target_user uuid not null references profiles (id) on delete cascade,
    amount integer not null check (amount > 0),
    reason text not null,
    requested_by text not null,
    status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
    suspicious boolean not null default false,
    reviewed_by text,
    reviewed_at timestamptz,
    created_at timestamptz not null default now()
)
-- @@
create index if not exists admin_coin_requests_status_created_idx
    on admin_coin_requests (status, created_at desc)
-- @@
comment on function app_rpc(text, uuid, jsonb) is 'v16';
