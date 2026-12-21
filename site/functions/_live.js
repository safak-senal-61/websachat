// Canlı veri katmanı.
//
// Panelin kendi D1 tablosu yalnızca panel içi kayıtları tutar. Uygulamanın
// gerçek verisi Neon'da, kullanıcı hesapları Supabase Auth'ta durur. Bu modül
// iki kaynağı okuyup panelin veri sözleşmesine (site/app/admin/data.ts) çevirir.
//
// Gerekli ortam değişkenleri (Cloudflare Pages > Settings > Variables):
//   NEON_DATABASE_URL          Neon "Pooled connection" adresi
//   SUPABASE_URL               https://<proje>.supabase.co
//   SUPABASE_SERVICE_ROLE_KEY  Supabase service_role anahtarı (yalnız sunucu)
//
// Değişkenler tanımlı değilse null döner ve panel D1 kayıtlarıyla çalışmaya
// devam eder; böylece dağıtım hiçbir zaman kırılmaz.


const stamp = (iso) =>
  iso
    ? new Date(iso).toLocaleString("tr-TR", {
        day: "numeric",
        month: "short",
        hour: "2-digit",
        minute: "2-digit",
        timeZone: "Europe/Istanbul",
      })
    : "—";

const REPORT_TYPES = { user: "Profil", message: "Mesaj", room: "Oda", post: "Gönderi" };
const ROOM_CATEGORIES = ["Müzik", "Sohbet", "Oyun", "Yayın"];

function duration(start, end) {
  if (!start) return "—";
  const from = new Date(start).getTime();
  const to = end ? new Date(end).getTime() : Date.now();
  const minutes = Math.max(0, Math.round((to - from) / 60000));
  if (minutes < 60) return `${minutes} dk`;
  return `${Math.floor(minutes / 60)} sa ${minutes % 60} dk`;
}

async function supabaseUsers(env) {
  const base = (env.SUPABASE_URL || "https://ryyjcevrlossytntfajk.supabase.co").replace(/\/$/, "");
  if (!env.SUPABASE_SERVICE_ROLE_KEY) return new Map();
  try {
    const res = await fetch(`${base}/auth/v1/admin/users?per_page=200`, {
      headers: {
        apikey: env.SUPABASE_SERVICE_ROLE_KEY,
        Authorization: `Bearer ${env.SUPABASE_SERVICE_ROLE_KEY}`,
      },
    });
    if (!res.ok) return new Map();
    const body = await res.json();
    const users = Array.isArray(body.users) ? body.users : [];
    return new Map(
      users.map((u) => [
        u.id,
        {
          email: u.email ?? "",
          confirmed: Boolean(u.email_confirmed_at),
          lastSignIn: u.last_sign_in_at ?? null,
          createdAt: u.created_at ?? null,
          banned: Boolean(u.banned_until) && new Date(u.banned_until).getTime() > Date.now(),
        },
      ]),
    );
  } catch {
    return new Map();
  }
}

