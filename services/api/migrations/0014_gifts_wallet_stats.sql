-- Gift catalogue, gift contexts, and detailed wallet statistics.
alter table coin_ledger add column if not exists kind text not null default 'other'
-- @@
alter table gift_sends add column if not exists gift_id text
-- @@
alter table gift_sends add column if not exists context text not null default 'profile'
-- @@
alter table gift_sends add column if not exists conversation_id uuid references conversations (id) on delete set null
-- @@
create index if not exists gift_sends_sender_created_idx on gift_sends (sender_id, created_at desc)
-- @@
create index if not exists gift_sends_recipient_created_idx on gift_sends (recipient_id, created_at desc)
-- @@
create or replace function app_gifts() returns jsonb
language sql immutable as $$
    select $gift$[{"id":"gul","name":"Gül","category":"Romantik","cost":10,"popular":true,"variant":"Klasik","asset":"assets/gifts/gul.png"},{"id":"gul_altin","name":"Altın Gül","category":"Lüks","cost":60,"popular":false,"variant":"Altın","asset":"assets/gifts/gul_altin.png"},{"id":"gul_neon","name":"Neon Gül","category":"Parti","cost":250,"popular":false,"variant":"Neon","asset":"assets/gifts/gul_neon.png"},{"id":"gul_koz","name":"Kozmik Gül","category":"Efsane","cost":1000,"popular":false,"variant":"Kozmik","asset":"assets/gifts/gul_koz.png"},{"id":"kalp","name":"Kalp","category":"Romantik","cost":15,"popular":true,"variant":"Klasik","asset":"assets/gifts/kalp.png"},{"id":"kalp_altin","name":"Altın Kalp","category":"Lüks","cost":90,"popular":false,"variant":"Altın","asset":"assets/gifts/kalp_altin.png"},{"id":"kalp_neon","name":"Neon Kalp","category":"Parti","cost":375,"popular":false,"variant":"Neon","asset":"assets/gifts/kalp_neon.png"},{"id":"kalp_koz","name":"Kozmik Kalp","category":"Efsane","cost":1500,"popular":false,"variant":"Kozmik","asset":"assets/gifts/kalp_koz.png"},{"id":"yildiz","name":"Yıldız","category":"Sembol","cost":20,"popular":true,"variant":"Klasik","asset":"assets/gifts/yildiz.png"},{"id":"yildiz_altin","name":"Altın Yıldız","category":"Lüks","cost":120,"popular":false,"variant":"Altın","asset":"assets/gifts/yildiz_altin.png"},{"id":"yildiz_neon","name":"Neon Yıldız","category":"Parti","cost":500,"popular":false,"variant":"Neon","asset":"assets/gifts/yildiz_neon.png"},{"id":"yildiz_koz","name":"Kozmik Yıldız","category":"Efsane","cost":2000,"popular":false,"variant":"Kozmik","asset":"assets/gifts/yildiz_koz.png"},{"id":"elmas","name":"Elmas","category":"Lüks","cost":80,"popular":true,"variant":"Klasik","asset":"assets/gifts/elmas.png"},{"id":"elmas_altin","name":"Altın Elmas","category":"Lüks","cost":480,"popular":false,"variant":"Altın","asset":"assets/gifts/elmas_altin.png"},{"id":"elmas_neon","name":"Neon Elmas","category":"Parti","cost":2000,"popular":false,"variant":"Neon","asset":"assets/gifts/elmas_neon.png"},{"id":"elmas_koz","name":"Kozmik Elmas","category":"Efsane","cost":8000,"popular":false,"variant":"Kozmik","asset":"assets/gifts/elmas_koz.png"},{"id":"tac","name":"Taç","category":"Lüks","cost":150,"popular":true,"variant":"Klasik","asset":"assets/gifts/tac.png"},{"id":"tac_altin","name":"Altın Taç","category":"Lüks","cost":900,"popular":false,"variant":"Altın","asset":"assets/gifts/tac_altin.png"},{"id":"tac_neon","name":"Neon Taç","category":"Parti","cost":3750,"popular":false,"variant":"Neon","asset":"assets/gifts/tac_neon.png"},{"id":"tac_koz","name":"Kozmik Taç","category":"Efsane","cost":15000,"popular":false,"variant":"Kozmik","asset":"assets/gifts/tac_koz.png"},{"id":"yuzuk","name":"Yüzük","category":"Romantik","cost":60,"popular":true,"variant":"Klasik","asset":"assets/gifts/yuzuk.png"},{"id":"yuzuk_altin","name":"Altın Yüzük","category":"Lüks","cost":360,"popular":false,"variant":"Altın","asset":"assets/gifts/yuzuk_altin.png"},{"id":"yuzuk_neon","name":"Neon Yüzük","category":"Parti","cost":1500,"popular":false,"variant":"Neon","asset":"assets/gifts/yuzuk_neon.png"},{"id":"yuzuk_koz","name":"Kozmik Yüzük","category":"Efsane","cost":6000,"popular":false,"variant":"Kozmik","asset":"assets/gifts/yuzuk_koz.png"},{"id":"pasta","name":"Pasta","category":"Parti","cost":25,"popular":true,"variant":"Klasik","asset":"assets/gifts/pasta.png"},{"id":"pasta_altin","name":"Altın Pasta","category":"Lüks","cost":150,"popular":false,"variant":"Altın","asset":"assets/gifts/pasta_altin.png"},{"id":"pasta_neon","name":"Neon Pasta","category":"Parti","cost":625,"popular":false,"variant":"Neon","asset":"assets/gifts/pasta_neon.png"},{"id":"pasta_koz","name":"Kozmik Pasta","category":"Efsane","cost":2500,"popular":false,"variant":"Kozmik","asset":"assets/gifts/pasta_koz.png"},{"id":"ayicik","name":"Ayıcık","category":"Romantik","cost":40,"popular":true,"variant":"Klasik","asset":"assets/gifts/ayicik.png"},{"id":"ayicik_altin","name":"Altın Ayıcık","category":"Lüks","cost":240,"popular":false,"variant":"Altın","asset":"assets/gifts/ayicik_altin.png"},{"id":"ayicik_neon","name":"Neon Ayıcık","category":"Parti","cost":1000,"popular":false,"variant":"Neon","asset":"assets/gifts/ayicik_neon.png"},{"id":"ayicik_koz","name":"Kozmik Ayıcık","category":"Efsane","cost":4000,"popular":false,"variant":"Kozmik","asset":"assets/gifts/ayicik_koz.png"},{"id":"balon","name":"Balon","category":"Parti","cost":30,"popular":true,"variant":"Klasik","asset":"assets/gifts/balon.png"},{"id":"balon_altin","name":"Altın Balon","category":"Lüks","cost":180,"popular":false,"variant":"Altın","asset":"assets/gifts/balon_altin.png"},{"id":"balon_neon","name":"Neon Balon","category":"Parti","cost":750,"popular":false,"variant":"Neon","asset":"assets/gifts/balon_neon.png"},{"id":"balon_koz","name":"Kozmik Balon","category":"Efsane","cost":3000,"popular":false,"variant":"Kozmik","asset":"assets/gifts/balon_koz.png"},{"id":"hediye","name":"Hediye Kutusu","category":"Parti","cost":35,"popular":true,"variant":"Klasik","asset":"assets/gifts/hediye.png"},{"id":"hediye_altin","name":"Altın Hediye Kutusu","category":"Lüks","cost":210,"popular":false,"variant":"Altın","asset":"assets/gifts/hediye_altin.png"},{"id":"hediye_neon","name":"Neon Hediye Kutusu","category":"Parti","cost":875,"popular":false,"variant":"Neon","asset":"assets/gifts/hediye_neon.png"},{"id":"hediye_koz","name":"Kozmik Hediye Kutusu","category":"Efsane","cost":3500,"popular":false,"variant":"Kozmik","asset":"assets/gifts/hediye_koz.png"},{"id":"roket","name":"Roket","category":"Macera","cost":120,"popular":true,"variant":"Klasik","asset":"assets/gifts/roket.png"},{"id":"roket_altin","name":"Altın Roket","category":"Lüks","cost":720,"popular":false,"variant":"Altın","asset":"assets/gifts/roket_altin.png"},{"id":"roket_neon","name":"Neon Roket","category":"Parti","cost":3000,"popular":false,"variant":"Neon","asset":"assets/gifts/roket_neon.png"},{"id":"roket_koz","name":"Kozmik Roket","category":"Efsane","cost":12000,"popular":false,"variant":"Kozmik","asset":"assets/gifts/roket_koz.png"},{"id":"gezegen","name":"Gezegen","category":"Macera","cost":200,"popular":true,"variant":"Klasik","asset":"assets/gifts/gezegen.png"},{"id":"gezegen_altin","name":"Altın Gezegen","category":"Lüks","cost":1200,"popular":false,"variant":"Altın","asset":"assets/gifts/gezegen_altin.png"},{"id":"gezegen_neon","name":"Neon Gezegen","category":"Parti","cost":5000,"popular":false,"variant":"Neon","asset":"assets/gifts/gezegen_neon.png"},{"id":"gezegen_koz","name":"Kozmik Gezegen","category":"Efsane","cost":20000,"popular":false,"variant":"Kozmik","asset":"assets/gifts/gezegen_koz.png"},{"id":"ay","name":"Ay Işığı","category":"Sembol","cost":90,"popular":true,"variant":"Klasik","asset":"assets/gifts/ay.png"},{"id":"ay_altin","name":"Altın Ay Işığı","category":"Lüks","cost":540,"popular":false,"variant":"Altın","asset":"assets/gifts/ay_altin.png"},{"id":"ay_neon","name":"Neon Ay Işığı","category":"Parti","cost":2250,"popular":false,"variant":"Neon","asset":"assets/gifts/ay_neon.png"},{"id":"ay_koz","name":"Kozmik Ay Işığı","category":"Efsane","cost":9000,"popular":false,"variant":"Kozmik","asset":"assets/gifts/ay_koz.png"},{"id":"gunes","name":"Güneş","category":"Sembol","cost":75,"popular":true,"variant":"Klasik","asset":"assets/gifts/gunes.png"},{"id":"gunes_altin","name":"Altın Güneş","category":"Lüks","cost":450,"popular":false,"variant":"Altın","asset":"assets/gifts/gunes_altin.png"},{"id":"gunes_neon","name":"Neon Güneş","category":"Parti","cost":1875,"popular":false,"variant":"Neon","asset":"assets/gifts/gunes_neon.png"},{"id":"gunes_koz","name":"Kozmik Güneş","category":"Efsane","cost":7500,"popular":false,"variant":"Kozmik","asset":"assets/gifts/gunes_koz.png"},{"id":"simsek","name":"Şimşek","category":"Sembol","cost":50,"popular":true,"variant":"Klasik","asset":"assets/gifts/simsek.png"},{"id":"simsek_altin","name":"Altın Şimşek","category":"Lüks","cost":300,"popular":false,"variant":"Altın","asset":"assets/gifts/simsek_altin.png"},{"id":"simsek_neon","name":"Neon Şimşek","category":"Parti","cost":1250,"popular":false,"variant":"Neon","asset":"assets/gifts/simsek_neon.png"},{"id":"simsek_koz","name":"Kozmik Şimşek","category":"Efsane","cost":5000,"popular":false,"variant":"Kozmik","asset":"assets/gifts/simsek_koz.png"},{"id":"alev","name":"Alev","category":"Sembol","cost":45,"popular":true,"variant":"Klasik","asset":"assets/gifts/alev.png"},{"id":"alev_altin","name":"Altın Alev","category":"Lüks","cost":270,"popular":false,"variant":"Altın","asset":"assets/gifts/alev_altin.png"},{"id":"alev_neon","name":"Neon Alev","category":"Parti","cost":1125,"popular":false,"variant":"Neon","asset":"assets/gifts/alev_neon.png"},{"id":"alev_koz","name":"Kozmik Alev","category":"Efsane","cost":4500,"popular":false,"variant":"Kozmik","asset":"assets/gifts/alev_koz.png"},{"id":"yonca","name":"Yonca","category":"Sembol","cost":55,"popular":true,"variant":"Klasik","asset":"assets/gifts/yonca.png"},{"id":"yonca_altin","name":"Altın Yonca","category":"Lüks","cost":330,"popular":false,"variant":"Altın","asset":"assets/gifts/yonca_altin.png"},{"id":"yonca_neon","name":"Neon Yonca","category":"Parti","cost":1375,"popular":false,"variant":"Neon","asset":"assets/gifts/yonca_neon.png"},{"id":"yonca_koz","name":"Kozmik Yonca","category":"Efsane","cost":5500,"popular":false,"variant":"Kozmik","asset":"assets/gifts/yonca_koz.png"},{"id":"nal","name":"Nal","category":"Sembol","cost":70,"popular":true,"variant":"Klasik","asset":"assets/gifts/nal.png"},{"id":"nal_altin","name":"Altın Nal","category":"Lüks","cost":420,"popular":false,"variant":"Altın","asset":"assets/gifts/nal_altin.png"},{"id":"nal_neon","name":"Neon Nal","category":"Parti","cost":1750,"popular":false,"variant":"Neon","asset":"assets/gifts/nal_neon.png"},{"id":"nal_koz","name":"Kozmik Nal","category":"Efsane","cost":7000,"popular":false,"variant":"Kozmik","asset":"assets/gifts/nal_koz.png"},{"id":"sampanya","name":"Şampanya","category":"Parti","cost":110,"popular":true,"variant":"Klasik","asset":"assets/gifts/sampanya.png"},{"id":"sampanya_altin","name":"Altın Şampanya","category":"Lüks","cost":660,"popular":false,"variant":"Altın","asset":"assets/gifts/sampanya_altin.png"},{"id":"sampanya_neon","name":"Neon Şampanya","category":"Parti","cost":2750,"popular":false,"variant":"Neon","asset":"assets/gifts/sampanya_neon.png"},{"id":"sampanya_koz","name":"Kozmik Şampanya","category":"Efsane","cost":11000,"popular":false,"variant":"Kozmik","asset":"assets/gifts/sampanya_koz.png"},{"id":"mikrofon","name":"Mikrofon","category":"Parti","cost":130,"popular":true,"variant":"Klasik","asset":"assets/gifts/mikrofon.png"},{"id":"mikrofon_altin","name":"Altın Mikrofon","category":"Lüks","cost":780,"popular":false,"variant":"Altın","asset":"assets/gifts/mikrofon_altin.png"},{"id":"mikrofon_neon","name":"Neon Mikrofon","category":"Parti","cost":3250,"popular":false,"variant":"Neon","asset":"assets/gifts/mikrofon_neon.png"},{"id":"mikrofon_koz","name":"Kozmik Mikrofon","category":"Efsane","cost":13000,"popular":false,"variant":"Kozmik","asset":"assets/gifts/mikrofon_koz.png"},{"id":"gitar","name":"Gitar","category":"Parti","cost":180,"popular":true,"variant":"Klasik","asset":"assets/gifts/gitar.png"},{"id":"gitar_altin","name":"Altın Gitar","category":"Lüks","cost":1080,"popular":false,"variant":"Altın","asset":"assets/gifts/gitar_altin.png"},{"id":"gitar_neon","name":"Neon Gitar","category":"Parti","cost":4500,"popular":false,"variant":"Neon","asset":"assets/gifts/gitar_neon.png"},{"id":"gitar_koz","name":"Kozmik Gitar","category":"Efsane","cost":18000,"popular":false,"variant":"Kozmik","asset":"assets/gifts/gitar_koz.png"},{"id":"kupa","name":"Kupa","category":"Sembol","cost":220,"popular":true,"variant":"Klasik","asset":"assets/gifts/kupa.png"},{"id":"kupa_altin","name":"Altın Kupa","category":"Lüks","cost":1320,"popular":false,"variant":"Altın","asset":"assets/gifts/kupa_altin.png"},{"id":"kupa_neon","name":"Neon Kupa","category":"Parti","cost":5500,"popular":false,"variant":"Neon","asset":"assets/gifts/kupa_neon.png"},{"id":"kupa_koz","name":"Kozmik Kupa","category":"Efsane","cost":22000,"popular":false,"variant":"Kozmik","asset":"assets/gifts/kupa_koz.png"},{"id":"madalya","name":"Madalya","category":"Sembol","cost":100,"popular":true,"variant":"Klasik","asset":"assets/gifts/madalya.png"},{"id":"madalya_altin","name":"Altın Madalya","category":"Lüks","cost":600,"popular":false,"variant":"Altın","asset":"assets/gifts/madalya_altin.png"},{"id":"madalya_neon","name":"Neon Madalya","category":"Parti","cost":2500,"popular":false,"variant":"Neon","asset":"assets/gifts/madalya_neon.png"},{"id":"madalya_koz","name":"Kozmik Madalya","category":"Efsane","cost":10000,"popular":false,"variant":"Kozmik","asset":"assets/gifts/madalya_koz.png"},{"id":"araba","name":"Spor Araba","category":"Macera","cost":300,"popular":true,"variant":"Klasik","asset":"assets/gifts/araba.png"},{"id":"araba_altin","name":"Altın Spor Araba","category":"Lüks","cost":1800,"popular":false,"variant":"Altın","asset":"assets/gifts/araba_altin.png"},{"id":"araba_neon","name":"Neon Spor Araba","category":"Parti","cost":7500,"popular":false,"variant":"Neon","asset":"assets/gifts/araba_neon.png"},{"id":"araba_koz","name":"Kozmik Spor Araba","category":"Efsane","cost":30000,"popular":false,"variant":"Kozmik","asset":"assets/gifts/araba_koz.png"},{"id":"yat","name":"Yat","category":"Macera","cost":400,"popular":true,"variant":"Klasik","asset":"assets/gifts/yat.png"},{"id":"yat_altin","name":"Altın Yat","category":"Lüks","cost":2400,"popular":false,"variant":"Altın","asset":"assets/gifts/yat_altin.png"},{"id":"yat_neon","name":"Neon Yat","category":"Parti","cost":10000,"popular":false,"variant":"Neon","asset":"assets/gifts/yat_neon.png"},{"id":"yat_koz","name":"Kozmik Yat","category":"Efsane","cost":40000,"popular":false,"variant":"Kozmik","asset":"assets/gifts/yat_koz.png"}]$gift$::jsonb
