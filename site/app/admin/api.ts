"use client";

/**
 * Yönetim API istemcisi.
 *
 * Panelde örnek veri tutulmaz; her modül verisini buradaki uçlardan bekler.
 * Uç yayında değilse istek başarısız olur ve arayüz "veri kaynağı bağlı değil"
 * durumuna düşer. Sunucu tarafı hazır olduğunda yalnızca taban adres değişir.
 */

import { useCallback, useEffect, useState } from "react";
import { getSession } from "./auth";

export const ADMIN_API_BASE = process.env.NEXT_PUBLIC_ADMIN_API ?? "/v1/admin";

export type ApiStatus = "loading" | "ready" | "empty" | "unavailable";

function authHeaders(): HeadersInit {
  const session = getSession();
  return session
    ? { Authorization: `Bearer ${session.token}`, Accept: "application/json" }
    : { Accept: "application/json" };
}

async function getJson<T>(path: string): Promise<T> {
  const response = await fetch(`${ADMIN_API_BASE}${path}`, {
    headers: authHeaders(),
    cache: "no-store",
  });
  if (!response.ok) throw new Error(`HTTP ${response.status}`);
  return (await response.json()) as T;
}

export type AgoraUsageRow = {
  memberId: string;
  name?: string;
  handle?: string;
  status?: string;
  seconds: number;
  sessions: number;
  longest: number;
  lastAt: string;
  quality: "iyi" | "orta" | "zayıf";
};

/** `/v1/admin/agora-usage` — Agora webhook toplamlarından gelen kullanım. */
export function useAgoraUsage() {
  const [rows, setRows] = useState<AgoraUsageRow[]>([]);
  const [status, setStatus] = useState<ApiStatus>("loading");
  const [error, setError] = useState("");

  const load = useCallback(async () => {
    setStatus("loading");
    try {
      const payload = await getJson<{ users?: AgoraUsageRow[] }>("/agora-usage");
      const users = Array.isArray(payload.users) ? payload.users : [];
      setRows(users);
      setStatus(users.length > 0 ? "ready" : "empty");
      setError("");
    } catch (cause) {
      setRows([]);
      setStatus("unavailable");
      setError(cause instanceof Error ? cause.message : "istek başarısız");
    }
  }, []);

  useEffect(() => {
    void load();
  }, [load]);

  return { rows, status, error, reload: load };
}

export type DecryptedMessage = {
  id: string;
  conversation: string;
  sender: string;
  mine: boolean;
  time: string;
  encrypted: boolean;
  text: string | null;
};

export type DecryptResult = {
  messages: DecryptedMessage[];
  opened: number;
  locked: number;
};

/** Mesaj çözme ucu; anahtar kodu sunucuya gider, tarayıcıda saklanmaz. */
export async function decryptMessages(
  userId: string,
  code: string,
): Promise<DecryptResult> {
  const response = await fetch(`${ADMIN_API_BASE}/decrypt-messages`, {
    method: "POST",
    headers: { ...authHeaders(), "content-type": "application/json" },
    cache: "no-store",
    credentials: "same-origin",
    body: JSON.stringify({ userId, code }),
  });
  const body = (await response.json().catch(() => ({}))) as Partial<DecryptResult> & { error?: string };
  if (!response.ok) throw new Error(body.error ?? `HTTP ${response.status}`);
  return {
    messages: body.messages ?? [],
    opened: body.opened ?? 0,
    locked: body.locked ?? 0,
  };
}

export async function sendPush(input: {
  title: string;
  body: string;
  audience: "all" | "user";
  handle?: string;
}): Promise<string> {
  const response = await fetch(`${ADMIN_API_BASE}/push`, {
    method: "POST",
    headers: { ...authHeaders(), "content-type": "application/json" },
    cache: "no-store",
    credentials: "same-origin",
    body: JSON.stringify(input),
  });
  const out = (await response.json().catch(() => ({}))) as { error?: string; detail?: string };
  if (!response.ok) throw new Error(out.error ?? `HTTP ${response.status}`);
  return out.detail ?? "";
}