/** Ham sorgu sonuçlarını panelin veri sözleşmesine çevirir. */
export function mapLive({ profiles, postCounts, roomRows, reportRows, alertRows = [], giftRows, notifRows, seriesRows, callRows, authUsers }) {
  const profileById = new Map(profiles.map((p) => [p.id, p]));
  const postsBy = new Map(postCounts.map((r) => [r.author_id, r.n]));

  const roomsBy = new Map();
  for (const r of roomRows) roomsBy.set(r.owner_id, (roomsBy.get(r.owner_id) ?? 0) + 1);

  const reportsAgainst = new Map();
  for (const r of reportRows) {
    if (r.target_user) reportsAgainst.set(r.target_user, (reportsAgainst.get(r.target_user) ?? 0) + 1);
  }

  const members = profiles.map((p) => {
    const auth = authUsers.get(p.id);
    return {
      id: p.id,
      name: p.display_name || p.handle || "İsimsiz üye",
      handle: p.handle ? `@${p.handle}` : "",
      email: auth?.email ?? "",
      status: auth?.banned ? "suspended" : "active",
      role: "member",
      joined: stamp(p.created_at),
      lastSeen: stamp(auth?.lastSignIn ?? p.last_seen_at),
      country: "—",
      device: "Android",
      reports: reportsAgainst.get(p.id) ?? 0,
      posts: postsBy.get(p.id) ?? 0,
      rooms: roomsBy.get(p.id) ?? 0,
    };
  });

  // Otomatik tarama uyarıları: regex eşleşmeleri kullanıcı raporlarından önce gösterilir.
  const autoReports = alertRows.map((a) => ({
    id: a.id,
    type: a.source === "room_messages" ? "Yayın" : "Mesaj",
    target: a.handle ? `@${a.handle}` : "—",
    reason: `Otomatik tarama: ${a.category}`,
    severity: a.severity,
    reporter: "otomatik (regex)",
    time: stamp(a.created_at),
    excerpt: a.excerpt || "",
    status: a.status === "resolved" ? "resolved" : "open",
  }));

  const reports = [...autoReports, ...reportRows.map((r) => ({
    id: r.id,
    type: REPORT_TYPES[r.kind] ?? "Yayın",
    target: r.target ? `@${r.target}` : String(r.target_user ?? "—").slice(0, 8),
    reason: r.reason || "Belirtilmedi",
    severity: r.kind === "user" ? "high" : "medium",
    reporter: r.reporter ? `@${r.reporter}` : "silinmiş hesap",
    time: stamp(r.created_at),
    excerpt: r.details || r.reason || "",
    status: "open",
  }))];

  const rooms = roomRows.map((r) => {
    const host = profileById.get(r.owner_id);
    const open = r.status !== "closed";
    return {
      id: r.id,
      name: r.title || "Başlıksız oda",
      host: host?.handle ? `@${host.handle}` : "—",
      category: ROOM_CATEGORIES.includes(r.category) ? r.category : r.kind === "voice" ? "Sohbet" : "Yayın",
      listeners: r.members ?? 0,
      speakers: Math.min(r.members ?? 0, 8),
      duration: duration(r.created_at, r.closed_at),
      status: open ? "live" : "idle",
      reports: 0,
    };
  });

  const transactions = giftRows.map((g) => ({
    id: g.id,
    user: g.sender ? `@${g.sender}` : "—",
    type: "Hediye",
    amount: (g.cost ?? 0) * (g.qty ?? 1),
    status: "completed",
    date: stamp(g.created_at),
  }));

  const notifications = notifRows.map((n) => ({
    id: n.id,
    title: n.body || n.kind || "Bildirim",
    audience: n.handle ? `@${n.handle}` : "—",
    sent: stamp(n.created_at),
    opened: n.read_at ? 1 : 0,
  }));

  const series = { dau: [], signups: [], revenue: [], messages: [] };
  for (const row of seriesRows) {
    series.dau.push(row.dau ?? 0);
    series.signups.push(row.signups ?? 0);
    series.revenue.push(row.revenue ?? 0);
    series.messages.push(row.messages ?? 0);
  }

  const agora = callRows.map((c) => {
    const p = profileById.get(c.user_id);
    return {
      memberId: c.user_id,
      name: p?.display_name ?? undefined,
      handle: p?.handle ? `@${p.handle}` : undefined,
      status: "active",
      seconds: (c.minutes ?? 0) * 60,
      sessions: c.sessions ?? 0,
      longest: (c.longest ?? 0) * 60,
      lastAt: stamp(c.last_at),
      quality: "iyi",
    };
  });

  return { members, reports, rooms, transactions, notifications, series, agora };
}


const supabaseBase = (env) =>
  (env.SUPABASE_URL || "https://ryyjcevrlossytntfajk.supabase.co").replace(/\/$/, "");

/**
 * Supabase kimliğinde kullanıcıyı yasaklar veya yasağı kaldırır.
 * Yasaklı kullanıcı yeni oturum açamaz; uygulama girişte "user_banned" hatası alır.
 */
