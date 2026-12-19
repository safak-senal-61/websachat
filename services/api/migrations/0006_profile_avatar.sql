-- Profile avatars use an existing ready media asset owned by the profile.
alter table profiles
    add column if not exists avatar_media_id uuid references media_assets (id) on delete set null
-- @@
create index if not exists profiles_avatar_media_idx
    on profiles (avatar_media_id)
    where avatar_media_id is not null
-- @@
create or replace function app_pcard(pid uuid) returns jsonb
language sql stable as $$
    select jsonb_build_object(
        'id', p.id, 'handle', p.handle, 'name', p.display_name, 'bio', coalesce(p.bio, ''),
        'avatar_media_id', p.avatar_media_id,
        'level', app_level(p.xp),
        'online', coalesce(p.last_seen_at > now() - interval '2 minutes', false))
    from profiles p where p.id = pid
$$
-- @@
create or replace function rpc_me(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare r jsonb;
begin
    select jsonb_build_object(
        'id', p.id, 'handle', p.handle, 'name', p.display_name, 'bio', coalesce(p.bio, ''),
        'avatar_media_id', p.avatar_media_id,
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
        'avatar_media_id', p.avatar_media_id,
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
declare
    nm text;
    hd text;
    bi text;
    av uuid;
    av_set boolean := (a ? 'avatar_media_id');
begin
    nm := nullif(btrim(a ->> 'name'), '');
    hd := nullif(lower(btrim(replace(coalesce(a ->> 'handle', ''), '@', ''))), '');
    bi := a ->> 'bio';
    if nm is not null and char_length(nm) > 80 then perform app_fail(422, 'Ad en fazla 80 karakter olabilir.'); end if;
    if hd is not null and hd !~ '^[a-z0-9_]{3,30}$' then
        perform app_fail(422, 'Kullanıcı adı 3-30 karakter; harf, rakam ve alt çizgi içerebilir.');
    end if;
    if bi is not null and char_length(bi) > 300 then perform app_fail(422, 'Biyografi en fazla 300 karakter olabilir.'); end if;
    if av_set and nullif(a ->> 'avatar_media_id', '') is not null then
        av := (a ->> 'avatar_media_id')::uuid;
        if not exists (
            select 1 from media_assets
            where id = av and owner_id = uid and status = 'ready'
        ) then
            perform app_fail(422, 'Profil fotoğrafı yüklenemedi.');
        end if;
    end if;
    begin
        update profiles set
            display_name = coalesce(nm, display_name),
            handle = coalesce(hd, handle),
            bio = case when a ? 'bio' then bi else bio end,
            avatar_media_id = case when av_set then av else avatar_media_id end,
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
comment on function app_rpc(text, uuid, jsonb) is 'v5';
