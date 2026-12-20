import { json } from "../_shared.js";

// Uygulama içi duyurular: panelden gönderilen bildirimlerin herkese açık, salt okunur listesi.
export async function onRequestGet({ env }) {
  if (!env.DB) return json({ items: [] });
  const { results } = await env.DB.prepare(
    "SELECT data, created_at FROM records WHERE kind='notifications' ORDER BY created_at DESC LIMIT 20",
  ).all();
  return json({
    items: results.map((r) => {
      const d = JSON.parse(r.data);
      return { id: d.id, title: d.title, body: d.body ?? "", audience: d.audience, at: r.created_at };
    }),
  }, 200, { "cache-control": "public, max-age=60" });
}