export async function setUserBan(env, userId, banned) {
  if (!env.SUPABASE_SERVICE_ROLE_KEY) {
    return { ok: false, error: "SUPABASE_SERVICE_ROLE_KEY tanımlı değil" };
  }
  if (!/^[0-9a-fA-F-]{36}$/.test(String(userId))) {
    return { ok: false, error: "Geçersiz kullanıcı kimliği" };
  }
  try {
    const res = await fetch(`${supabaseBase(env)}/auth/v1/admin/users/${userId}`, {
      method: "PUT",
      headers: {
        apikey: env.SUPABASE_SERVICE_ROLE_KEY,
        Authorization: `Bearer ${env.SUPABASE_SERVICE_ROLE_KEY}`,
        "content-type": "application/json",
      },
      body: JSON.stringify({ ban_duration: banned ? "876000h" : "none" }),
    });
    if (!res.ok) {
      const text = await res.text();
      return { ok: false, error: `Supabase ${res.status}: ${text.slice(0, 160)}` };
    }
    return { ok: true, banned };
  } catch (error) {
    return { ok: false, error: String(error?.message ?? error).slice(0, 160) };
  }
}

/**
 * Jeton yükleme talebi oluşturur. Bakiye değişmez; farklı bir yönetici
 * onaylayana kadar talep beklemede kalır.
 */
export async function grantCoins(env, { target, amount, reason, actor, confirm }) {
  if (!env.NEON_DATABASE_URL) return { ok: false, error: "NEON_DATABASE_URL tanımlı değil" };
  if (confirm !== true) {
    return { ok: false, error: "Jeton talebi için onay gerekli." };
  }
  const maxGrant = Math.min(100000, Math.max(1, Number(env.ADMIN_COIN_GRANT_MAX) || 25000));
  const value = Number(amount);
  if (!Number.isInteger(value) || value <= 0 || value > maxGrant) {
    return { ok: false, error: `Jeton miktarı 1-${maxGrant} arasında tam sayı olmalı.` };
  }
  const key = String(target ?? "").trim();
  if (!key) return { ok: false, error: "Kullanıcı kimliği veya kullanıcı adı gerekli." };
  const rawNote = String(reason ?? "").trim();
  if (rawNote.length < 3) {
    return { ok: false, error: "Denetim için en az 3 karakterlik bir yükleme notu yaz." };
  }
  const requester = String(actor ?? "").trim();
  if (!requester) return { ok: false, error: "Talebi oluşturan yönetici belirlenemedi." };
  try {
    const { neon } = await import("@neondatabase/serverless");
    const sql = neon(env.NEON_DATABASE_URL);
    const rows = /^[0-9a-fA-F-]{36}$/.test(key)
      ? await sql.query("select id, handle, display_name, coins from profiles where id = $1::uuid", [key])
      : await sql.query(
          "select id, handle, display_name, coins from profiles where lower(handle) = lower(ltrim($1, '@')) limit 1",
          [key],
        );
    const user = rows[0];
    if (!user) return { ok: false, error: "Kullanıcı bulunamadı." };
    const note = rawNote.slice(0, 180);
    const suspicious = value >= Math.max(10000, Math.floor(maxGrant * 0.8));
    const inserted = await sql.query(
      `insert into admin_coin_requests (target_user, amount, reason, requested_by, suspicious)
       values ($1::uuid, $2::int, $3::text, $4::text, $5::boolean)
       returning id, created_at`,
      [user.id, value, note, requester, suspicious],
    );
    const request = inserted[0];
    return {
      ok: true,
      pending: true,
      requestId: request?.id ?? null,
      userId: user.id,
      handle: user.handle,
      name: user.display_name,
      amount: value,
      reason: note,
      suspicious,
      requestedBy: requester,
      message: "Jeton talebi ikinci yönetici onayına gönderildi.",
    };
  } catch (error) {
    return { ok: false, error: String(error?.message ?? error).slice(0, 180) };
  }
}

