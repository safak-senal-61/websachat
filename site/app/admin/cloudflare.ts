"use client";

/**
 * Cloudflare bağlantı istemcisi.
 *
 * Gizli bilgiler (API token / Global API Key) yalnızca sekme oturumunda
 * (sessionStorage) tutulur; sekme kapanınca silinir. Kimlik numaraları gizli
 * değildir ve cihazda (localStorage) saklanır. İstekler /v1/admin/cloudflare
 * Pages Function vekilinden geçer.
 */

export type CfMode = "token" | "global";

export type CfConfig = {
  mode: CfMode;
  token: string;
  email: string;
  key: string;
  accountId: string;
  zoneId: string;
  project: string;
};

const SECRET_KEY = "ws-admin-cf-secret";
const META_KEY = "ws-admin-cf-meta";

export const EMPTY_CF: CfConfig = {
  mode: "token",
  token: "",
  email: "",
  key: "",
  accountId: "",
  zoneId: "",
  project: "websachat",
};

export function loadCf(): CfConfig {
  if (typeof window === "undefined") return EMPTY_CF;
  try {
    const meta = JSON.parse(window.localStorage.getItem(META_KEY) ?? "{}");
    const secret = JSON.parse(window.sessionStorage.getItem(SECRET_KEY) ?? "{}");
    return { ...EMPTY_CF, ...meta, ...secret };
  } catch {
    return EMPTY_CF;
  }
}

export function saveCf(cfg: CfConfig) {
  const { token, email, key, ...meta } = cfg;
  window.localStorage.setItem(META_KEY, JSON.stringify({ ...meta, email }));
  window.sessionStorage.setItem(SECRET_KEY, JSON.stringify({ token, key }));
}

export function clearCf() {
  window.sessionStorage.removeItem(SECRET_KEY);
  window.localStorage.removeItem(META_KEY);
}

export function cfReady(cfg: CfConfig): boolean {
  return cfg.mode === "token"
    ? cfg.token.length > 10
    : cfg.email.includes("@") && cfg.key.length > 10;
}

type CfResponse<T> = {
  success: boolean;
  errors?: { message: string }[];
  result?: T;
  data?: unknown;
};

export async function cfCall<T = unknown>(
  cfg: CfConfig,
  op: string,
  extra: Partial<Pick<CfConfig, "accountId" | "zoneId" | "project">> = {},
): Promise<CfResponse<T>> {
  const auth =
    cfg.mode === "token"
      ? { mode: "token", token: cfg.token }
      : { mode: "global", email: cfg.email, key: cfg.key };
  const params = {
    accountId: cfg.accountId,
    zoneId: cfg.zoneId,
    project: cfg.project,
    ...extra,
  };
  let res: Response;
  try {
    res = await fetch("/v1/admin/cloudflare", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ op, auth, params }),
      cache: "no-store",
    });
  } catch {
    throw new Error("Vekil uca ulaşılamadı");
  }
  const type = res.headers.get("content-type") ?? "";
  if (!type.includes("json")) {
    throw new Error(
      "Vekil uç yayında değil (Pages Function dağıtılmamış olabilir). /v1/admin/cloudflare yanıt vermiyor.",
    );
  }
  const body = (await res.json()) as CfResponse<T>;
  if (!body.success && !body.data) {
    throw new Error(body.errors?.[0]?.message ?? `HTTP ${res.status}`);
  }
  return body;
}
