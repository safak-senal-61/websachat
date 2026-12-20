import { KINDS, json, safeEqual, upsert } from "../../_shared.js";

/**
 * Uygulama arka ucu ve webhook'lar için veri girişi.
 * Kimlik: Authorization: Bearer <INGEST_SECRET>
 *   POST /v1/ingest/<kind>   gövde: nesne veya nesne dizisi ({ id, ...alanlar })
 *   POST /v1/ingest/agora    gövde: { memberId, seconds, quality? } (oturum bitişi başına)
 * kind: members, reports, rooms, transactions, stats (gün için id = YYYY-MM-DD)
 */
export async function onRequestPost({ request, env, params }) {
  const secret = (request.headers.get("authorization") ?? "").replace(/^Bearer\s+/i, "");
  if (!env.INGEST_SECRET || !safeEqual(secret, env.INGEST_SECRET)) return json({ error: "Yetkisiz" }, 401);
  const kind = (params.path ?? [])[0];
  const body = await request.json().catch(() => null);
  if (!body) return json({ error: "Geçersiz gövde" }, 400);

  if (kind === "agora") {
    const items = Array.isArray(body) ? body : [body];
    for (const it of items) {
      const seconds = Math.max(0, Math.floor(Number(it.seconds)));
      if (!it.memberId || !Number.isFinite(seconds)) return json({ error: "memberId ve seconds gerekli" }, 400);
      const quality = ["iyi", "orta", "zayıf"].includes(it.quality) ? it.quality : "iyi";
      const week = new Date(Date.now() - ((new Date().getUTCDay() + 6) % 7) * 864e5).toISOString().slice(0, 10);
      const row = await env.DB.prepare("SELECT week FROM agora_usage WHERE member_id=?").bind(String(it.memberId)).first();
      const fresh = !row || row.week !== week; // haftalık toplam: yeni haftada sıfırdan başlar
      await env.DB.prepare(
        `INSERT INTO agora_usage (member_id,seconds,sessions,longest,last_at,quality,week)
         VALUES (?1,?2,1,?2,strftime('%Y-%m-%dT%H:%M:%fZ','now'),?3,?4)
         ON CONFLICT(member_id) DO UPDATE SET
           seconds = CASE WHEN ?5 THEN ?2 ELSE seconds + ?2 END,
           sessions = CASE WHEN ?5 THEN 1 ELSE sessions + 1 END,
           longest = CASE WHEN ?5 THEN ?2 ELSE MAX(longest, ?2) END,
           last_at = strftime('%Y-%m-%dT%H:%M:%fZ','now'), quality = ?3, week = ?4`,
      )
        .bind(String(it.memberId), seconds, quality, week, fresh ? 1 : 0)
        .run();
    }
    return json({ ok: true, count: items.length });
  }

  if (!KINDS.includes(kind) || ["flags", "team", "settings", "notifications"].includes(kind)) {
    return json({ error: "Bilinmeyen tür" }, 400);
  }
  const items = Array.isArray(body) ? body : [body];
  for (const it of items) {
    if (!it || !it.id) return json({ error: "Her kayıtta id gerekli" }, 400);
    await upsert(env, kind, String(it.id), it);
  }
  return json({ ok: true, count: items.length });
}

export const onRequest = () => json({ error: "Yalnızca POST" }, 405);
