-- Post media and caption rules. Kept separate from 0004 so the Worker can
-- apply this statement group as one Neon transaction without rewriting the
-- earlier app migration.

create or replace function app_post_json(pid uuid, uid uuid) returns jsonb
language sql stable as $$
    select jsonb_build_object(
        'id', p.id, 'body', coalesce(p.caption, ''), 'created_at', p.created_at,
        'author', app_pcard(p.author_id),
        'likes', (select count(*) from post_likes l where l.post_id = p.id),
        'comments', (select count(*) from comments c where c.post_id = p.id and c.status = 'visible'),
        'liked', exists (select 1 from post_likes l where l.post_id = p.id and l.user_id = uid),
        'media', coalesce((
            select jsonb_agg(jsonb_build_object(
                'id', m.id,
                'mime_type', m.mime_type,
                'byte_size', m.byte_size,
                'width', m.width,
                'height', m.height
            ) order by pm.position)
            from post_media pm
            join media_assets m on m.id = pm.media_id
            where pm.post_id = p.id
        ), '[]'::jsonb))
    from posts p where p.id = pid
$$
-- @@
create or replace function rpc_post_create(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    txt text := btrim(coalesce(a ->> 'body', ''));
    raw_media jsonb := coalesce(a -> 'media_ids', '[]'::jsonb);
    media_count integer;
    pid uuid;
    mid uuid;
    i integer;
begin
    if jsonb_typeof(raw_media) <> 'array' then
        raw_media := '[]'::jsonb;
    end if;
    media_count := jsonb_array_length(raw_media);

    if txt = '' and media_count = 0 then
        perform app_fail(422, 'Gönderi boş olamaz.');
    end if;
    if char_length(txt) > 2200 then
        perform app_fail(422, 'Gönderi en fazla 2200 karakter olabilir.');
    end if;
    if media_count > 10 then
        perform app_fail(422, 'Bir gönderiye en fazla 10 fotoğraf eklenebilir.');
    end if;

    insert into posts (author_id, caption) values (uid, nullif(txt, '')) returning id into pid;

    if media_count > 0 then
        for i in 0..media_count - 1 loop
            mid := (raw_media ->> i)::uuid;
            if not exists (
                select 1 from media_assets
                where id = mid and owner_id = uid and status = 'ready'
            ) then
                perform app_fail(422, 'Fotoğraf yüklemesi tamamlanmadı.');
            end if;
            insert into post_media (post_id, media_id, position)
            values (pid, mid, i);
        end loop;
    end if;

    update profiles set xp = xp + 5 where id = uid;
    return app_post_json(pid, uid);
end
$$
-- @@
comment on function app_rpc(text, uuid, jsonb) is 'v4';
