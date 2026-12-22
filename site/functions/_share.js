// Paylaşım bağlantıları için ortak açılış sayfası (gönderi ve profil).
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function sharePage(kind, id, origin) {
  if (!UUID.test(id)) {
    return new Response("Bağlantı geçersiz.", { status: 404 });
  }
  const isPost = kind === "p";
  const title = isPost ? "Websachat gönderisi" : "Websachat profili";
  const lead = isPost
    ? "Bu gönderiyi Websachat uygulamasında aç."
    : "Bu profili Websachat uygulamasında aç.";
  const appLink = `websachat://app/${kind}/${id}`;
  const intent =
    `intent://app/${kind}/${id}#Intent;scheme=websachat;package=com.websachat.websachat;` +
    `S.browser_fallback_url=${encodeURIComponent(origin + "/indir/")};end`;
  const html = `<!doctype html>
<html lang="tr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>${title} | Websachat</title>
<meta name="robots" content="noindex">
<meta property="og:title" content="${title}">
<meta property="og:description" content="${lead}">
<meta property="og:image" content="${origin}/og.png">
<meta property="og:url" content="${origin}/${kind}/${id}">
<style>
body{margin:0;min-height:100vh;display:flex;align-items:center;justify-content:center;background:#14111d;color:#fff;font-family:system-ui,sans-serif}
main{max-width:360px;padding:32px;text-align:center}
h1{font-size:24px;margin:0 0 8px}p{color:#b9b4c8;line-height:1.5}
a.btn{display:block;margin-top:14px;padding:14px 18px;border-radius:14px;font-weight:700;text-decoration:none}
a.main{background:#d8ff76;color:#15131d}a.alt{background:#2a253b;color:#fff}
</style></head><body><main>
<h1>${title}</h1><p>${lead}</p>
<a class="btn main" id="open" href="${intent}">Uygulamada aç</a>
<a class="btn alt" href="${origin}/indir/">Uygulamayı indir</a>
</main>
<script>
(function(){var ua=navigator.userAgent||"";
if(/Android/i.test(ua)){setTimeout(function(){location.href=${JSON.stringify(intent)};},350);}
else{document.getElementById("open").setAttribute("href",${JSON.stringify(appLink)});}})();
</script></body></html>`;
  return new Response(html, {
    headers: {
      "content-type": "text/html; charset=utf-8",
      "cache-control": "public, max-age=300",
      "x-content-type-options": "nosniff",
      "content-security-policy":
        "default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; img-src 'self'",
    },
  });
}
