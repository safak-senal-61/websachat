-- Prioritize profiles with real names and avatars in match candidates.

create or replace function rpc_match_candidates(uid uuid, a jsonb) returns jsonb
language sql stable as $$
    select coalesce(jsonb_agg(item.j), '[]'::jsonb)
    from (
        select
            app_pcard(p.id) || jsonb_build_object(
                'bio', coalesce(p.bio, ''),
                'interests', to_jsonb(coalesce(p.interests, '{}'::text[])),
                'followed', exists (
                    select 1 from follows f where f.follower_id = uid and f.following_id = p.id
                )
            ) as j
        from profiles p
        where p.id <> uid
          and not app_is_blocked(uid, p.id)
        order by (p.avatar_media_id is not null) desc,
                 (p.display_name <> 'Websachat üyesi') desc,
                 coalesce(p.last_seen_at > now() - interval '3 minutes', false) desc,
                 p.last_seen_at desc nulls last,
                 random()
        limit 25
    ) item
$$
-- @@
comment on function app_rpc(text, uuid, jsonb) is 'v10';
