/**
 * Cloudflare API vekili (Pages Function).
 *
 * Tarayıcı Cloudflare API'sine doğrudan istek atamaz (CORS), bu yüzden panel
 * istekleri buradan geçer. Kimlik bilgileri yalnızca istek gövdesinde gelir,
 * bu fonksiyonda saklanmaz ve günlüğe yazılmaz. Yalnızca aşağıdaki işlemler
 * izinli listededir; keyfi yol iletilmez.
 *
 * İki kimlik doğrulama biçimi:
 *   token  -> Authorization: Bearer <API token>
 *   global -> X-Auth-Email + X-Auth-Key (Global API Key)
 */

const API = "https://api.cloudflare.com/client/v4";
const ID = /^[a-zA-Z0-9_-]{1,64}$/;

const json = (body, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json", "cache-control": "no-store" },
  });

function authHeaders(auth) {
  if (!auth || typeof auth !== "object") return null;
  if (auth.mode === "token" && typeof auth.token === "string" && auth.token.length > 10) {
    return { Authorization: `Bearer ${auth.token.trim()}` };
  }
  if (
    auth.mode === "global" &&
    typeof auth.email === "string" &&
    auth.email.includes("@") &&
    typeof auth.key === "string" &&
    auth.key.length > 10
  ) {
    return { "X-Auth-Email": auth.email.trim(), "X-Auth-Key": auth.key.trim() };
  }
  return null;
}

const need = (p, ...names) => names.every((n) => typeof p[n] === "string" && ID.test(p[n]));

function route(op, p, auth) {
  switch (op) {
    case "verify":
      return auth.mode === "token"
        ? { method: "GET", path: "/user/tokens/verify" }
        : { method: "GET", path: "/user" };
    case "zone":
      return need(p, "zoneId") && { method: "GET", path: `/zones/${p.zoneId}` };
    case "dns":
      return need(p, "zoneId") && { method: "GET", path: `/zones/${p.zoneId}/dns_records?per_page=100` };
    case "purge":
      return (
        need(p, "zoneId") && {
          method: "POST",
          path: `/zones/${p.zoneId}/purge_cache`,
          body: { purge_everything: true },
        }
      );
    case "pagesProjects":
      return need(p, "accountId") && { method: "GET", path: `/accounts/${p.accountId}/pages/projects` };
    case "pagesDeployments":
      return (
        need(p, "accountId", "project") && {
          method: "GET",
          path: `/accounts/${p.accountId}/pages/projects/${p.project}/deployments?per_page=8`,
        }
      );
    case "pagesRedeploy":
      return (
        need(p, "accountId", "project") && {
          method: "POST",
          path: `/accounts/${p.accountId}/pages/projects/${p.project}/deployments`,
          form: true,
        }
      );
    case "workers":
      return need(p, "accountId") && { method: "GET", path: `/accounts/${p.accountId}/workers/scripts` };
    case "analytics": {
      if (!need(p, "zoneId")) return false;
      const since = new Date(Date.now() - 7 * 864e5).toISOString().slice(0, 10);
      return {
        method: "POST",
        path: "/graphql",
        body: {
          query: `query($z:String!,$s:Date!){viewer{zones(filter:{zoneTag:$z}){httpRequests1dGroups(limit:7,orderBy:[date_ASC],filter:{date_geq:$s}){dimensions{date} sum{requests pageViews bytes threats} uniq{uniques}}}}}`,
          variables: { z: p.zoneId, s: since },
        },
      };
    }
    default:
      return null;
  }
}

export async function onRequestPost({ request }) {
  let payload;
  try {
    payload = await request.json();
  } catch {
    return json({ success: false, errors: [{ message: "Geçersiz istek gövdesi" }] }, 400);
  }
  const headers = authHeaders(payload.auth);
  if (!headers) {
    return json({ success: false, errors: [{ message: "Kimlik bilgisi eksik veya biçimi hatalı" }] }, 400);
  }
  const r = route(payload.op, payload.params ?? {}, payload.auth);
  if (r === null) return json({ success: false, errors: [{ message: "Bilinmeyen işlem" }] }, 400);
  if (r === false) return json({ success: false, errors: [{ message: "Kimlik numarası eksik veya hatalı" }] }, 400);

  const init = { method: r.method, headers: { ...headers } };
  if (r.body) {
    init.headers["content-type"] = "application/json";
    init.body = JSON.stringify(r.body);
  }
  if (r.form) init.body = new FormData();

  try {
    const upstream = await fetch(API + r.path, init);
    const data = await upstream.json().catch(() => ({ success: false, errors: [{ message: "Yanıt okunamadı" }] }));
    return json(data, upstream.ok ? 200 : upstream.status);
  } catch {
    return json({ success: false, errors: [{ message: "Cloudflare API'sine ulaşılamadı" }] }, 502);
  }
}

export const onRequest = () => json({ success: false, errors: [{ message: "Yalnızca POST" }] }, 405);