$$
-- @@
create or replace function rpc_gift_send(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
declare
    g jsonb;
    t uuid := (a ->> 'to_user')::uuid;
    q integer := greatest(1, least(coalesce((a ->> 'qty')::int, 1), 99));
    rid uuid := nullif(a ->> 'room_id', '')::uuid;
    cid uuid := nullif(a ->> 'conversation_id', '')::uuid;
    ctx text := nullif(a ->> 'context', '');
    total integer;
    bal integer;
begin
    select e into g
    from jsonb_array_elements(app_gifts()) e
    where e ->> 'id' = coalesce(a ->> 'gift_id', a ->> 'gift')
       or lower(e ->> 'name') = lower(coalesce(a ->> 'gift', ''))
    limit 1;
    if g is null then perform app_fail(422, 'Hediye bulunamadı.'); end if;
    if t = uid then perform app_fail(422, 'Kendine hediye gönderemezsin.'); end if;
    if not exists (select 1 from profiles where id = t) then perform app_fail(404, 'Alıcı bulunamadı.'); end if;
    if app_is_blocked(uid, t) then perform app_fail(403, 'Bu kullanıcıya hediye gönderemezsin.'); end if;
    if cid is not null then
        if not exists (select 1 from conversation_members where conversation_id = cid and user_id = uid)
           or not exists (select 1 from conversation_members where conversation_id = cid and user_id = t) then
            perform app_fail(403, 'Bu sohbete hediye gönderemezsin.');
        end if;
        ctx := coalesce(ctx, 'chat');
    elsif rid is not null then
        ctx := coalesce(ctx, 'room');
    else
        ctx := coalesce(ctx, 'profile');
    end if;
    if ctx not in ('profile', 'chat', 'room', 'video_match') then ctx := 'profile'; end if;
    total := (g ->> 'cost')::int * q;
    update profiles set coins = coins - total where id = uid and coins >= total returning coins into bal;
    if bal is null then perform app_fail(402, 'Yeterli jetonun yok.'); end if;
    update profiles set coins = coins + total / 2 where id = t;
    insert into coin_ledger (user_id, delta, reason, kind) values
        (uid, -total, (g ->> 'name') || ' × ' || q || ' · ' || coalesce(app_name(t), ''), 'gift_sent'),
        (t, total / 2, (g ->> 'name') || ' × ' || q || ' · ' || coalesce(app_name(uid), ''), 'gift_received');
    insert into gift_sends (sender_id, recipient_id, room_id, gift, gift_id, qty, cost, context, conversation_id)
    values (uid, t, rid, g ->> 'name', g ->> 'id', q, total, ctx, cid);
    perform app_notify(t, uid, 'gift', app_name(uid) || ' sana ' || (g ->> 'name') || ' × ' || q || ' gönderdi.', coalesce(cid::text, rid::text));
    if cid is not null then
        insert into messages (conversation_id, sender_id, body)
        values (cid, uid, '🎁 ' || (g ->> 'name') || ' × ' || q || ' hediye gönderdi.');
    end if;
    if rid is not null and exists (select 1 from rooms where id = rid and status = 'open') then
        update rooms set xp = xp + greatest(1, total / 10) where id = rid;
        insert into room_messages (room_id, user_id, body, system)
        values (rid, uid, app_name(uid) || ', ' || (g ->> 'name') || ' × ' || q || ' gönderdi.', true);
    end if;
    update profiles set xp = xp + 3 where id = uid;
    return jsonb_build_object('coins', bal, 'gift_id', g ->> 'id', 'name', g ->> 'name', 'qty', q, 'total', total, 'context', ctx);
end
$$
-- @@
create or replace function rpc_wallet(uid uuid, a jsonb) returns jsonb
language plpgsql as $$
begin
    return jsonb_build_object(
        'coins', (select coins from profiles where id = uid),
        'can_claim', coalesce((select daily_claim is distinct from current_date from profiles where id = uid), true),
        'level', coalesce((select 1 + xp / 100 from profiles where id = uid), 1),
        'xp', coalesce((select xp from profiles where id = uid), 0),
        'total_added', coalesce((select sum(delta) from coin_ledger where user_id = uid and delta > 0), 0),
        'total_spent', coalesce((select -sum(delta) from coin_ledger where user_id = uid and delta < 0), 0),
        'today_added', coalesce((select sum(delta) from coin_ledger where user_id = uid and delta > 0 and created_at >= date_trunc('day', now())), 0),
        'today_spent', coalesce((select -sum(delta) from coin_ledger where user_id = uid and delta < 0 and created_at >= date_trunc('day', now())), 0),
        'week_added', coalesce((select sum(delta) from coin_ledger where user_id = uid and delta > 0 and created_at >= date_trunc('week', now())), 0),
        'week_spent', coalesce((select -sum(delta) from coin_ledger where user_id = uid and delta < 0 and created_at >= date_trunc('week', now())), 0),
        'gift_spent', coalesce((select sum(cost) from gift_sends where sender_id = uid), 0),
        'gift_sent_count', (select count(*) from gift_sends where sender_id = uid),
        'gift_received', coalesce((select sum(cost / 2) from gift_sends where recipient_id = uid), 0),
        'gift_received_count', (select count(*) from gift_sends where recipient_id = uid),
        'room_minutes', coalesce((
            select sum(greatest(0, least(240, extract(epoch from (coalesce(left_at, least(now(), last_seen_at + interval '90 seconds')) - joined_at)) / 60)))
            from room_members where user_id = uid
        ), 0)::int,
        'call_minutes', coalesce((
            select sum(greatest(0, least(240, coalesce(minutes, extract(epoch from (coalesce(ended_at, now()) - started_at)) / 60))))
            from call_sessions where user_id = uid
        ), 0)::int,
        'today_room_minutes', coalesce((
            select sum(greatest(0, least(240, extract(epoch from (coalesce(left_at, least(now(), last_seen_at + interval '90 seconds')) - joined_at)) / 60)))
            from room_members where user_id = uid and joined_at >= date_trunc('day', now())
        ), 0)::int,
        'today_call_minutes', coalesce((
            select sum(greatest(0, least(240, coalesce(minutes, extract(epoch from (coalesce(ended_at, now()) - started_at)) / 60))))
            from call_sessions where user_id = uid and started_at >= date_trunc('day', now())
        ), 0)::int,
        'items', (select coalesce(jsonb_agg(jsonb_build_object('id', l.id, 'delta', l.delta, 'reason', l.reason, 'kind', l.kind,
                    'created_at', l.created_at) order by l.created_at desc), '[]'::jsonb)
                  from (select * from coin_ledger where user_id = uid order by created_at desc limit 40) l)
    );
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
    insert into coin_ledger (user_id, delta, reason, kind) values (uid, 50, 'Günlük ücretsiz jeton', 'daily');
    return jsonb_build_object('coins', bal);
end
$$
-- @@
comment on function app_rpc(text, uuid, jsonb) is 'v13';
