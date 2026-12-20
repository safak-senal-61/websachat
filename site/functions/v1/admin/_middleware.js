import { json, verifyAccess } from "../../_shared.js";

// /v1/admin/* yalnızca Cloudflare Access oturumu olan yöneticilere açıktır.
// Access kenarda zaten engeller; burada JWT ayrıca sunucu tarafında doğrulanır.
export async function onRequest(context) {
  const { request, env, next, data } = context;
  if (!env.ACCESS_AUD || !env.ACCESS_TEAM) {
    return json({ error: "Access yapılandırılmamış" }, 503);
  }
  const why = {};
  const email = await verifyAccess(request, env, why);
  if (!email) return json({ error: "Yetkisiz", reason: why.r }, 401);
  data.email = email;
  return next();
}
