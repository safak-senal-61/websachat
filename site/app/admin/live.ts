"use client";

import { useEffect, useRef, useState } from "react";
import { ADMIN_API_BASE } from "./api";

export type LiveStatus = "unconfigured" | "connecting" | "live" | "error";

/**
 * Moderasyon kuyruğu: /v1/admin/reports/new ucu 10 saniyede bir yoklanır ve yeni
 * raporlar geldikçe işleyiciye iletilir. Pages Functions uzun süreli SSE bağlantısı
 * tutamadığı için akış yerine kısa aralıklı yoklama kullanılır.
 */
export function useQueueStream(onReport: (payload: unknown) => void): LiveStatus {
  const [status, setStatus] = useState<LiveStatus>("connecting");
  const handler = useRef(onReport);
  handler.current = onReport;

  useEffect(() => {
    let cursor = new Date().toISOString();
    let stopped = false;

    const poll = async () => {
      try {
        const response = await fetch(
          `${ADMIN_API_BASE}/reports/new?after=${encodeURIComponent(cursor)}`,
          { cache: "no-store", credentials: "same-origin" },
        );
        if (!response.ok) throw new Error(String(response.status));
        const body = (await response.json()) as { reports?: { createdAt: string }[] };
        for (const report of body.reports ?? []) {
          handler.current(report);
          if (report.createdAt > cursor) cursor = report.createdAt;
        }
        if (!stopped) setStatus("live");
      } catch {
        if (!stopped) setStatus("error");
      }
    };

    void poll();
    const timer = window.setInterval(poll, 10_000);
    return () => {
      stopped = true;
      window.clearInterval(timer);
    };
  }, []);

  return status;
}
