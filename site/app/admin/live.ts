"use client";

import { useEffect, useRef, useState } from "react";

export type LiveStatus = "unconfigured" | "connecting" | "live" | "error";

/**
 * Moderasyon kuyruğu için canlı akış (SSE).
 *
 * Akış adresi NEXT_PUBLIC_ADMIN_STREAM ile verilir; tanımlı değilse panel
 * bağlantı kurmaya çalışmaz ve "akış kapalı" durumunu gösterir. Sunucu
 * tarafındaki /v1/admin/queue/stream ucu text/event-stream döndürmelidir.
 */
export function useQueueStream(onReport: (payload: unknown) => void): LiveStatus {
  const [status, setStatus] = useState<LiveStatus>("unconfigured");
  const handler = useRef(onReport);
  handler.current = onReport;

  useEffect(() => {
    const url = process.env.NEXT_PUBLIC_ADMIN_STREAM;
    if (!url) return;

    let source: EventSource | null = null;
    let retry: number | undefined;
    let attempts = 0;
    let closed = false;

    const connect = () => {
      if (closed) return;
      setStatus("connecting");
      source = new EventSource(url);
      source.onopen = () => {
        attempts = 0;
        setStatus("live");
      };
      source.onmessage = (event) => {
        try {
          handler.current(JSON.parse(event.data));
        } catch {
          // Bozuk çerçeve yoksayılır.
        }
      };
      source.onerror = () => {
        source?.close();
        if (closed) return;
        setStatus("error");
        attempts += 1;
        if (attempts <= 3) retry = window.setTimeout(connect, 3000 * attempts);
      };
    };

    connect();
    return () => {
      closed = true;
      source?.close();
      if (retry) window.clearTimeout(retry);
    };
  }, []);

  return status;
}
