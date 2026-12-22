import { KINDS, audit, clock, json, newId, stamp, upsert } from "../../_shared.js";
import {
  alertsSince,
  decryptUserMessages,
  grantCoins,
  moderationAppeals,
  reviewModerationAppeal,
  safeLive,
  setUserBan,
} from "../../_live.js";

const parse = (r) => ({ ...JSON.parse(r.data), _created: r.created_at });

async function list(env, kind, limit = 500) {
  const { results } = await env.DB.prepare(
    "SELECT data, created_at FROM records WHERE kind=? ORDER BY created_at DESC LIMIT ?",
  )
    .bind(kind, limit)
    .all();
  return results.map(parse);
}

const withTime = (r) => {
  const { _created, ...rest } = r;
  return { ...rest, time: clock(_created) };
};
const strip = ({ _created, ...rest }) => rest;

async function bootstrap(env, email) {
  // Ekip boşsa giriş yapan yönetici sahip olarak eklenir.
  const team = await list(env, "team");
  if (!email.startsWith("service:") && !team.some((t) => t.email === email)) {
    await upsert(env, "team", email, {
      name: email.split("@")[0],
      email,
      role: team.length === 0 ? "owner" : "admin",
      lastActive: "şimdi",
      status: "active",
    });
  }
  if ((await list(env, "flags", 1)).length === 0) {
    const defaults = [
      ["voice_rooms", "Sesli odalar", "Sesli oda oluşturma ve katılma", true],
      ["party_games", "Parti oyunları", "Odalarda oyun başlatma", true],
      ["gifts", "Hediyeler", "Canlı yayında hediye gönderme", true],
      ["video_chat", "Görüntülü sohbet", "Eşleşmeli görüntülü görüşme", true],
    ];
    for (const [key, name, description, enabled] of defaults) {
      await upsert(env, "flags", key, { key, name, description, enabled, rollout: enabled ? 100 : 0 });
    }
  }
  const settings = (await list(env, "settings")).find((s) => s.id === "main") ?? {};
  const days = Number(settings.retentionDays) || 90;
  await env.DB.prepare("DELETE FROM audit WHERE at < datetime('now', ?)").bind(`-${days} days`).run();

  const [members, reports, rooms, transactions, flags, teamNow, notifications, stats] = await Promise.all(
    ["members", "reports", "rooms", "transactions", "flags", "team", "notifications", "stats"].map((k) => list(env, k)),
  );
  const { results: auditRows } = await env.DB.prepare(
    "SELECT id, at, actor, action, target, ip, severity FROM audit ORDER BY id DESC LIMIT 500",
  ).all();

  const series = { dau: [], signups: [], revenue: [], messages: [] };
  [...stats].sort((a, b) => String(a.id).localeCompare(String(b.id))).slice(-30).forEach((d) => {
    series.dau.push(Number(d.dau) || 0);
    series.signups.push(Number(d.signups) || 0);
    series.revenue.push(Number(d.revenue) || 0);
    series.messages.push(Number(d.messages) || 0);
  });

  // Neon + Supabase bağlıysa gerçek veri kullanılır; değilse D1 kayıtları kalır.
  const live = await safeLive(env);
  const real = live.data;

  return {
    members: real ? real.members : members.map(strip),
    reports: real ? real.reports : reports.map(withTime),
    rooms: real ? real.rooms : rooms.map(strip),
    transactions: real
      ? real.transactions
      : transactions.map((t) => ({ ...strip(t), date: stamp(t._created) })),
    flags: flags.map(strip),
    team: teamNow.map(strip),
    notifications: real ? real.notifications : notifications.map((n) => ({ ...strip(n), sent: stamp(n._created) })),
    audit: auditRows.map((a) => ({
      id: `A${a.id}`,
      actor: a.actor,
      action: a.action,
      target: a.target,
      ip: a.ip,
      time: stamp(a.at.endsWith("Z") ? a.at : `${a.at.replace(" ", "T")}Z`),
      severity: a.severity,
    })),
    settings,
    series: real ? real.series : series,
    hasData: real ? real.members.length > 0 : stats.length > 0,
    liveSource: real ? "neon+supabase" : live.error ? "d1" : "d1",
    liveError: live.error ?? undefined,
  };
}

