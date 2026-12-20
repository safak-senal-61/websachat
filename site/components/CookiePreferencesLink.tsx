"use client";

/**
 * Alt bilgideki "Çerez tercihleri" bağlantısı.
 * Çerez bandını yeniden açar; böylece seçim her zaman değiştirilebilir.
 */
export default function CookiePreferencesLink() {
  return (
    <button
      type="button"
      onClick={() => window.dispatchEvent(new Event("ws-consent-open"))}
      className="text-left transition-colors hover:text-paper"
    >
      Çerez tercihleri
    </button>
  );
}
