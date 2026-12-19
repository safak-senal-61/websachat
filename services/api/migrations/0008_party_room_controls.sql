-- Party room moderation: kick member and seat lock controls.

alter table rooms
    add column if not exists seat_locked boolean not null default false
-- @@
create or replace function rpc_room_kick(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    rid uuid := nullif(a ->> 'room_id', '')::uuid;
    tid uuid := nullif(a ->> 'user_id', '')::uuid;
    owner uuid;
begin
    select owner_id into owner from rooms where id = rid and status = 'open';
    if owner is null then perform app_fail(404, 'Oda bulunamadı.'); end if;
    if owner <> uid then perform app_fail(403, 'Yalnızca oda sahibi katılımcı çıkarabilir.'); end if;
    if tid is null or tid = uid then perform app_fail(422, 'Geçersiz kullanıcı.'); end if;

    delete from room_members where room_id = rid and user_id = tid;
    return jsonb_build_object('kicked', true, 'room_id', rid, 'user_id', tid);
end
$$
-- @@
create or replace function rpc_room_seat_lock(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    rid uuid := nullif(a ->> 'room_id', '')::uuid;
    locked boolean := coalesce((a ->> 'locked')::boolean, false);
    owner uuid;
begin
    select owner_id into owner from rooms where id = rid and status = 'open';
    if owner is null then perform app_fail(404, 'Oda bulunamadı.'); end if;
    if owner <> uid then perform app_fail(403, 'Yalnızca oda sahibi koltuk kilidini değiştirebilir.'); end if;

    update rooms set seat_locked = locked where id = rid;
    return jsonb_build_object('room_id', rid, 'seat_locked', locked);
end
$$
-- @@
comment on function app_rpc(text, uuid, jsonb) is 'v7';
