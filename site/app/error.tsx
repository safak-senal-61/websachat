"use client";

import { useEffect } from "react";
import { reportError } from "../lib/monitor";

export default function Error({
  error,
  reset,
}: {
  error: Error & { digest?: string };
  reset: () => void;
}) {
  useEffect(() => {
    reportError(error, "app-error-boundary");
  }, [error]);

  return (
    <main className="grid min-h-screen place-items-center bg-ink px-5 text-paper">
      <div className="max-w-md text-center">
        <p className="font-mono text-[11px] tracking-[0.18em] text-cyan uppercase">
          Bir şeyler ters gitti
        </p>
        <h1 className="mt-4 font-display text-[32px] font-bold tracking-[-0.03em]">
          Sayfa yüklenemedi.
        </h1>
        <p className="mt-3 text-[15px] leading-relaxed text-mist">
          Sorun bizde. Tekrar denemek çoğu zaman yeterli oluyor; sürerse
          support@websachat.com adresine yazabilirsin.
        </p>
        <div className="mt-6 flex flex-wrap justify-center gap-2.5">
          <button
            type="button"
            onClick={reset}
            className="rounded-full bg-paper px-5 py-2.5 text-[13.5px] font-bold text-ink"
          >
            Tekrar dene
          </button>
          <a
            href="/"
            className="rounded-full border border-paper/20 px-5 py-2.5 text-[13.5px] font-semibold text-paper/85"
          >
            Ana sayfa
          </a>
        </div>
      </div>
    </main>
  );
}
