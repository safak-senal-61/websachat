"use client";

export default function GlobalError({
  error,
  reset,
}: {
  error: Error & { digest?: string };
  reset: () => void;
}) {
  return (
    <html lang="tr">
      <body
        style={{
          margin: 0,
          minHeight: "100vh",
          display: "grid",
          placeItems: "center",
          background: "#060e18",
          color: "#f3f1ea",
          fontFamily: "system-ui, sans-serif",
          padding: "24px",
        }}
      >
        <main style={{ maxWidth: 420, textAlign: "center" }}>
          <h1 style={{ fontSize: 26, margin: "0 0 12px" }}>
            Websachat yüklenemedi
          </h1>
          <p style={{ color: "#93a7bd", lineHeight: 1.6, margin: "0 0 20px" }}>
            Beklenmeyen bir hata oluştu. Sayfayı yenilemeyi deneyebilirsin.
          </p>
          {error.digest && (
            <p style={{ color: "#5d6b78", fontSize: 12, margin: "0 0 20px" }}>
              Hata kodu: {error.digest}
            </p>
          )}
          <button
            type="button"
            onClick={reset}
            style={{
              background: "#f3f1ea",
              color: "#060e18",
              border: 0,
              borderRadius: 999,
              padding: "10px 22px",
              fontWeight: 700,
              cursor: "pointer",
            }}
          >
            Tekrar dene
          </button>
        </main>
      </body>
    </html>
  );
}
