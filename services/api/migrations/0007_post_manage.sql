-- Post media fit, caption editing and author removal.

alter table post_media
    add column if not exists fit text not null default 'cover'
-- @@
alter table post_media
    drop constraint if exists post_media_fit_valid
-- @@
alter table post_media
    add constraint post_media_fit_valid check (fit in ('cover', 'contain'))
-- @@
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
                'height', m.height,
                'fit', pm.fit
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
    fit text := case when a ->> 'media_fit' = 'contain' then 'contain' else 'cover' end;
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
            insert into post_media (post_id, media_id, position, fit)
            values (pid, mid, i, fit);
        end loop;
    end if;

    update profiles set xp = xp + 5 where id = uid;
    return app_post_json(pid, uid);
end
$$
-- @@
create or replace function rpc_post_update(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    pid uuid := nullif(a ->> 'post_id', '')::uuid;
    owner uuid;
    txt text;
begin
    select author_id into owner from posts where id = pid and status = 'published';
    if owner is null then perform app_fail(404, 'Gönderi bulunamadı.'); end if;
    if owner <> uid then perform app_fail(403, 'Bu gönderi senin değil.'); end if;

    if a ? 'body' then
        txt := btrim(coalesce(a ->> 'body', ''));
        if char_length(txt) > 2200 then
            perform app_fail(422, 'Gönderi en fazla 2200 karakter olabilir.');
        end if;
        if txt = '' and not exists (select 1 from post_media pm where pm.post_id = pid) then
            perform app_fail(422, 'Gönderi boş olamaz.');
        end if;
        update posts set caption = nullif(txt, '') where id = pid;
    end if;

    return app_post_json(pid, uid);
end
$$
-- @@
create or replace function rpc_post_delete(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    pid uuid := nullif(a ->> 'post_id', '')::uuid;
    owner uuid;
begin
    select author_id into owner from posts where id = pid and status = 'published';
    if owner is null then perform app_fail(404, 'Gönderi bulunamadı.'); end if;
    if owner <> uid then perform app_fail(403, 'Bu gönderi senin değil.'); end if;
    update posts set status = 'removed' where id = pid;
    return jsonb_build_object('deleted', true, 'post_id', pid);
end
$$
-- @@
comment on function app_rpc(text, uuid, jsonb) is 'v6';
