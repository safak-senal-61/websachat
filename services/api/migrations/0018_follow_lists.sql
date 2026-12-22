-- Follower / following lists for profile pages.
create or replace function rpc_follow_list(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    target uuid := coalesce(nullif(a ->> 'user_id', '')::uuid, uid);
    kind text := coalesce(a ->> 'kind', 'followers');
begin
    if kind not in ('followers', 'following') then
        perform app_fail(422, 'Geçersiz liste türü.');
    end if;
    return (select coalesce(jsonb_agg(app_pcard(x.pid) || jsonb_build_object(
                'followed', exists (select 1 from follows f where f.follower_id = uid and f.following_id = x.pid),
                'me', x.pid = uid) order by x.at desc), '[]'::jsonb)
            from (select case when kind = 'followers' then f.follower_id else f.following_id end as pid,
                         f.created_at as at
                  from follows f
                  where (kind = 'followers' and f.following_id = target)
                     or (kind = 'following' and f.follower_id = target)
                  order by f.created_at desc limit 200) x
            where not app_is_blocked(uid, x.pid));
end
$$
-- @@
comment on function app_rpc(text, uuid, jsonb) is 'v17';
