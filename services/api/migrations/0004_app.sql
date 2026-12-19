-- Yankı application backend. Every client action is a SQL function reached
-- through `app_rpc(name, user_id, args)`; the Worker verifies the Supabase JWT
-- and passes the user id. Statements are separated by `-- @@` lines so the
-- Worker can apply them one by one over Neon's HTTP endpoint. Idempotent.

alter table profiles add column if not exists interests text[] not null default '{}'
-- @@
alter table profiles add column if not exists coins integer not null default 100
-- @@
alter table profiles add column if not exists xp integer not null default 0
-- @@
alter table profiles add column if not exists last_seen_at timestamptz
-- @@
alter table profiles add column if not exists daily_claim date
-- @@
create table if not exists friendships (
    u1 uuid not null references profiles (id) on delete cascade,
    u2 uuid not null references profiles (id) on delete cascade,
    requester uuid not null,
    status text not null default 'pending' check (status in ('pending', 'accepted')),
    created_at timestamptz not null default now(),
    primary key (u1, u2),
    check (u1 < u2)
)
-- @@
create table if not exists notifications (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references profiles (id) on delete cascade,
    actor_id uuid references profiles (id) on delete set null,
    kind text not null,
    body text not null,
    ref text,
    created_at timestamptz not null default now(),
    read_at timestamptz
)
-- @@
create index if not exists notifications_user_idx on notifications (user_id, created_at desc)
-- @@
create table if not exists rooms (
    id uuid primary key default gen_random_uuid(),
    owner_id uuid not null references profiles (id) on delete cascade,
    kind text not null default 'voice' check (kind in ('voice', 'live')),
    title text not null check (char_length(btrim(title)) between 1 and 80),
    description text not null default '',
    category text not null default 'Sohbet',
    capacity integer not null default 8 check (capacity between 1 and 50),
    chat_open boolean not null default true,
    is_public boolean not null default true,
    channel text,
    xp integer not null default 0,
    status text not null default 'open' check (status in ('open', 'closed')),
    created_at timestamptz not null default now(),
    closed_at timestamptz
)
-- @@
create index if not exists rooms_open_idx on rooms (status, kind, created_at desc)
-- @@
create table if not exists room_members (
    room_id uuid not null references rooms (id) on delete cascade,
    user_id uuid not null references profiles (id) on delete cascade,
    role text not null default 'listener' check (role in ('host', 'speaker', 'listener')),
    hand boolean not null default false,
    joined_at timestamptz not null default now(),
    last_seen_at timestamptz not null default now(),
    left_at timestamptz,
    primary key (room_id, user_id)
)
-- @@
create table if not exists room_messages (
    id uuid primary key default gen_random_uuid(),
    room_id uuid not null references rooms (id) on delete cascade,
    user_id uuid references profiles (id) on delete set null,
    body text not null check (char_length(btrim(body)) between 1 and 500),
    system boolean not null default false,
    created_at timestamptz not null default now()
)
-- @@
create index if not exists room_messages_idx on room_messages (room_id, created_at)
-- @@
create table if not exists coin_ledger (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references profiles (id) on delete cascade,
    delta integer not null,
    reason text not null,
    created_at timestamptz not null default now()
)
-- @@
create index if not exists coin_ledger_idx on coin_ledger (user_id, created_at desc)
-- @@
create table if not exists gift_sends (
    id uuid primary key default gen_random_uuid(),
    sender_id uuid not null references profiles (id) on delete cascade,
    recipient_id uuid not null references profiles (id) on delete cascade,
    room_id uuid references rooms (id) on delete set null,
    gift text not null,
    qty integer not null,
    cost integer not null,
    created_at timestamptz not null default now()
)
-- @@
create table if not exists blocks (
    user_id uuid not null references profiles (id) on delete cascade,
    blocked_id uuid not null references profiles (id) on delete cascade,
    created_at timestamptz not null default now(),
    primary key (user_id, blocked_id)
)
-- @@
create table if not exists reports (
    id uuid primary key default gen_random_uuid(),
    reporter_id uuid not null references profiles (id) on delete cascade,
    target_user uuid,
    kind text not null,
    reason text not null,
    details text not null default '',
    created_at timestamptz not null default now()
)
-- @@
create or replace function app_fail(code integer, msg text) returns void
language plpgsql as $$
begin
    raise exception 'E%:%', code, msg using errcode = 'P0001';
end
$$
-- @@
create or replace function app_touch(uid uuid) returns void
language plpgsql as $$
begin
    insert into profiles (id, handle, display_name, last_seen_at)
    values (uid, 'u' || substr(replace(uid::text, '-', ''), 1, 10), 'Websachat üyesi', now())
    on conflict (id) do update set last_seen_at = now();
