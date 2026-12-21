"use client";

/**
 * Panel veri deposu. /v1/admin/bootstrap yanıtı data.ts içindeki dizilere yerinde
 * yazılır; böylece modüller yüklenen kayıtları doğrudan okur. Yazma işlemleri
 * /v1/admin/records uçlarına gider ve sunucuda denetim kaydı oluşturur.
 */

import {
  AUDIT,
  FLAGS,
  MEMBERS,
  NOTIFICATIONS,
  REPORTS,
  ROOMS,
  SERIES,
  TEAM,
  TRANSACTIONS,
} from "./data";
import { ADMIN_API_BASE } from "./api";

type Kind =
  | "members"
  | "reports"
  | "rooms"
  | "transactions"
  | "flags"
  | "team"
  | "notifications"
  | "settings";

export type AdminSettings = Record<string, unknown>;
export const SETTINGS: AdminSettings = {};

function fill<T>(target: T[], source: unknown) {
  target.splice(0, target.length, ...(Array.isArray(source) ? (source as T[]) : []));
}

async function request(path: string, init?: RequestInit) {
  const response = await fetch(`${ADMIN_API_BASE}${path}`, {
    ...init,
    headers: { "content-type": "application/json", accept: "application/json" },
    cache: "no-store",
    credentials: "same-origin",
  });
  if (!response.ok) throw new Error(`HTTP ${response.status}`);
  return response.json();
}

export type LoadResult = { ok: boolean; error?: string };

export async function loadAdminData(): Promise<LoadResult> {
  try {
    const data = await request("/bootstrap");
    fill(MEMBERS, data.members);
    fill(REPORTS, data.reports);
    fill(ROOMS, data.rooms);
    fill(TRANSACTIONS, data.transactions);
    fill(FLAGS, data.flags);
    fill(TEAM, data.team);
    fill(NOTIFICATIONS, data.notifications);
    fill(AUDIT, data.audit);
    for (const key of Object.keys(SETTINGS)) delete SETTINGS[key];
    Object.assign(SETTINGS, data.settings ?? {});
    Object.assign(SERIES, data.series ?? { dau: [], signups: [], revenue: [], messages: [] });
    return { ok: true };
  } catch (cause) {
    return { ok: false, error: cause instanceof Error ? cause.message : "istek başarısız" };
  }
}

export type SaveState = "idle" | "saving" | "error";
const listeners = new Set<(state: SaveState, message?: string) => void>();
export function onSaveState(fn: (state: SaveState, message?: string) => void) {
  listeners.add(fn);
  return () => {
    listeners.delete(fn);
  };
}
const emit = (state: SaveState, message?: string) => listeners.forEach((fn) => fn(state, message));

async function write(path: string, method: string, body?: unknown) {
  emit("saving");
  try {
    const result = await request(path, { method, body: body ? JSON.stringify(body) : undefined });
    emit("idle");
    return result;
  } catch (cause) {
    emit("error", cause instanceof Error ? cause.message : "kaydedilemedi");
    return null;
  }
}

export const saveRecord = (kind: Kind, id: string, patch: object) =>
  write(`/records/${kind}/${encodeURIComponent(id)}`, "PATCH", patch);
export const createRecord = (kind: Kind, body: object) => write(`/records/${kind}`, "POST", body);
export const grantCoins = (target: string, amount: number, reason: string) =>
  write("/coins/grant", "POST", { target, amount, reason, confirm: true });
export const coinRequests = () => request("/coins/requests");
export const approveCoinGrant = (id: string) =>
  write("/coins/requests/approve", "POST", { id });
export const rejectCoinGrant = (id: string) =>
  write("/coins/requests/reject", "POST", { id });
export const moderationAppeals = () => request("/moderation/appeals");
export const reviewModerationAppeal = (
  id: string,
  status: "approved" | "rejected",
  note: string,
) => write("/moderation/appeals/review", "POST", { id, status, note });
export const deleteRecord = (kind: Kind, id: string) =>
  write(`/records/${kind}/${encodeURIComponent(id)}`, "DELETE");
