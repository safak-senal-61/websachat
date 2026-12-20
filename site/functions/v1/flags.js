import { json } from "../_shared.js";
import { safeLive } from "../_live.js";

// Uygulamanın okuduğu herkese açık özellik bayrakları (yalnızca anahtar, durum ve yüzde).
export async function onRequestGet({ env, request }) {
  // Teşhis: /v1/flags?diag=1 yalnızca bağlantı durumunu (veri içermeden) döndürür.
  if (new URL(request.url).searchParams.get("diag") === "1") {
    const live = await safeLive(env);
    return json({ diag: true, live: { connected: Boolean(live.data), error: live.error } }, 200, {
      "cache-control": "no-store",
    });
  }
  if (!env.DB) return json({ flags: [] });
  const { results } = await env.DB.prepare("SELECT data FROM records WHERE kind='flags'").all();
  return json(
    {
      flags: results.map((r) => {
        const d = JSON.parse(r.data);
        return { key: d.key ?? d.id, enabled: !!d.enabled, rollout: Number(d.rollout) || 0 };
      }),
    },
    200,
    { "cache-control": "public, max-age=30" },
  );
}