/** Bekleyen jeton taleplerini listeler. */
export async function coinRequests(env) {
  if (!env.NEON_DATABASE_URL) return { items: [] };
  try {
    const { neon } = await import("@neondatabase/serverless");
    const sql = neon(env.NEON_DATABASE_URL);
    const rows = await sql.query(
      `select r.id, r.amount, r.reason, r.requested_by, r.suspicious, r.created_at,
              p.id as user_id, p.handle, p.display_name
       from admin_coin_requests r
       join profiles p on p.id = r.target_user
       where r.status = 'pending'
       order by r.created_at asc
       limit 100`,
    );
    return {
      items: rows.map((row) => ({
        id: row.id,
        userId: row.user_id,
        handle: row.handle,
        name: row.display_name,
        amount: row.amount,
        reason: row.reason,
        requestedBy: row.requested_by,
        suspicious: Boolean(row.suspicious),
        createdAt: row.created_at,
      })),
    };
  } catch (error) {
    return { items: [], error: String(error?.message ?? error).slice(0, 180) };
  }
}

/** İkinci yönetici onayıyla jeton talebini uygular. */
export async function approveCoinGrant(env, { id, actor }) {
  if (!env.NEON_DATABASE_URL) return { ok: false, error: "NEON_DATABASE_URL tanımlı değil" };
  if (!/^[0-9a-fA-F-]{36}$/.test(String(id ?? ""))) {
    return { ok: false, error: "Geçersiz jeton talebi." };
  }
  const reviewer = String(actor ?? "").trim();
  if (!reviewer) return { ok: false, error: "Onaylayan yönetici belirlenemedi." };
  const dailyLimit = Math.min(1000000, Math.max(1, Number(env.ADMIN_COIN_DAILY_LIMIT) || 100000));
  try {
    const { neon } = await import("@neondatabase/serverless");
    const sql = neon(env.NEON_DATABASE_URL);
    const rows = await sql.query(
      `select r.id, r.target_user, r.amount, r.reason, r.requested_by, p.handle, p.display_name
       from admin_coin_requests r
       join profiles p on p.id = r.target_user
       where r.id = $1::uuid and r.status = 'pending'`,
      [id],
    );
    const request = rows[0];
    if (!request) return { ok: false, error: "Talep bulunamadı veya daha önce sonuçlandırıldı." };
    if (request.requested_by === reviewer) {
      return { ok: false, error: "Aynı yönetici kendi jeton talebini onaylayamaz." };
    }
    const dailyRows = await sql.query(
      `select coalesce(sum(delta), 0)::int as total
       from coin_ledger
       where kind = 'admin' and delta > 0
         and created_at >= date_trunc('day', now())`,
    );
    const usedToday = Number(dailyRows[0]?.total) || 0;
    if (usedToday + Number(request.amount) > dailyLimit) {
      return {
        ok: false,
        error: `Günlük yönetici jeton limiti aşıldı. Kalan: ${Math.max(0, dailyLimit - usedToday)}.`,
      };
    }
    const updated = await sql.query(
      `with claimed as (
         update admin_coin_requests
         set status = 'approved', reviewed_by = $2::text, reviewed_at = now()
         where id = $1::uuid and status = 'pending' and requested_by <> $2::text
         returning target_user, amount, reason
       ), upd as (
         update profiles p set coins = p.coins + c.amount
         from claimed c where p.id = c.target_user
         returning p.id, p.coins, c.amount, c.reason
       ), log as (
         insert into coin_ledger (user_id, delta, reason, kind)
         select id, amount, 'Admin: ' || reason, 'admin' from upd
       )
       select id, coins, amount from upd`,
      [id, reviewer],
    );
    const row = updated[0];
    if (!row) return { ok: false, error: "Talep onaylanamadı; başka bir yönetici işlemiş olabilir." };
    return {
      ok: true,
      requestId: id,
      userId: request.target_user,
      handle: request.handle,
      name: request.display_name,
      amount: Number(row.amount),
      coins: row.coins ?? null,
      requestedBy: request.requested_by,
      reviewedBy: reviewer,
      dailyUsed: usedToday + Number(row.amount),
      dailyLimit,
    };
  } catch (error) {
    return { ok: false, error: String(error?.message ?? error).slice(0, 180) };
  }
}

