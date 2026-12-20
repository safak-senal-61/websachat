"use client";

import { useEffect } from "react";

/**
 * Cloudflare Web Analytics yükleyici.
 *
 * Ölçüm betiği yalnızca çerez bandında "Kabul et" seçildiğinde eklenir.
 * Kullanıcı yalnızca gerekli çerezleri seçerse hiçbir ölçüm isteği gitmez.
 */
const CONSENT_KEY = "ws-cookie-consent";
const BEACON_SRC = "https://static.cloudflareinsights.com/beacon.min.js";
const BEACON_TOKEN = "d73dcf8f8bd24c6fa435befdaad96430";
const SCRIPT_ID = "ws-analytics";

function loadBeacon() {
  if (document.getElementById(SCRIPT_ID)) return;
  const script = document.createElement("script");
  script.id = SCRIPT_ID;
  script.src = BEACON_SRC;
  script.defer = true;
  script.setAttribute(
    "data-cf-beacon",
    JSON.stringify({ token: BEACON_TOKEN, spa: false }),
  );
  document.head.appendChild(script);
}

export default function Analytics() {
  useEffect(() => {
    // Yönetim paneli ölçüme dahil edilmez.
    if (window.location.pathname.startsWith("/admin")) return;

    const apply = () => {
      try {
        if (window.localStorage.getItem(CONSENT_KEY) === "all") loadBeacon();
      } catch {
        // Depo kapalıysa ölçüm yüklenmez; site çalışmaya devam eder.
      }
    };

    apply();
    window.addEventListener("ws-consent-change", apply);
    return () => window.removeEventListener("ws-consent-change", apply);
  }, []);

  return null;
}
