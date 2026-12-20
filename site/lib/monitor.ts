/**
 * Hafif hata izleme.
 *
 * NEXT_PUBLIC_ERROR_ENDPOINT tanımlıysa hatalar oraya JSON olarak gönderilir
 * (Sentry, GlitchTip veya kendi /v1/telemetry uçunuz olabilir). Tanımlı değilse
 * yalnızca konsola yazılır; böylece geliştirme ortamı sessiz kalır ve hiçbir
 * üçüncü tarafa veri gitmez.
 */

export type ErrorPayload = {
  message: string;
  stack?: string;
  url: string;
  userAgent: string;
  at: string;
  context?: string;
};

const endpoint = process.env.NEXT_PUBLIC_ERROR_ENDPOINT;

export function reportError(error: unknown, context?: string) {
  if (typeof window === "undefined") return;

  const err = error instanceof Error ? error : new Error(String(error));
  const payload: ErrorPayload = {
    message: err.message.slice(0, 500),
    stack: err.stack?.slice(0, 4000),
    url: window.location.href,
    userAgent: window.navigator.userAgent,
    at: new Date().toISOString(),
    context,
  };

  if (!endpoint) {
    if (process.env.NODE_ENV !== "production") {
      console.error("[monitor]", payload.message, payload);
    }
    return;
  }

  try {
    const body = JSON.stringify(payload);
    if (navigator.sendBeacon) {
      navigator.sendBeacon(endpoint, new Blob([body], { type: "application/json" }));
      return;
    }
    void fetch(endpoint, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body,
      keepalive: true,
    });
  } catch {
    // Reporting must never break the page.
  }
}