/** Bekleyen jeton talebini reddeder. */
export async function rejectCoinGrant(env, { id, actor }) {
  if (!env.NEON_DATABASE_URL) return { ok: false, error: "NEON_DATABASE_URL tanımlı değil" };
  if (!/^[0-9a-fA-F-]{36}$/.test(String(id ?? ""))) {
    return { ok: false, error: "Geçersiz jeton talebi." };
  }
  const reviewer = String(actor ?? "").trim();
  if (!reviewer) return { ok: false, error: "Reddeden yönetici belirlenemedi." };
  try {
    const { neon } = await import("@neondatabase/serverless");
    const sql = neon(env.NEON_DATABASE_URL);
    const rows = await sql.query(
      `update admin_coin_requests
       set status = 'rejected', reviewed_by = $2::text, reviewed_at = now()
       where id = $1::uuid and status = 'pending'
       returning target_user, amount, requested_by`,
      [id, reviewer],
    );
    const row = rows[0];
    if (!row) return { ok: false, error: "Talep bulunamadı veya daha önce sonuçlandırıldı." };
    return {
      ok: true,
      requestId: id,
      userId: row.target_user,
      amount: row.amount,
      requestedBy: row.requested_by,
      reviewedBy: reviewer,
    };
  } catch (error) {
    return { ok: false, error: String(error?.message ?? error).slice(0, 180) };
  }
}

/** Kullanıcı itirazlarını yönetici incelemesi için listeler. */
export async function moderationAppeals(env) {
  if (!env.NEON_DATABASE_URL) return { items: [] };
  try {
    const { neon } = await import("@neondatabase/serverless");
    const sql = neon(env.NEON_DATABASE_URL);
    const rows = await sql.query(
      `select ap.id, ap.body, ap.status, ap.created_at,
              p.handle, p.display_name,
              al.category, al.severity, al.excerpt, al.created_at as alert_created_at,
              greatest(0, extract(epoch from (now() - al.created_at)) / 60)::int as wait_minutes,
              (select count(*)::int from moderation_alerts a2
                where a2.user_id = al.user_id and a2.created_at >= now() - interval '90 days') as prior_alerts,
              (select coalesce(sum(case a2.severity
                    when 'critical' then 8 when 'high' then 5 when 'medium' then 3 else 1 end), 0)::int
                 from moderation_alerts a2
                where a2.user_id = al.user_id and a2.created_at >= now() - interval '90 days') as violation_score
       from moderation_appeals ap
       join moderation_alerts al on al.id = ap.alert_id
       join profiles p on p.id = ap.user_id
       where ap.status = 'pending'
       order by ap.created_at asc
       limit 100`,
    );
    return {
      items: rows.map((row) => ({
        id: row.id,
        body: row.body,
        status: row.status,
        createdAt: row.created_at,
        category: row.category,
        severity: row.severity,
        excerpt: row.excerpt,
        handle: row.handle,
        name: row.display_name,
        alertCreatedAt: row.alert_created_at,
        waitMinutes: Number(row.wait_minutes) || 0,
        priorAlerts: Number(row.prior_alerts) || 0,
        violationScore: Number(row.violation_score) || 0,
      })),
    };
  } catch (error) {
    return { items: [], error: String(error?.message ?? error).slice(0, 180) };
  }
}