end
$$
-- @@
create or replace function app_level(xp integer) returns integer
language sql immutable as $$ select 1 + xp / 100 $$
-- @@
create or replace function app_pcard(pid uuid) returns jsonb
language sql stable as $$
    select jsonb_build_object(
        'id', p.id, 'handle', p.handle, 'name', p.display_name, 'bio', coalesce(p.bio, ''),
        'level', app_level(p.xp),
        'online', coalesce(p.last_seen_at > now() - interval '2 minutes', false))
    from profiles p where p.id = pid
$$
-- @@
create or replace function app_notify(target uuid, actor uuid, kind text, body text, ref text)
returns void language plpgsql as $$
begin
    if target is null or target = actor then return; end if;
    insert into notifications (user_id, actor_id, kind, body, ref) values (target, actor, kind, body, ref);
end
$$
-- @@
create or replace function app_is_blocked(x uuid, y uuid) returns boolean
language sql stable as $$
    select exists (select 1 from blocks where (user_id = x and blocked_id = y) or (user_id = y and blocked_id = x))
$$
-- @@
create or replace function app_name(uid uuid) returns text
language sql stable as $$ select display_name from profiles where id = uid $$
-- @@
create or replace function rpc_me(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare r jsonb;
begin
    select jsonb_build_object(
        'id', p.id, 'handle', p.handle, 'name', p.display_name, 'bio', coalesce(p.bio, ''),
        'interests', to_jsonb(p.interests), 'coins', p.coins, 'level', app_level(p.xp), 'xp', p.xp,
        'posts', (select count(*) from posts x where x.author_id = p.id and x.status = 'published'),
        'followers', (select count(*) from follows f where f.following_id = p.id),
        'following', (select count(*) from follows f where f.follower_id = p.id),
        'rooms', (select coalesce(jsonb_agg(jsonb_build_object('id', r.id, 'title', r.title, 'level', 1 + r.xp / 100)), '[]'::jsonb)
                  from rooms r where r.owner_id = p.id and r.status = 'open'))
    into r from profiles p where p.id = uid;
    return r;
end
$$
-- @@
create or replace function rpc_profile_get(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare pid uuid; r jsonb;
begin
    pid := coalesce((a ->> 'user_id')::uuid, (select id from profiles where handle = lower(a ->> 'handle')));
    if pid is null then perform app_fail(404, 'Profil bulunamadı.'); end if;
    select jsonb_build_object(
        'id', p.id, 'handle', p.handle, 'name', p.display_name, 'bio', coalesce(p.bio, ''),
        'interests', to_jsonb(p.interests), 'level', app_level(p.xp),
        'posts', (select count(*) from posts x where x.author_id = p.id and x.status = 'published'),
        'followers', (select count(*) from follows f where f.following_id = p.id),
        'following', (select count(*) from follows f where f.follower_id = p.id),
        'followed', exists (select 1 from follows f where f.follower_id = uid and f.following_id = p.id),
        'blocked', exists (select 1 from blocks b where b.user_id = uid and b.blocked_id = p.id),
        'online', coalesce(p.last_seen_at > now() - interval '2 minutes', false))
    into r from profiles p where p.id = pid;
    return r;
end
$$
-- @@
create or replace function rpc_profile_update(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare nm text; hd text; bi text;
begin
    nm := nullif(btrim(a ->> 'name'), '');
    hd := nullif(lower(btrim(replace(coalesce(a ->> 'handle', ''), '@', ''))), '');
    bi := a ->> 'bio';
    if nm is not null and char_length(nm) > 80 then perform app_fail(422, 'Ad en fazla 80 karakter olabilir.'); end if;
    if hd is not null and hd !~ '^[a-z0-9_]{3,30}$' then
        perform app_fail(422, 'Kullanıcı adı 3-30 karakter; harf, rakam ve alt çizgi içerebilir.');
    end if;
    if bi is not null and char_length(bi) > 300 then perform app_fail(422, 'Biyografi en fazla 300 karakter olabilir.'); end if;
    begin
        update profiles set
            display_name = coalesce(nm, display_name),
            handle = coalesce(hd, handle),
            bio = case when a ? 'bio' then bi else bio end,
            interests = case when a ? 'interests'
                then coalesce(array(select jsonb_array_elements_text(a -> 'interests')), '{}') else interests end,
            updated_at = now()
        where id = uid;
    exception when unique_violation then
        perform app_fail(409, 'Bu kullanıcı adı alınmış.');
    end;
    return rpc_me(uid, '{}'::jsonb);
end
$$
-- @@
create or replace function app_post_json(pid uuid, uid uuid) returns jsonb
language sql stable as $$
    select jsonb_build_object(
        'id', p.id, 'body', coalesce(p.caption, ''), 'created_at', p.created_at,
        'author', app_pcard(p.author_id),
        'likes', (select count(*) from post_likes l where l.post_id = p.id),
        'comments', (select count(*) from comments c where c.post_id = p.id and c.status = 'visible'),
        'liked', exists (select 1 from post_likes l where l.post_id = p.id and l.user_id = uid))
    from posts p where p.id = pid
$$
-- @@
create or replace function rpc_feed(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare r jsonb; mode text := coalesce(a ->> 'mode', 'foryou');
begin
    select coalesce(jsonb_agg(app_post_json(x.id, uid) order by x.created_at desc), '[]'::jsonb) into r from (
        select p.id, p.created_at from posts p
        where p.status = 'published' and p.visibility = 'public'
          and not app_is_blocked(uid, p.author_id)
          and (mode <> 'following' or p.author_id = uid
               or exists (select 1 from follows f where f.follower_id = uid and f.following_id = p.author_id))
        order by p.created_at desc limit 50) x;
    return r;
end
$$
-- @@
create or replace function rpc_posts_by(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare r jsonb; pid uuid := coalesce((a ->> 'user_id')::uuid, uid);
begin
    select coalesce(jsonb_agg(app_post_json(x.id, uid) order by x.created_at desc), '[]'::jsonb) into r from (
        select p.id, p.created_at from posts p
        where p.author_id = pid and p.status = 'published' order by p.created_at desc limit 30) x;
    return r;
end
$$
-- @@
create or replace function rpc_post_create(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare txt text := btrim(coalesce(a ->> 'body', '')); pid uuid;
begin
    if char_length(txt) < 1 then perform app_fail(422, 'Gönderi boş olamaz.'); end if;
    if char_length(txt) > 2200 then perform app_fail(422, 'Gönderi en fazla 2200 karakter olabilir.'); end if;
    insert into posts (author_id, caption) values (uid, txt) returning id into pid;
    update profiles set xp = xp + 5 where id = uid;
    return app_post_json(pid, uid);
end
$$
-- @@
create or replace function rpc_post_like(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare pid uuid := (a ->> 'post_id')::uuid; owner uuid; had boolean; n integer;
begin
    select author_id into owner from posts where id = pid and status = 'published';
    if owner is null then perform app_fail(404, 'Gönderi bulunamadı.'); end if;
    delete from post_likes where post_id = pid and user_id = uid;
    get diagnostics n = row_count; had := n > 0;
    if not had then
        insert into post_likes (post_id, user_id) values (pid, uid);
        perform app_notify(owner, uid, 'like', app_name(uid) || ' gönderini beğendi.', pid::text);
    end if;
    return app_post_json(pid, uid);
end
$$
-- @@
create or replace function rpc_post_get(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare pid uuid := (a ->> 'post_id')::uuid;
begin
    if not exists (select 1 from posts where id = pid and status = 'published') then
        perform app_fail(404, 'Gönderi bulunamadı.');
    end if;
    return app_post_json(pid, uid) || jsonb_build_object('comment_list', (
        select coalesce(jsonb_agg(jsonb_build_object(
            'id', c.id, 'body', c.body, 'created_at', c.created_at, 'author', app_pcard(c.author_id))
            order by c.created_at desc), '[]'::jsonb)
        from comments c where c.post_id = pid and c.status = 'visible'));
end
$$
-- @@
create or replace function rpc_comment_add(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare pid uuid := (a ->> 'post_id')::uuid; txt text := btrim(coalesce(a ->> 'body', '')); owner uuid;
begin
    select author_id into owner from posts where id = pid and status = 'published';
    if owner is null then perform app_fail(404, 'Gönderi bulunamadı.'); end if;
    if char_length(txt) < 1 or char_length(txt) > 1000 then perform app_fail(422, 'Yorum 1-1000 karakter olmalı.'); end if;
    insert into comments (post_id, author_id, body) values (pid, uid, txt);
    perform app_notify(owner, uid, 'comment', app_name(uid) || ' gönderine yorum yaptı.', pid::text);
    update profiles set xp = xp + 2 where id = uid;
    return rpc_post_get(uid, jsonb_build_object('post_id', pid));
end
$$
-- @@
create or replace function app_rel(uid uuid, other uuid) returns text
language sql stable as $$
    select coalesce((select case when f.status = 'accepted' then 'friend'
                                 when f.requester = uid then 'sent' else 'received' end
                     from friendships f where f.u1 = least(uid, other) and f.u2 = greatest(uid, other)), 'none')
$$
-- @@
create or replace function rpc_people(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare q text := btrim(coalesce(a ->> 'q', ''));
begin
    return (select coalesce(jsonb_agg(app_pcard(x.id) || jsonb_build_object(
                'relation', app_rel(uid, x.id),
                'followed', exists (select 1 from follows f where f.follower_id = uid and f.following_id = x.id))), '[]'::jsonb)
            from (select p.id from profiles p
                  where p.id <> uid and not app_is_blocked(uid, p.id)
                    and (q = '' or p.handle ilike '%' || replace(q, '@', '') || '%' or p.display_name ilike '%' || q || '%')
                  order by p.last_seen_at desc nulls last limit 30) x);
end
$$
-- @@
create or replace function rpc_follow_toggle(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare t uuid := (a ->> 'user_id')::uuid; had boolean; n integer;
begin
    if t = uid then perform app_fail(422, 'Kendini takip edemezsin.'); end if;
    if not exists (select 1 from profiles where id = t) then perform app_fail(404, 'Kullanıcı bulunamadı.'); end if;
    delete from follows where follower_id = uid and following_id = t;
    get diagnostics n = row_count; had := n > 0;
    if not had then
        insert into follows (follower_id, following_id) values (uid, t);
        perform app_notify(t, uid, 'follow', app_name(uid) || ' seni takip etmeye başladı.', uid::text);
    end if;
    return jsonb_build_object('followed', not had);
end
$$
-- @@
create or replace function rpc_friends(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
begin
    return jsonb_build_object(
        'friends', (select coalesce(jsonb_agg(app_pcard(o) order by (select last_seen_at from profiles where id = o) desc nulls last), '[]'::jsonb)
            from (select case when f.u1 = uid then f.u2 else f.u1 end as o from friendships f
                  where (f.u1 = uid or f.u2 = uid) and f.status = 'accepted') s),
        'requests', (select coalesce(jsonb_agg(app_pcard(f.requester)), '[]'::jsonb)
            from friendships f where (f.u1 = uid or f.u2 = uid) and f.status = 'pending' and f.requester <> uid),
        'sent', (select coalesce(jsonb_agg(app_pcard(case when f.u1 = uid then f.u2 else f.u1 end)), '[]'::jsonb)
            from friendships f where (f.u1 = uid or f.u2 = uid) and f.status = 'pending' and f.requester = uid),
        'suggestions', (select coalesce(jsonb_agg(app_pcard(p.id)), '[]'::jsonb) from (
            select p.id from profiles p where p.id <> uid and not app_is_blocked(uid, p.id)
              and not exists (select 1 from friendships f where f.u1 = least(uid, p.id) and f.u2 = greatest(uid, p.id))
            order by p.last_seen_at desc nulls last limit 15) p));
end
$$
-- @@
create or replace function rpc_friend_request(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare t uuid := (a ->> 'user_id')::uuid; st text;
begin
    if t = uid then perform app_fail(422, 'Kendine istek gönderemezsin.'); end if;
    if not exists (select 1 from profiles where id = t) then perform app_fail(404, 'Kullanıcı bulunamadı.'); end if;
    if app_is_blocked(uid, t) then perform app_fail(403, 'Bu kullanıcıyla etkileşim kuramazsın.'); end if;
    select status into st from friendships where u1 = least(uid, t) and u2 = greatest(uid, t);
    if st = 'accepted' then return jsonb_build_object('relation', 'friend'); end if;
    if st = 'pending' then
        update friendships set status = 'accepted'
        where u1 = least(uid, t) and u2 = greatest(uid, t) and requester = t;
        if found then
            perform app_notify(t, uid, 'friend', app_name(uid) || ' arkadaşlık isteğini kabul etti.', uid::text);
            return jsonb_build_object('relation', 'friend');
        end if;
        return jsonb_build_object('relation', 'sent');
    end if;
    insert into friendships (u1, u2, requester) values (least(uid, t), greatest(uid, t), uid);
    perform app_notify(t, uid, 'friend_request', app_name(uid) || ' sana arkadaşlık isteği gönderdi.', uid::text);
    return jsonb_build_object('relation', 'sent');
end
$$
-- @@
create or replace function rpc_friend_respond(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare t uuid := (a ->> 'user_id')::uuid; ok boolean := coalesce((a ->> 'accept')::boolean, false);
begin
    if ok then
        update friendships set status = 'accepted'
        where u1 = least(uid, t) and u2 = greatest(uid, t) and status = 'pending' and requester = t;
        if not found then perform app_fail(404, 'İstek bulunamadı.'); end if;
        perform app_notify(t, uid, 'friend', app_name(uid) || ' arkadaşlık isteğini kabul etti.', uid::text);
    else
        delete from friendships where u1 = least(uid, t) and u2 = greatest(uid, t) and status = 'pending';
    end if;
    return jsonb_build_object('ok', true);
end
$$
-- @@
create or replace function rpc_friend_remove(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare t uuid := (a ->> 'user_id')::uuid;
begin
    delete from friendships where u1 = least(uid, t) and u2 = greatest(uid, t);
    return jsonb_build_object('ok', true);
end
$$
-- @@
create or replace function app_dm_conv(x uuid, y uuid) returns uuid
language plpgsql as $$
declare cid uuid;
begin
    select m1.conversation_id into cid
    from conversation_members m1 join conversation_members m2 on m1.conversation_id = m2.conversation_id
    where m1.user_id = x and m2.user_id = y limit 1;
    if cid is null then
        insert into conversations default values returning id into cid;
        insert into conversation_members (conversation_id, user_id) values (cid, x), (cid, y);
    end if;
    return cid;
end
$$
-- @@
create or replace function rpc_dm_open(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare t uuid := (a ->> 'user_id')::uuid;
begin
    if t = uid then perform app_fail(422, 'Kendinle sohbet açamazsın.'); end if;
    if not exists (select 1 from profiles where id = t) then perform app_fail(404, 'Kullanıcı bulunamadı.'); end if;
    if app_is_blocked(uid, t) then perform app_fail(403, 'Bu kullanıcıyla yazışamazsın.'); end if;
    return jsonb_build_object('conversation_id', app_dm_conv(uid, t), 'peer', app_pcard(t));
end
$$
-- @@
create or replace function rpc_dm_list(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
begin
    return (select coalesce(jsonb_agg(x.j order by x.last_at desc nulls last), '[]'::jsonb) from (
        select
            (select max(m.created_at) from messages m where m.conversation_id = cm.conversation_id) as last_at,
            jsonb_build_object(
                'conversation_id', cm.conversation_id,
                'peer', app_pcard(o.user_id),
                'last', coalesce((select m.body from messages m where m.conversation_id = cm.conversation_id order by m.created_at desc limit 1), ''),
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
        select coalesce(jsonb_agg(jsonb_build_object('id', m.id, 'body', m.body, 'created_at', m.created_at,
                                                     'mine', m.sender_id = uid) order by m.created_at), '[]'::jsonb)
        from (select * from messages where conversation_id = cid order by created_at desc limit 100) m));
end
$$
-- @@
create or replace function rpc_dm_send(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare cid uuid := (a ->> 'conversation_id')::uuid; txt text := btrim(coalesce(a ->> 'body', '')); peer uuid;
begin
    if not exists (select 1 from conversation_members where conversation_id = cid and user_id = uid) then
        perform app_fail(404, 'Sohbet bulunamadı.');
    end if;
    if char_length(txt) < 1 or char_length(txt) > 4000 then perform app_fail(422, 'Mesaj 1-4000 karakter olmalı.'); end if;
    select user_id into peer from conversation_members where conversation_id = cid and user_id <> uid limit 1;
    if app_is_blocked(uid, peer) then perform app_fail(403, 'Bu kullanıcıyla yazışamazsın.'); end if;
    insert into messages (conversation_id, sender_id, body) values (cid, uid, txt);
    update conversation_members set last_read_at = now() where conversation_id = cid and user_id = uid;
    return rpc_dm_thread(uid, a);
end
$$
-- @@
create or replace function rpc_notifications(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
begin
    return jsonb_build_object(
        'unread', (select count(*) from notifications where user_id = uid and read_at is null),
        'items', (select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'kind', n.kind, 'body', n.body, 'ref', n.ref,
                         'created_at', n.created_at, 'read', n.read_at is not null) order by n.created_at desc), '[]'::jsonb)
                  from (select * from notifications where user_id = uid order by created_at desc limit 50) n));
end
$$
-- @@
create or replace function rpc_notifications_read(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
begin
    update notifications set read_at = now() where user_id = uid and read_at is null;
    return jsonb_build_object('ok', true);
end
$$
-- @@
create or replace function app_room_json(rid uuid) returns jsonb
language sql stable as $$
    select jsonb_build_object(
        'id', r.id, 'kind', r.kind, 'title', r.title, 'description', r.description, 'category', r.category,
        'capacity', r.capacity, 'chat_open', r.chat_open, 'is_public', r.is_public, 'channel', r.channel,
        'status', r.status, 'xp', r.xp, 'level', 1 + r.xp / 100, 'created_at', r.created_at,
        'owner', app_pcard(r.owner_id),
        'listeners', (select count(*) from room_members m where m.room_id = r.id and m.left_at is null
                      and m.last_seen_at > now() - interval '90 seconds'))
    from rooms r where r.id = rid
$$
-- @@
create or replace function rpc_room_create(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare rid uuid; k text := coalesce(a ->> 'kind', 'voice'); ttl text := btrim(coalesce(a ->> 'title', ''));
begin
    if k not in ('voice', 'live') then perform app_fail(422, 'Geçersiz oda türü.'); end if;
    if char_length(ttl) < 1 then perform app_fail(422, 'Oda adı gerekli.'); end if;
    update rooms set status = 'closed', closed_at = now() where owner_id = uid and status = 'open';
    insert into rooms (owner_id, kind, title, description, category, capacity, chat_open, is_public, channel)
    values (uid, k, left(ttl, 80), left(coalesce(a ->> 'description', ''), 300), coalesce(nullif(a ->> 'category', ''), 'Sohbet'),
            coalesce((a ->> 'capacity')::int, 8), coalesce((a ->> 'chat_open')::boolean, true),
            coalesce((a ->> 'is_public')::boolean, true), nullif(a ->> 'channel', ''))
    returning id into rid;
    insert into room_members (room_id, user_id, role) values (rid, uid, 'host');
    return app_room_json(rid);
end
$$
-- @@
create or replace function rpc_room_attach(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare rid uuid := (a ->> 'room_id')::uuid;
begin
    update rooms set channel = a ->> 'channel' where id = rid and owner_id = uid;
    if not found then perform app_fail(403, 'Bu oda sana ait değil.'); end if;
    return app_room_json(rid);
end
$$
-- @@
create or replace function rpc_rooms(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare k text := coalesce(a ->> 'kind', 'voice'); q text := btrim(coalesce(a ->> 'q', '')); c text := nullif(a ->> 'category', '');
begin
    return (select coalesce(jsonb_agg(app_room_json(x.id) order by x.hot desc, x.created_at desc), '[]'::jsonb) from (
        select r.id, r.created_at,
               (select count(*) from room_members m where m.room_id = r.id and m.left_at is null
                and m.last_seen_at > now() - interval '90 seconds') as hot
        from rooms r
        where r.status = 'open' and r.kind = k and r.is_public
          and r.created_at > now() - interval '12 hours'
          and exists (select 1 from room_members h where h.room_id = r.id and h.role = 'host' and h.left_at is null
                      and h.last_seen_at > now() - interval '3 minutes')
          and not app_is_blocked(uid, r.owner_id)
          and (q = '' or r.title ilike '%' || q || '%' or r.category ilike '%' || q || '%')
          and (c is null or r.category = c)
        order by hot desc, r.created_at desc limit 40) x);
end
$$
-- @@
create or replace function rpc_room_join(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare rid uuid := (a ->> 'room_id')::uuid; r rooms; cnt integer;
begin
    select * into r from rooms where id = rid and status = 'open';
    if not found then perform app_fail(404, 'Oda kapalı veya bulunamadı.'); end if;
    if app_is_blocked(uid, r.owner_id) then perform app_fail(403, 'Bu odaya giremezsin.'); end if;
    insert into room_members (room_id, user_id, role) values (rid, uid, case when r.owner_id = uid then 'host' else 'listener' end)
    on conflict (room_id, user_id) do update set left_at = null, last_seen_at = now(),
        joined_at = case when room_members.left_at is not null then now() else room_members.joined_at end;
    return app_room_json(rid);
end
$$
-- @@
create or replace function rpc_room_leave(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare rid uuid := (a ->> 'room_id')::uuid;
begin
    update room_members set left_at = now(), hand = false where room_id = rid and user_id = uid;
    return jsonb_build_object('ok', true);
end
$$
-- @@
create or replace function rpc_room_poll(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare rid uuid := (a ->> 'room_id')::uuid; since timestamptz := coalesce((a ->> 'since')::timestamptz, 'epoch');
begin
    update room_members set last_seen_at = now(), left_at = null where room_id = rid and user_id = uid;
    if not found then perform app_fail(403, 'Odada değilsin.'); end if;
    return jsonb_build_object(
        'room', app_room_json(rid),
        'members', (select coalesce(jsonb_agg(jsonb_build_object('user', app_pcard(m.user_id), 'role', m.role, 'hand', m.hand)
                    order by (m.role = 'host') desc, (m.role = 'speaker') desc, m.joined_at), '[]'::jsonb)
                    from room_members m where m.room_id = rid and m.left_at is null
                    and m.last_seen_at > now() - interval '90 seconds'),
        'messages', (select coalesce(jsonb_agg(jsonb_build_object('id', g.id, 'body', g.body, 'system', g.system,
                    'created_at', g.created_at, 'user', case when g.user_id is null then null else app_pcard(g.user_id) end)
                    order by g.created_at), '[]'::jsonb)
                    from (select * from room_messages where room_id = rid and created_at > since
                          order by created_at desc limit 80) g));
end
$$
-- @@
create or replace function rpc_room_message(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare rid uuid := (a ->> 'room_id')::uuid; txt text := btrim(coalesce(a ->> 'body', '')); r rooms;
begin
    select * into r from rooms where id = rid and status = 'open';
    if not found then perform app_fail(404, 'Oda kapalı veya bulunamadı.'); end if;
    if not exists (select 1 from room_members where room_id = rid and user_id = uid and left_at is null) then
        perform app_fail(403, 'Önce odaya katılmalısın.');
    end if;
    if not r.chat_open and r.owner_id <> uid then perform app_fail(403, 'Bu odada sohbet kapalı.'); end if;
    if char_length(txt) < 1 or char_length(txt) > 500 then perform app_fail(422, 'Mesaj 1-500 karakter olmalı.'); end if;
    insert into room_messages (room_id, user_id, body) values (rid, uid, txt);
    update rooms set xp = xp + 1 where id = rid;
    update profiles set xp = xp + 1 where id = uid;
    return jsonb_build_object('ok', true);
end
$$
-- @@
create or replace function rpc_room_update(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare rid uuid := (a ->> 'room_id')::uuid;
begin
    update rooms set
        title = coalesce(nullif(left(btrim(a ->> 'title'), 80), ''), title),
        description = coalesce(left(a ->> 'description', 300), description),
        category = coalesce(nullif(a ->> 'category', ''), category),
        capacity = coalesce((a ->> 'capacity')::int, capacity),
        chat_open = coalesce((a ->> 'chat_open')::boolean, chat_open),
        is_public = coalesce((a ->> 'is_public')::boolean, is_public)
    where id = rid and owner_id = uid;
    if not found then perform app_fail(403, 'Bu odayı yönetemezsin.'); end if;
    return app_room_json(rid);
end
$$
-- @@
create or replace function rpc_room_close(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare rid uuid := (a ->> 'room_id')::uuid;
begin
    update rooms set status = 'closed', closed_at = now() where id = rid and owner_id = uid;
    if not found then perform app_fail(403, 'Bu odayı kapatamazsın.'); end if;
    update room_members set left_at = now() where room_id = rid and left_at is null;
    return jsonb_build_object('ok', true);
end
$$
-- @@
create or replace function rpc_room_hand(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare rid uuid := (a ->> 'room_id')::uuid; h boolean;
begin
    update room_members set hand = not hand where room_id = rid and user_id = uid and role = 'listener' and left_at is null
    returning hand into h;
    if h is null then perform app_fail(404, 'Odada değilsin.'); end if;
    return jsonb_build_object('hand', h);
end
$$
-- @@
create or replace function rpc_room_role(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare rid uuid := (a ->> 'room_id')::uuid; t uuid := (a ->> 'user_id')::uuid; rl text := a ->> 'role';
begin
    if rl not in ('speaker', 'listener') then perform app_fail(422, 'Geçersiz rol.'); end if;
    if not exists (select 1 from rooms where id = rid and owner_id = uid) then perform app_fail(403, 'Bu odayı yönetemezsin.'); end if;
    update room_members set role = rl, hand = false where room_id = rid and user_id = t and role <> 'host';
    return jsonb_build_object('ok', true);
end
$$
-- @@
create or replace function rpc_room_level(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare rid uuid := (a ->> 'room_id')::uuid; r rooms; mins integer; gifts integer;
begin
    select * into r from rooms where id = rid;
    if not found then perform app_fail(404, 'Oda bulunamadı.'); end if;
    select coalesce(sum(extract(epoch from (coalesce(m.left_at, least(now(), m.last_seen_at + interval '90 seconds')) - m.joined_at)) / 60), 0)::int
    into mins from room_members m where m.user_id = uid and m.joined_at >= date_trunc('day', now());
    select count(*) into gifts from gift_sends g where g.sender_id = uid and g.created_at >= date_trunc('day', now());
    return jsonb_build_object('room', app_room_json(rid), 'level', 1 + r.xp / 100, 'xp', r.xp % 100, 'next', 100,
        'minutes', least(mins, 30), 'gift_sent', gifts > 0);
end
$$
-- @@
create or replace function app_gifts() returns jsonb
language sql immutable as $$
    select '[{"id":"gul","name":"Gül","cost":10},{"id":"parilti","name":"Parıltı","cost":25},{"id":"kalp","name":"Kalp","cost":50},
             {"id":"simsek","name":"Şimşek","cost":80},{"id":"ay","name":"Ay ışığı","cost":120},{"id":"roket","name":"Roket","cost":250},
             {"id":"gezegen","name":"Gezegen","cost":400},{"id":"tac","name":"Taç","cost":600},{"id":"yildiz","name":"Süper yıldız","cost":900}]'::jsonb
$$
-- @@
create or replace function rpc_gift_catalog(uid uuid, a jsonb) returns jsonb
language sql as $$
    select jsonb_build_object('gifts', app_gifts(), 'coins', (select coins from profiles where id = uid))
$$
-- @@
create or replace function rpc_gift_send(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare g jsonb; t uuid := (a ->> 'to_user')::uuid; q integer := greatest(1, least(coalesce((a ->> 'qty')::int, 1), 99));
        rid uuid := nullif(a ->> 'room_id', '')::uuid; total integer; bal integer;
begin
    select e into g from jsonb_array_elements(app_gifts()) e where e ->> 'id' = a ->> 'gift';
    if g is null then perform app_fail(422, 'Hediye bulunamadı.'); end if;
    if t = uid then perform app_fail(422, 'Kendine hediye gönderemezsin.'); end if;
    if not exists (select 1 from profiles where id = t) then perform app_fail(404, 'Alıcı bulunamadı.'); end if;
    if app_is_blocked(uid, t) then perform app_fail(403, 'Bu kullanıcıya hediye gönderemezsin.'); end if;
    total := (g ->> 'cost')::int * q;
    update profiles set coins = coins - total where id = uid and coins >= total returning coins into bal;
    if bal is null then perform app_fail(402, 'Yeterli jetonun yok.'); end if;
    update profiles set coins = coins + total / 2 where id = t;
    insert into coin_ledger (user_id, delta, reason) values
        (uid, -total, (g ->> 'name') || ' × ' || q || ' · ' || coalesce(app_name(t), '')),
        (t, total / 2, (g ->> 'name') || ' × ' || q || ' · ' || coalesce(app_name(uid), ''));
    insert into gift_sends (sender_id, recipient_id, room_id, gift, qty, cost) values (uid, t, rid, g ->> 'name', q, total);
    perform app_notify(t, uid, 'gift', app_name(uid) || ' sana ' || (g ->> 'name') || ' × ' || q || ' gönderdi.', rid::text);
    if rid is not null and exists (select 1 from rooms where id = rid and status = 'open') then
        update rooms set xp = xp + greatest(1, total / 10) where id = rid;
        insert into room_messages (room_id, user_id, body, system)
        values (rid, uid, app_name(uid) || ', ' || (g ->> 'name') || ' × ' || q || ' gönderdi.', true);
    end if;
    update profiles set xp = xp + 3 where id = uid;
    return jsonb_build_object('coins', bal);
end
$$
-- @@
create or replace function rpc_wallet(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
begin
    return jsonb_build_object(
        'coins', (select coins from profiles where id = uid),
        'can_claim', coalesce((select daily_claim is distinct from current_date from profiles where id = uid), true),
        'items', (select coalesce(jsonb_agg(jsonb_build_object('id', l.id, 'delta', l.delta, 'reason', l.reason,
                    'created_at', l.created_at) order by l.created_at desc), '[]'::jsonb)
                  from (select * from coin_ledger where user_id = uid order by created_at desc limit 30) l));
end
$$
-- @@
create or replace function rpc_coin_daily(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare bal integer;
begin
    update profiles set coins = coins + 50, daily_claim = current_date
    where id = uid and daily_claim is distinct from current_date returning coins into bal;
    if bal is null then perform app_fail(409, 'Bugünkü ücretsiz jetonunu zaten aldın.'); end if;
    insert into coin_ledger (user_id, delta, reason) values (uid, 50, 'Günlük ücretsiz jeton');
    return jsonb_build_object('coins', bal);
end
$$
-- @@
create or replace function rpc_blocks(uid uuid, a jsonb) returns jsonb
language sql as $$
    select coalesce(jsonb_agg(app_pcard(b.blocked_id) order by b.created_at desc), '[]'::jsonb)
    from blocks b where b.user_id = uid
$$
-- @@
create or replace function rpc_block_toggle(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare t uuid := (a ->> 'user_id')::uuid; had boolean; n integer;
begin
    if t = uid then perform app_fail(422, 'Kendini engelleyemezsin.'); end if;
    delete from blocks where user_id = uid and blocked_id = t;
    get diagnostics n = row_count; had := n > 0;
    if not had then
        insert into blocks (user_id, blocked_id) values (uid, t);
        delete from follows where (follower_id = uid and following_id = t) or (follower_id = t and following_id = uid);
        delete from friendships where u1 = least(uid, t) and u2 = greatest(uid, t);
    end if;
    return jsonb_build_object('blocked', not had);
end
$$
-- @@
create or replace function rpc_report_create(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare rs text := btrim(coalesce(a ->> 'reason', ''));
begin
    if char_length(rs) < 1 then perform app_fail(422, 'Şikâyet nedeni seç.'); end if;
    insert into reports (reporter_id, target_user, kind, reason, details)
    values (uid, nullif(a ->> 'user_id', '')::uuid, coalesce(nullif(a ->> 'kind', ''), 'user'), left(rs, 120), left(coalesce(a ->> 'details', ''), 1000));
    return jsonb_build_object('ok', true);
end
$$
-- @@
create or replace function rpc_stats(uid uuid, a jsonb) returns jsonb
language sql as $$
    select jsonb_build_object('unread_notifications', (select count(*) from notifications where user_id = uid and read_at is null),
        'unread_messages', (select count(*) from messages m join conversation_members cm on cm.conversation_id = m.conversation_id
                            where cm.user_id = uid and m.sender_id <> uid and m.created_at > cm.last_read_at))
$$
-- @@
create or replace function app_rpc(fn text, uid uuid, args jsonb) returns jsonb
language plpgsql as $$
declare res jsonb;
begin
    if fn !~ '^[a-z_]{1,40}$' or not exists (
        select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
        where n.nspname = current_schema() and p.proname = 'rpc_' || fn) then
        perform app_fail(404, 'Bilinmeyen işlem.');
    end if;
    perform app_touch(uid);
    execute format('select %I($1, $2)', 'rpc_' || fn) into res using uid, coalesce(args, '{}'::jsonb);
    return coalesce(res, '{}'::jsonb);
exception
    when invalid_text_representation or invalid_parameter_value or datetime_field_overflow then
        raise exception 'E422:Geçersiz istek.' using errcode = 'P0001';
end
$$

-- @@
comment on function app_rpc(text, uuid, jsonb) is 'v3';
