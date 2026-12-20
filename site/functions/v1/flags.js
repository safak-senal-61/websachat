import { json } from "../_shared.js";

// Uygulamanın okuduğu herkese açık özellik bayrakları (yalnızca anahtar, durum ve yüzde).
export async function onRequestGet({ env }) {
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
