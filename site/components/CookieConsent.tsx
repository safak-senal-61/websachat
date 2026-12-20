"use client";

import { useEffect, useState } from "react";

const KEY = "ws-cookie-consent";
/** Seçim değiştiğinde ölçüm yükleyicisini uyandıran olay adı. */
const CHANGE_EVENT = "ws-consent-change";
/** Alt bilgideki bağlantı bu olayla bandı yeniden açar. */
const OPEN_EVENT = "ws-consent-open";

export default function CookieConsent() {
  const [show, setShow] = useState(false);
  const [en, setEn] = useState(false);

  useEffect(() => {
    const open = () => setShow(true);
    window.addEventListener(OPEN_EVENT, open);

    let timer: number | undefined;
    try {
      // Yönetim panelinde çerez bandı gösterilmez.
      if (!window.location.pathname.startsWith("/admin")) {
        setEn(window.location.pathname.startsWith("/en"));
        if (!window.localStorage.getItem(KEY)) {
          timer = window.setTimeout(() => setShow(true), 900);
        }
      }
    } catch {
      // Depo kapalıysa sessiz kal; kullanıcıyı sürekli uyarma.
    }

    return () => {
      window.removeEventListener(OPEN_EVENT, open);
      if (timer) window.clearTimeout(timer);
    };
  }, []);

  const choose = (value: "all" | "essential") => {
    try {
      window.localStorage.setItem(KEY, value);
    } catch {
      // Ignore storage failures; the banner still closes for this session.
    }
    setShow(false);
    window.dispatchEvent(new Event(CHANGE_EVENT));
  };

  if (!show) return null;

  return (
    <div
      role="dialog"
      aria-label={en ? "Cookie preferences" : "Çerez tercihleri"}
      aria-live="polite"
      className="fixed inset-x-3 bottom-3 z-[90] sm:inset-x-auto sm:left-6 sm:bottom-6 sm:max-w-[380px]"
    >
      <div className="rounded-2xl border border-white/12 bg-[#0a1524]/95 p-4 shadow-[0_20px_60px_rgba(0,0,0,0.5)] backdrop-blur-md">
        <p className="font-display text-[15px] font-semibold text-paper">
          {en ? "About cookies" : "Çerezler hakkında"}
        </p>
        <p className="mt-1.5 text-[12.5px] leading-relaxed text-mist">
          {en ? (
            <>
              We use essential cookies to run this site. Analytics cookies only
              run with your permission. See the{" "}
              <a
                href="/gizlilik/"
                className="font-semibold text-cyan underline decoration-cyan/40 underline-offset-2"
              >
                Privacy Policy
              </a>
              .
            </>
          ) : (
            <>
              Siteyi çalıştırmak için zorunlu çerezleri kullanıyoruz. Ölçüm
              çerezleri yalnızca izin verirsen çalışır. Ayrıntılar{" "}
              <a
                href="/gizlilik/"
                className="font-semibold text-cyan underline decoration-cyan/40 underline-offset-2"
              >
                Gizlilik Politikası
              </a>
              .
            </>
          )}
        </p>
        <div className="mt-3.5 flex flex-wrap gap-2">
          <button
            type="button"
            onClick={() => choose("all")}
            className="rounded-lg bg-paper px-3.5 py-2 text-[12px] font-bold text-ink transition-colors hover:bg-white"
          >
            {en ? "Accept" : "Kabul et"}
          </button>
          <button
            type="button"
            onClick={() => choose("essential")}
            className="rounded-lg border border-white/15 px-3.5 py-2 text-[12px] font-semibold text-paper/85 transition-colors hover:border-white/35 hover:text-paper"
          >
            {en ? "Essential only" : "Sadece gerekli"}
          </button>
        </div>
      </div>
    </div>
  );
}