async function agoraUsage(env) {
  const live = await safeLive(env);
  if (live.data) return { users: live.data.agora };
  const { results } = await env.DB.prepare(
    "SELECT member_id, seconds, sessions, longest, last_at, quality FROM agora_usage ORDER BY seconds DESC LIMIT 500",
  ).all();
  const members = new Map((await list(env, "members")).map((m) => [m.id, m]));
  return {
    users: results.map((r) => {
      const m = members.get(r.member_id);
      return {
        memberId: r.member_id,
        name: m?.name,
        handle: m?.handle,
        status: m?.status,
        seconds: r.seconds,
        sessions: r.sessions,
        longest: r.longest,
        lastAt: stamp(r.last_at),
        quality: r.quality,
      };
    }),
  };
}

export async function onRequest({ request, env, params, data }) {
  const email = data.email;
  const path = (params.path ?? []).join("/");
  const method = request.method;
  const body = ["POST", "PATCH", "PUT"].includes(method) ? await request.json().catch(() => null) : null;

  if (method === "GET" && path === "me") return json({ email });
  if (method === "GET" && path === "bootstrap") return json(await bootstrap(env, email));
  if (method === "GET" && path === "agora-usage") return json(await agoraUsage(env));

  if (method === "GET" && path === "moderation/appeals") {
    return json(await moderationAppeals(env));
  }

  if (method === "POST" && path === "moderation/appeals/review") {
    const id = String(body?.id ?? "").trim();
    const status = String(body?.status ?? "").trim();
    const note = String(body?.note ?? "").trim();
    const result = await reviewModerationAppeal(env, { id, status, note });
    await audit(
      env,
      request,
      email,
      result.ok ? `moderasyon itirazı ${status === "approved" ? "kabul" : "ret"}` : "moderasyon itirazı incelenemedi",
      result.ok ? result.userId : id,
      result.ok ? "warning" : "info",
    );
    if (!result.ok) return json({ error: result.error ?? "İtiraz incelenemedi." }, 400);
    return json(result);
  }

  // Gerçek push: Worker'a (OneSignal) iletilir; sonuç panele aynen döner.
  if (method === "POST" && path === "push") {
    const title = String(body?.title ?? "").trim();
    const text = String(body?.body ?? "").trim();
    const audience = body?.audience === "user" ? "user" : "all";
    const handle = String(body?.handle ?? "").trim();
    if (!title || !text) return json({ error: "Başlık ve mesaj gerekli." }, 400);
    if (!env.INGEST_SECRET) return json({ error: "INGEST_SECRET tanımlı değil." }, 503);
    const base = env.WORKER_URL || "https://websachat-api.websachat.workers.dev";
    let res;
    try {
      res = await fetch(`${base}/v1/admin/push`, {
        method: "POST",
        headers: { "content-type": "application/json", authorization: `Bearer ${env.INGEST_SECRET}` },
        body: JSON.stringify({ title, body: text, audience, handle }),
      });
    } catch {
      return json({ error: "Sunucuya ulaşılamadı." }, 502);
    }
    const out = await res.json().catch(() => ({}));
    await audit(
      env,
      request,
      email,
      res.ok ? `push gönderildi (${audience === "user" ? "@" + handle : "herkes"})` : "push gönderimi başarısız",
      audience === "user" ? handle : "tüm kullanıcılar",
      res.ok ? "info" : "warning",
    );
    if (!res.ok) return json({ error: out?.detail || out?.error?.message || `Gönderilemedi (${res.status})` }, 502);
    return json({ ok: true, detail: out?.detail ?? "" });
  }

  if (method === "POST" && path === "coins/grant") {
    const target = String(body?.target ?? "").trim();
    const amount = Number(body?.amount);
    const reason = String(body?.reason ?? "").trim();
    const result = await grantCoins(env, {
      target,
      amount,
      reason,
      actor: email,
      confirm: body?.confirm === true,
    });
    await audit(
      env,
      request,
      email,
      result.ok ? `jeton yüklendi (+${result.amount})` : "jeton yükleme başarısız",
      result.ok ? result.userId : target,
      result.ok ? "warning" : "info",
    );
    if (!result.ok) return json({ error: result.error ?? "Jeton yüklenemedi." }, 400);
    return json(result);
  }

  // Mesaj çözme: yalnızca doğru anahtar kodu verildiğinde içerik açılır ve her
  // deneme denetim kaydına yazılır.
  if (method === "POST" && path === "decrypt-messages") {
    const userId = String(body?.userId ?? "");
    const code = String(body?.code ?? "");
    if (!/^[0-9a-fA-F-]{36}$/.test(userId)) return json({ error: "Geçersiz kullanıcı" }, 400);
    if (code.trim().length < 8) return json({ error: "Anahtar kodu en az 8 karakter olmalı." }, 400);
    const result = await decryptUserMessages(env, userId, code.trim());
    await audit(
      env,
      request,
      email,
      result.ok ? `mesaj çözme denemesi (${result.opened}/${result.messages.length} açıldı)` : "mesaj çözme başarısız",
      userId,
      "critical",
    );
    if (!result.ok) return json({ error: result.error ?? "Çözme başarısız" }, 502);
    return json(result);
  }

  if (method === "GET" && path === "reports/new") {
    const after = new URL(request.url).searchParams.get("after") ?? "1970-01-01T00:00:00Z";
    const { results } = await env.DB.prepare(
      "SELECT data, created_at FROM records WHERE kind='reports' AND created_at > ? ORDER BY created_at ASC LIMIT 50",
    )
      .bind(after)
      .all();
    // Otomatik tarama uyarıları da akışa eklenir; panel açıkken anında görünür.
    const autoAlerts = await alertsSince(env, after);
    const merged = [
      ...results.map((r) => ({ ...withTime(parse(r)), createdAt: r.created_at })),
      ...autoAlerts,
    ].sort((a, b) => String(a.createdAt).localeCompare(String(b.createdAt)));
    return json({ reports: merged });
  }

  // Genel kayıt işlemleri: /records/:kind[/:id]
  const m = path.match(/^records\/([a-z]+)(?:\/([^/]+))?$/);
  if (m && KINDS.includes(m[1])) {
    const [, kind, id] = m;
    if (method === "POST" && !id && body) {
      const rid = String(body.id ?? newId(kind[0]));
      const saved = await upsert(env, kind, rid, body);
      await audit(env, request, email, `${kind} oluşturuldu`, rid);
      return json(saved, 201);
    }
    if ((method === "PATCH" || method === "PUT") && id && body) {
      const saved = await upsert(env, kind, id, body);
      const keys = Object.keys(body).join(", ");
      await audit(env, request, email, `${kind} güncellendi (${keys})`, id, kind === "members" && body.status === "suspended" ? "warning" : "info");
      // Üye askıya alınınca Supabase kimliği de yasaklanır: kullanıcı yeni oturum açamaz.
      if (kind === "members" && (body.status === "suspended" || body.status === "active")) {
        const banned = body.status === "suspended";
        const result = await setUserBan(env, id, banned);
        await audit(
          env,
          request,
          email,
          banned ? "üye yasaklandı" : "üye yasağı kaldırıldı",
          id,
          banned ? "critical" : "info",
        );
        return json({ ...saved, banSync: result });
      }
      return json(saved);
    }
    if (method === "DELETE" && id) {
      await env.DB.prepare("DELETE FROM records WHERE kind=? AND id=?").bind(kind, id).run();
      await audit(env, request, email, `${kind} silindi`, id, "warning");
      return json({ ok: true });
    }
  }

  return json({ error: "Bulunamadı" }, 404);
}
