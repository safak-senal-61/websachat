// Ortak yardımcılar: yanıtlar, Cloudflare Access JWT doğrulaması, denetim kaydı.

export const json = (body, status = 200, extra = {}) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json", "cache-control": "no-store", ...extra },
  });

const b64u = (s) => Uint8Array.from(atob(s.replace(/-/g, "+").replace(/_/g, "/")), (c) => c.charCodeAt(0));

let jwksCache = { at: 0, keys: [] };

async function jwks(team) {
  if (Date.now() - jwksCache.at < 3600_000 && jwksCache.keys.length) return jwksCache.keys;
  const res = await fetch(`https://${team}/cdn-cgi/access/certs`);
  if (!res.ok) throw new Error("certs");
  const body = await res.json();
  jwksCache = { at: Date.now(), keys: body.keys ?? [] };
  return jwksCache.keys;
}

/** Cloudflare Access JWT'sini doğrular; geçerliyse e-postayı döndürür. */
export async function verifyAccess(request, env, why = {}) {
  const token = request.headers.get("cf-access-jwt-assertion");
  if (!token || !env.ACCESS_AUD || !env.ACCESS_TEAM) return (why.r = "no-token"), null;
  const [h, p, s] = token.split(".");
  if (!h || !p || !s) return null;
  try {
    const header = JSON.parse(new TextDecoder().decode(b64u(h)));
    const claims = JSON.parse(new TextDecoder().decode(b64u(p)));
    const key = (await jwks(env.ACCESS_TEAM)).find((k) => k.kid === header.kid);
    if (!key || header.alg !== "RS256") return (why.r = "no-key"), null;
    const cryptoKey = await crypto.subtle.importKey(
      "jwk",
      key,
      { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
      false,
      ["verify"],
    );
    const ok = await crypto.subtle.verify(
      "RSASSA-PKCS1-v1_5",
      cryptoKey,
      b64u(s),
      new TextEncoder().encode(`${h}.${p}`),
    );
    if (!ok) return (why.r = "bad-signature"), null;
    const aud = Array.isArray(claims.aud) ? claims.aud : [claims.aud];
    if (!aud.includes(env.ACCESS_AUD)) return (why.r = "aud"), null;
    if (claims.iss !== `https://${env.ACCESS_TEAM}`) return (why.r = "iss"), null;
    if (!claims.exp || claims.exp * 1000 < Date.now()) return (why.r = "exp"), null;
    // Kullanıcı e-postası; hizmet jetonlarında (otomasyon) common_name gelir.
    return claims.email ?? (claims.common_name ? `service:${claims.common_name}` : null);
  } catch (e) {
    why.r = `error:${String(e && e.message).slice(0, 40)}`;
    return null;
  }
}

export function safeEqual(a, b) {
  if (typeof a !== "string" || typeof b !== "string" || a.length !== b.length) return false;
  let r = 0;
  for (let i = 0; i < a.length; i++) r |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return r === 0;
}

export async function audit(env, request, actor, action, target, severity = "info") {
  await env.DB.prepare("INSERT INTO audit (actor, action, target, ip, severity) VALUES (?,?,?,?,?)")
    .bind(actor, action, String(target).slice(0, 200), request.headers.get("cf-connecting-ip") ?? "", severity)
    .run();
}

export const clock = (iso) =>
  new Date(iso).toLocaleTimeString("tr-TR", { hour: "2-digit", minute: "2-digit", timeZone: "Europe/Istanbul" });
export const stamp = (iso) =>
  new Date(iso).toLocaleString("tr-TR", {
    day: "numeric",
    month: "short",
    hour: "2-digit",
    minute: "2-digit",
    timeZone: "Europe/Istanbul",
  });

export const KINDS = ["members", "reports", "rooms", "transactions", "flags", "team", "notifications", "stats", "settings"];

export async function upsert(env, kind, id, patch) {
  const row = await env.DB.prepare("SELECT data FROM records WHERE kind=? AND id=?").bind(kind, id).first();
  const data = { ...(row ? JSON.parse(row.data) : {}), ...patch, id };
  await env.DB.prepare(
    `INSERT INTO records (kind,id,data) VALUES (?,?,?)
     ON CONFLICT(kind,id) DO UPDATE SET data=excluded.data, updated_at=strftime('%Y-%m-%dT%H:%M:%fZ','now')`,
  )
    .bind(kind, id, JSON.stringify(data))
    .run();
  return data;
}

export const newId = (prefix) => `${prefix}${Date.now().toString(36)}${Math.random().toString(36).slice(2, 6)}`;
