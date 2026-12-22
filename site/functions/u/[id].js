import { sharePage } from "../_share.js";

export function onRequestGet({ params, request }) {
  return sharePage("u", String(params.id), new URL(request.url).origin);
}