/** Bir kullanıcı itirazını kabul eder veya reddeder. */
export async function reviewModerationAppeal(env, { id, status, note }) {
  if (!env.NEON_DATABASE_URL) return { ok: false, error: "NEON_DATABASE_URL tanımlı değil" };
  if (!/^[0-9a-fA-F-]{36}$/.test(String(id ?? ""))) {
    return { ok: false, error: "Geçersiz itiraz kimliği." };
  }
  if (!["approved", "rejected"].includes(status)) {
    return { ok: false, error: "Geçersiz itiraz kararı." };
  }
  const reviewerNote = String(note ?? "").trim().slice(0, 500);
  try {
    const { neon } = await import("@neondatabase/serverless");
    const sql = neon(env.NEON_DATABASE_URL);
    const rows = await sql.query(
      `with reviewed as (
         update moderation_appeals
         set status = $2::text,
             reviewer_note = nullif($3::text, ''),
             reviewed_at = now(),
             updated_at = now()
         where id = $1::uuid and status = 'pending'
         returning alert_id, user_id, status
       ), resolved_alert as (
         update moderation_alerts al
         set status = 'resolved'
         from reviewed r
         where al.id = r.alert_id and $2::text = 'approved'
       )
       select alert_id, user_id, status from reviewed`,
      [id, status, reviewerNote],
    );
    const row = rows[0];
    if (!row) return { ok: false, error: "İtiraz bulunamadı veya daha önce sonuçlandırıldı." };
    return {
      ok: true,
      alertId: row.alert_id,
      userId: row.user_id,
      status: row.status,
      note: reviewerNote,
    };
  } catch (error) {
    return { ok: false, error: String(error?.message ?? error).slice(0, 180) };
  }
}

/** Neon + Supabase verisini okur; bağlantı yoksa null. */
export async function liveData(env) {
  if (!env.NEON_DATABASE_URL) return null;
  // Dinamik içe aktarma: sürücü yüklenemezse panel D1 ile çalışmaya devam eder.
  const { neon } = await import("@neondatabase/serverless");
  const sql = neon(env.NEON_DATABASE_URL);

  const [profiles, postCounts, roomRows, reportRows, alertRows, giftRows, notifRows, seriesRows, callRows, authUsers] =
    await Promise.all([
      sql.query(
        "select id, handle, display_name, created_at, last_seen_at from profiles order by created_at desc limit 1000",
      ),
      sql.query("select author_id, count(*)::int as n from posts group by 1"),
      sql.query(
        `select r.id, r.owner_id, r.title, r.category, r.kind, r.status, r.created_at, r.closed_at,
                coalesce(m.c, 0)::int as members
           from rooms r
           left join (select room_id, count(*) as c from room_members group by 1) m on m.room_id = r.id
          order by r.created_at desc limit 500`,
      ),
      sql.query(
        `select r.id, r.reporter_id, r.target_user, r.kind, r.reason, r.details, r.created_at,
                rp.handle as reporter, tp.handle as target
           from reports r
           left join profiles rp on rp.id = r.reporter_id
           left join profiles tp on tp.id = r.target_user
          order by r.created_at desc limit 500`,
      ),
      sql.query(
        `select a.id, a.source, a.category, a.severity, a.excerpt, a.status, a.created_at,
                p.handle
           from moderation_alerts a
           left join profiles p on p.id = a.user_id
          order by a.created_at desc limit 300`,
      ),
      sql.query(
        `select g.id, g.sender_id, g.recipient_id, g.gift, g.qty, g.cost, g.created_at,
                sp.handle as sender, rp.handle as recipient
           from gift_sends g
           left join profiles sp on sp.id = g.sender_id
           left join profiles rp on rp.id = g.recipient_id
          order by g.created_at desc limit 200`,
      ),
      sql.query(
        `select n.id, n.user_id, n.kind, n.body, n.created_at, n.read_at, p.handle
           from notifications n
           left join profiles p on p.id = n.user_id
          order by n.created_at desc limit 200`,
      ),
      sql.query(
        `select to_char(d, 'YYYY-MM-DD') as day,
                (select count(*) from profiles p where p.created_at::date = d::date)::int as signups,
                (select count(*) from messages m where m.created_at::date = d::date)::int as messages,
                (select count(distinct m.sender_id) from messages m where m.created_at::date = d::date)::int as dau,
                (select coalesce(sum(g.cost), 0) from gift_sends g where g.created_at::date = d::date)::int as revenue
           from generate_series(current_date - interval '29 days', current_date, interval '1 day') d
          order by 1`,
      ),
      sql.query(
        `select user_id, count(*)::int as sessions, coalesce(sum(minutes), 0)::int as minutes,
                coalesce(max(minutes), 0)::int as longest, max(started_at) as last_at
           from call_sessions group by 1`,
      ),
      supabaseUsers(env),
    ]);

  return mapLive({ profiles, postCounts, roomRows, reportRows, alertRows, giftRows, notifRows, seriesRows, callRows, authUsers });
}


