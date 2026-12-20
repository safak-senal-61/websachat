"use client";

import { useEffect, useState } from "react";
import type { ReactNode } from "react";
import { KeyRound, Lock, ShieldCheck } from "lucide-react";

const SESSION_KEY = "ws-admin-2fa";
/** Demo doğrulama kodu. Canlıda TOTP sunucusu tarafında doğrulanır. */
const DEMO_CODE = "482913";
const MAX_TRIES = 3;

export default function TwoFactorGate({ children }: { children: ReactNode }) {
  const [unlocked, setUnlocked] = useState<boolean | null>(null);
  const [code, setCode] = useState("");
  const [error, setError] = useState("");
  const [tries, setTries] = useState(0);
  const [info, setInfo] = useState("");

  useEffect(() => {
    try {
      setUnlocked(window.sessionStorage.getItem(SESSION_KEY) === "ok");
    } catch {
      setUnlocked(false);
    }
  }, []);

  const submit = (event: React.FormEvent) => {
    event.preventDefault();
    if (code === DEMO_CODE) {
      try {
        window.sessionStorage.setItem(SESSION_KEY, "ok");
      } catch {
        // Oturum deposu kapalıysa bu sekme için açık kalır.
      }
      setError("");
      setUnlocked(true);
      return;
    }
    const next = tries + 1;
    setTries(next);
    setError(
      next >= MAX_TRIES
        ? "Çok fazla hatalı deneme. Doğrulama kodu yenilendi, tekrar dene."
        : "Kod doğrulanamadı. Altı haneli kodu kontrol et.",
    );
    if (next >= MAX_TRIES) {
      setCode("");
      setTries(0);
    }
  };

  if (unlocked === null) {
    return (
      <div className="grid min-h-screen place-items-center bg-[#050c15]">
        <span className="font-mono text-[10px] tracking-[0.2em] text-mist uppercase">
          oturum kontrol ediliyor
        </span>
      </div>
    );
  }

  if (unlocked) return <>{children}</>;

  return (
    <div className="grid min-h-screen place-items-center bg-[#050c15] px-4 py-10">
      <div className="w-full max-w-[420px]">
        <div className="mb-6 flex items-center gap-2.5">
          <span className="grid h-9 w-9 place-items-center rounded-[10px] bg-paper">
            <img
              src="/brand/logo.png"
              alt=""
              width={24}
              height={22}
              className="h-[22px] w-[24px] object-contain"
            />
          </span>
          <div className="leading-tight">
            <b className="block font-display text-[15px] font-bold tracking-[-0.02em] text-paper">
              websachat
            </b>
            <span className="font-mono text-[9px] tracking-[0.16em] text-mist uppercase">
              Yönetim paneli
            </span>
          </div>
        </div>

        <form
          onSubmit={submit}
          className="rounded-2xl border border-white/10 bg-[#0a1524]/90 p-6"
        >
          <span className="inline-flex items-center gap-1.5 rounded-full border border-cyan/25 bg-cyan/10 px-2.5 py-1 font-mono text-[9.5px] tracking-[0.12em] text-cyan uppercase">
            <ShieldCheck size={11} />
            iki adımlı doğrulama zorunlu
          </span>

          <h1 className="mt-4 font-display text-[22px] leading-tight font-semibold tracking-[-0.02em] text-paper">
            Doğrulama kodunu gir
          </h1>
          <p className="mt-1.5 text-[12.5px] leading-relaxed text-mist">
            Yönetim paneline erişim tüm roller için iki adımlı doğrulama ile korunuyor.
            Kodu kimlik doğrulayıcı uygulamandan al.
          </p>

          <label className="mt-5 grid gap-1.5">
            <span className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">
              6 haneli kod
            </span>
            <div className="flex items-center gap-2 rounded-xl border border-white/12 bg-white/[0.03] px-3 focus-within:border-cyan/40">
              <KeyRound size={15} className="text-mist" />
              <input
                value={code}
                onChange={(e) => {
                  setCode(e.target.value.replace(/\D/g, "").slice(0, 6));
                  setError("");
                }}
                inputMode="numeric"
                autoComplete="one-time-code"
                maxLength={6}
                autoFocus
                aria-label="Doğrulama kodu"
                aria-invalid={error ? true : undefined}
                aria-describedby={error ? "twofa-error" : "twofa-help"}
                placeholder="000000"
                className="w-full bg-transparent py-2.5 font-mono text-[16px] tracking-[0.3em] text-paper outline-none placeholder:text-mist/40"
              />
            </div>
          </label>

          {error && (
            <p id="twofa-error" role="alert" className="mt-2 text-[11.5px] text-[#ff9a9a]">
              {error}
            </p>
          )}

          <button
            type="submit"
            disabled={code.length !== 6}
            className="mt-4 w-full rounded-xl bg-paper px-4 py-2.5 text-[12.5px] font-bold text-ink transition-opacity disabled:opacity-40"
          >
            Doğrula ve panele gir
          </button>

          <div className="mt-4 flex flex-wrap items-center justify-between gap-2 border-t border-white/8 pt-3">
            <p id="twofa-help" className="text-[11px] text-mist">
              Demo kodu: <span className="font-mono text-paper/80">{DEMO_CODE}</span>
            </p>
            <button
              type="button"
              onClick={() => setInfo("Yeni kod gönderildi. Demo modunda kod sabit.")}
              className="inline-flex items-center gap-1 text-[11px] font-semibold text-cyan"
            >
              <Lock size={11} />
              Kodu yenile
            </button>
          </div>
          {info && <p className="mt-2 text-[11px] text-mist">{info}</p>}
        </form>

        <p className="mt-4 text-center text-[11px] leading-relaxed text-mist/80">
          Erişim kayıtları denetim günlüğüne yazılır. Cihazını kaybettiysen yöneticiden
          kurtarma bağlantısı iste.
        </p>
      </div>
    </div>
  );
}
