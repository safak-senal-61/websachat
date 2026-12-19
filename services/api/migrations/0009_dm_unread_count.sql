-- Real-time unread DM count RPC for bottom navigation badge.

create or replace function rpc_dm_unread_count(uid uuid, a jsonb) returns jsonb
language sql stable as $$
    select jsonb_build_object(
        'unread',
        coalesce((
            select sum((
                select count(*)
                from messages m
                where m.conversation_id = cm.conversation_id
                  and m.sender_id <> uid
                  and m.created_at > cm.last_read_at
            ))
            from conversation_members cm
            join conversation_members o
              on o.conversation_id = cm.conversation_id
             and o.user_id <> uid
            where cm.user_id = uid
              and not app_is_blocked(uid, o.user_id)
        ), 0)::integer
    )
$$
-- @@
comment on function app_rpc(text, uuid, jsonb) is 'v8';
