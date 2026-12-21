# Cloudflare Workers dağıtım runbook'u (Workers Free, Rust + WASM)

API, `services/workers-api` altındaki Rust/WASM Worker olarak çalışır. Kredi kartı gerekmez. Axum sürümü (`services/api`) Docker ile çalışan yedek yol olarak durur.

## Mimari

- Worker: `websachat-api` (https://websachat-api.websachat.workers.dev)
- Veritabanı: mevcut Neon, HTTPS (`/sql`) üzerinden. TCP yok.
- Kimlik: Supabase Auth; ES256 JWT, JWKS ile doğrulanır (imza, exp, iss, aud).
- Medya: R2 `websachat-media`; istemci dosyayı presigned URL ile doğrudan R2'ye yükler, Worker dosya taşımaz.

## Gizli değerler

Hiçbiri repoda tutulmaz.

| Ad | Tür | Kaynak |
|---|---|---|
| `DATABASE_URL` | secret | Neon bağlantı dizesi (pooler) |
| `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY` | secret | R2 S3 API token'ı |
| `R2_ACCOUNT_ID` | var | Cloudflare hesap kimliği |
| `RTK_APP_ID`, `CALL_PRIMARY_PROVIDER`, `CALL_MONTHLY_LIMIT_MINUTES` | var | RealtimeKit uygulaması, birincil sağlayıcı (`realtimekit`/`agora`), aylık dakika sınırı |
| `RTK_API_TOKEN` | secret | Realtime Admin API token'ı |
| `AGORA_APP_ID`, `AGORA_APP_CERTIFICATE` | secret | Agora konsolundan (isteğe bağlı; yoksa yalnızca RealtimeKit kullanılır) |
| `MESSAGE_ENCRYPTION_KEY` | secret | Mesaj şifreleme anahtarı; `openssl rand -base64 32` ile üretilir. Boşsa mesajlar düz metin kalır. |
| `SUPABASE_URL`, `SUPABASE_JWT_AUDIENCE` | var | `wrangler.jsonc` |
| `CORS_ALLOWED_ORIGINS` | var | Web istemci kaynakları, virgülle ayrılmış. Boş = hiçbir tarayıcı kaynağına izin yok. Mobil (Flutter) CORS gerektirmez. |

Service role anahtarı hiçbir yerde kullanılmaz.

## Yerel geliştirme

```bash
cd services/workers-api
cp .dev.vars.example .dev.vars   # değerleri doldur
cargo install worker-build --locked
npx wrangler dev                 # Node >= 22 gerekir
BASE=http://localhost:8787 TOKEN_DIR=... tests/smoke.sh
```

Not: `wrangler dev` R2 binding'ini yerelde simüle eder; presigned URL ise gerçek R2'ye gider. Bu yüzden `complete` adımı yerelde 409 verir; tam akış dağıtılmış Worker üzerinde test edilir.

## GitHub Actions ile dağıtım

1. Repo ayarlarında Secrets ekle: `CLOUDFLARE_API_TOKEN` (Workers Scripts: Edit yetkisi), `CLOUDFLARE_ACCOUNT_ID`.
2. Worker secret'larını bir kez yaz (CI bunları değiştirmez):

```bash
cd services/workers-api
npx wrangler secret put DATABASE_URL
npx wrangler secret put R2_ACCESS_KEY_ID
npx wrangler secret put R2_SECRET_ACCESS_KEY
npx wrangler secret put RTK_API_TOKEN
npx wrangler secret put AGORA_APP_ID
npx wrangler secret put AGORA_APP_CERTIFICATE
npx wrangler secret put MESSAGE_ENCRYPTION_KEY
```

3. `main` dalına push veya Actions > workers-api > Run workflow (deploy işaretli). Workflow: fmt, native test, wasm clippy, `worker-build --release`, boyut kontrolü, `wrangler deploy`.
4. `wrangler.jsonc` içindeki `CORS_ALLOWED_ORIGINS` değerini gerçek web kaynağına ayarla.

## Doğrulama

```bash
curl https://websachat-api.websachat.workers.dev/health
# {"status":"ok","database":"up"}
```

## Geri alma ve yedek yol

- Önceki sürüm: `npx wrangler rollback`.
- Klasik sunucu: `docker build -f services/api/Dockerfile services` ile Axum imajı; aynı uç noktalar, aynı JSON.
