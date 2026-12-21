"use client";

import { useEffect, useState } from "react";

type VerifyState =
  | { status: "checking" }
  | { status: "ok"; kind: string; token?: string }
  | { status: "error"; reason: "expired" | "missing" };

function parseHash(hash: string): URLSearchParams {
  return new URLSearchParams(hash.startsWith("#") ? hash.slice(1) : hash);
}

export default function VerifyClient() {
  const [state, setState] = useState<VerifyState>({ status: "checking" });

  useEffect(() => {
    const hash = parseHash(window.location.hash);
    const query = new URLSearchParams(window.location.search);

    const error =
      hash.get("error") ||
      query.get("error") ||
      hash.get("error_code") ||
      query.get("error_code");

    if (error) {
      setState({ status: "error", reason: "expired" });
      return;
    }

    const tokenInHash = Boolean(
      hash.get("access_token") || hash.get("refresh_token"),
    );
    const tokenInQuery = Boolean(query.get("code") || query.get("token_hash"));

    if (tokenInHash || tokenInQuery) {
      const kind = hash.get("type") || query.get("type") || "signup";
      const accessToken = hash.get("access_token") ?? undefined;
      setState({ status: "ok", kind, token: accessToken });
      // Keep the token out of the address bar and history.
      window.history.replaceState(null, "", window.location.pathname);
      return;
    }

    setState({ status: "error", reason: "missing" });
  }, []);

  if (state.status === "checking") {
    return (
      <main className="verify-wrap">
        <section className="verify-card">
          <a className="verify-brand" href="/">
            <img src="/brand/logo.png" alt="" width={28} height={25} />
            websachat
          </a>
          <div className="ring ring-wait" aria-hidden="true">
            <span className="spinner" />
          </div>
          <h1>Kontrol ediliyor…</h1>
          <p>Doğrulama bağlantısı inceleniyor.</p>
        </section>
      </main>
    );
  }

  if (state.status === "ok") {
    const isRecovery = state.kind === "recovery";
    const token = state.token;
    return (
      <main className="verify-wrap">
        <section className="verify-card">
          <a className="verify-brand" href="/">
            <img src="/brand/logo.png" alt="" width={28} height={25} />
            websachat
          </a>
          <div className="ring ring-ok" aria-hidden="true">
            <svg viewBox="0 0 24 24">
              <path d="M5 12.5l4.5 4.5L19 7.5" />
            </svg>
          </div>
          <h1>
            {isRecovery ? "Sıfırlama bağlantın hazır" : "E-postan doğrulandı"}
          </h1>
          <p>
            {isRecovery
              ? token
                ? "Aşağıdaki düğmeyle uygulamada yeni şifreni belirle. Bağlantı tek kullanımlıktır."
                : "Uygulama açıldığında sıfırlama ekranından yeni şifreni belirleyebilirsin."
              : "Hesabın artık hazır. Uygulamaya dönüp e-posta ve şifrenle giriş yapabilirsin."}
          </p>
          {isRecovery && token ? (
            <a
              className="verify-btn"
              href={`websachat://app/reset-password?access_token=${encodeURIComponent(token)}`}
            >
              Uygulamada şifre belirle
            </a>
          ) : null}
          <a
            className={
              isRecovery && token ? "verify-btn verify-btn-ghost" : "verify-btn"
            }
            href="websachat://app/login"
          >
            Uygulamaya dön
          </a>
          <small>Bu sayfayı kapatabilirsin.</small>
        </section>
      </main>
    );
  }

  const missing = state.reason === "missing";
  return (
    <main className="verify-wrap">
      <section className="verify-card verify-error" role="alert">
        <a className="verify-brand" href="/">
          <img src="/brand/logo.png" alt="" width={28} height={25} />
          websachat
        </a>
        <div className="ring ring-err" aria-hidden="true">
          <svg viewBox="0 0 24 24">
            <path d="M12 7v6" />
            <path d="M12 17h.01" />
          </svg>
        </div>
        <h1>
          {missing
            ? "Geçersiz doğrulama bağlantısı"
            : "Bağlantının süresi dolmuş"}
        </h1>
        <p>
          {missing
            ? "Bu sayfa yalnızca e-postandaki doğrulama bağlantısıyla açılabilir. Bağlantıyı doğrudan tarayıcıya yazmak çalışmaz."
            : "Bu doğrulama bağlantısı artık geçerli değil. Uygulamadan yeni bir doğrulama e-postası isteyebilirsin."}
        </p>
        <a className="verify-btn verify-btn-ghost" href="websachat://app">
          Uygulamayı aç
        </a>
        <small>
          <a href="/">websachat.com ana sayfa</a>
        </small>
      </section>
    </main>
  );
}