/** Panel akışı için verilen zamandan sonraki otomatik tarama uyarıları. */
export async function alertsSince(env, iso) {
  if (!env.NEON_DATABASE_URL) return [];
  try {
    const { neon } = await import("@neondatabase/serverless");
    const sql = neon(env.NEON_DATABASE_URL);
    const rows = await sql.query(
      `select a.id, a.source, a.category, a.severity, a.excerpt, a.status, a.created_at, p.handle
         from moderation_alerts a
         left join profiles p on p.id = a.user_id
        where a.created_at > $1::timestamptz
        order by a.created_at asc limit 50`,
      [iso],
    );
    return rows.map((a) => ({
      id: a.id,
      type: a.source === "room_messages" ? "Yayın" : "Mesaj",
      target: a.handle ? `@${a.handle}` : "—",
      reason: `Otomatik tarama: ${a.category}`,
      severity: a.severity,
      reporter: "otomatik (regex)",
      time: stamp(a.created_at),
      excerpt: a.excerpt || "",
      status: "open",
      createdAt: a.created_at,
    }));
  } catch {
    return [];
  }
}


/**
 * Bir kullanıcının sohbetlerindeki mesajları, verilen anahtar koduyla çözer.
 * Kod yanlışsa ilgili satırlar null döner ve `locked` sayısı artar; içerik asla
 * kod olmadan açığa çıkmaz.
 */
export async function decryptUserMessages(env, userId, code) {
  if (!env.NEON_DATABASE_URL) {
    return { ok: false, error: "NEON_DATABASE_URL tanımlı değil" };
  }
  if (!/^[0-9a-fA-F-]{36}$/.test(String(userId))) {
    return { ok: false, error: "Geçersiz kullanıcı kimliği" };
  }
  try {
    const { neon } = await import("@neondatabase/serverless");
    const sql = neon(env.NEON_DATABASE_URL);
    const rows = await sql.query(
      `select m.id, m.conversation_id, m.created_at, m.body,
              p.handle as sender,
              (m.sender_id = $1::uuid) as mine,
              chat_decrypt(m.body, $2::text) as plain
         from messages m
         join conversation_members cm
           on cm.conversation_id = m.conversation_id and cm.user_id = $1::uuid
         left join profiles p on p.id = m.sender_id
        order by m.created_at desc
        limit 200`,
      [userId, code],
    );
    const messages = rows.map((r) => {
      const stored = typeof r.body === "string" ? r.body : "";
      const encrypted = stored.startsWith("enc:v1:");
      return {
        id: r.id,
        conversation: r.conversation_id,
        sender: r.sender ? `@${r.sender}` : "—",
        mine: Boolean(r.mine),
        time: stamp(r.created_at),
        encrypted,
        text: r.plain ?? null,
      };
    });
    const locked = messages.filter((m) => m.encrypted && (m.text === null || m.text === "")).length;
    const opened = messages.filter((m) => m.text !== null && m.text !== undefined).length;
    return { ok: true, messages, locked, opened };
  } catch (error) {
    return { ok: false, error: String(error?.message ?? error).slice(0, 160) };
  }
}

/** Canlı veri varsa döndürür; hata durumunda panelin çalışmasını engellemez. */
export async function safeLive(env) {
  try {
    return { data: await liveData(env), error: null };
  } catch (error) {
    return { data: null, error: String(error?.message ?? error).slice(0, 120) };
  }
}
