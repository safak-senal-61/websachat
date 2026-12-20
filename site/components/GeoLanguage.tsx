"use client";

import { useEffect } from "react";
import { usePathname, useRouter } from "next/navigation";

/**
 * Ülke/dil tercihine göre otomatik dil yönlendirmesi.
 *
 * Karar sırası: kullanıcının elle seçtiği dil çerezi → tarayıcı dilleri →
 * saat dilimi. Yalnızca çevirisi olan eşleşmelerde (ana sayfa ↔ /en/)
 * yönlendirme yapılır; diğer sayfalar kendi dilinde kalır.
 */

const LANG_COOKIE = "ws-lang";
const COOKIE_MAX_AGE = 60 * 60 * 24 * 365;

export type SiteLang = "tr" | "en";

export function setLanguagePreference(lang: SiteLang): void {
  if (typeof document === "undefined") return;
  document.cookie = `${LANG_COOKIE}=${lang};path=/;max-age=${COOKIE_MAX_AGE};samesite=lax`;
}

function readLanguagePreference(): SiteLang | null {
  if (typeof document === "undefined") return null;
  const match = document.cookie.match(new RegExp(`(?:^|; )${LANG_COOKIE}=(tr|en)`));
  return (match?.[1] as SiteLang | undefined) ?? null;
}

/** Tarayıcı dili ve saat diliminden dil tahmini. */
export function detectLanguage(): SiteLang {
  const list = typeof navigator === "undefined"
    ? []
    : [navigator.language, ...(navigator.languages ?? [])].filter(Boolean);
  for (const value of list) {
    const tag = value.toLowerCase();
    if (tag.startsWith("tr")) return "tr";
    if (tag.startsWith("en")) return "en";
  }
  try {
    const zone = Intl.DateTimeFormat().resolvedOptions().timeZone;
    if (zone === "Europe/Istanbul") return "tr";
  } catch {
    // yoksay
  }
  // Bilinmeyen diller için uluslararası varsayılan İngilizce.
  return typeof navigator === "undefined" ? "tr" : "en";
}

export default function GeoLanguage() {
  const pathname = usePathname();
  const router = useRouter();

  useEffect(() => {
    if (!pathname || pathname.startsWith("/admin")) return;

    // Elle seçilen dil çerezi her zaman tarayıcı tahmininden önce gelir.
    const lang = readLanguagePreference() ?? detectLanguage();
    const isEnglishPage = pathname === "/en" || pathname === "/en/";
    const isHome = pathname === "/";

    // Sayfa dili, ekran okuyucu ve arama motorları için doğru bildirilir.
    document.documentElement.lang = isEnglishPage ? "en" : "tr";

    if (lang === "en" && isHome) router.replace("/en/");
    else if (lang === "tr" && isEnglishPage) router.replace("/");
  }, [pathname, router]);

  return null;
}
