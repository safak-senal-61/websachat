# Cloudflare deployment runbook

Bu belge production deployment için gerekenleri sırayla listeler. Değerler repoda tutulmaz; komutlar da değer istemez.

## Ön koşullar

- **Workers Paid planı.** Containers bu planda çalışır. Hesapta şu an yalnızca `R2 Paid` aboneliği var; plan yükseltilmeden `wrangler deploy` container ayağa kaldıramaz.
- **R2 S3 erişim anahtarı.** `websachat-media` bucket'ına Object Read+Write ile sınırlı hesap token'ı (`websachat-media-r2-s3`) oluşturuldu. S3 access key id = token id, secret = token değerinin SHA-256 hex özeti. Değerler repoda yok; presigned PUT/GET/HEAD/DELETE R2'ye karşı doğrulandı.
- **Veritabanı.** `DATABASE_URL` (Neon) ve `SUPABASE_URL` erişilebilir olmalı. Container health check `select 1` çalıştırdığı için DB yoksa container sağlıklı sayılmaz.
- **Adres.** Hesapta zone yok. `workers.dev` alt alan adı `websachat` olarak oluşturuldu; deploy sonrası adres `https://websachat-edge.websachat.workers.dev` olur.

## Gizli değerlerin yerleri

Worker secret (container'a `ctx.container.start({env})` ile aktarılır):

| Secret | Kaynak |
| --- | --- |
| `DATABASE_URL` | Neon bağlantı dizesi |
| `SUPABASE_URL` | Supabase proje URL'i |
| `SUPABASE_JWT_AUDIENCE` | Genelde `authenticated` |
| `R2_ACCOUNT_ID` | Cloudflare hesap kimliği |
| `R2_ACCESS_KEY_ID` | R2 API token |
| `R2_SECRET_ACCESS_KEY` | R2 API token |
| `R2_BUCKET_NAME` | `websachat-media` |
| `R2_ENDPOINT` | `https://<ACCOUNT_ID>.r2.cloudflarestorage.com` |
| `R2_REGION` | `auto` |

Worker değişkeni (`wrangler.jsonc` içindeki `vars`): `CORS_ALLOWED_ORIGIN`. Boş bırakılırsa CORS başlığı hiç yazılmaz; Pages/web origin'i buraya girilmeli.

`R2_*` grubu eksikse API açılır ama medya uçları `503` döner. Grup yarım doldurulursa container başlamaz; edge tarafı bu durumda R2 değişkenlerini hiç geçirmez ve uyarı loglar.

## Adımlar

```bash
cd services/api

# 1) Kimlik (CI'da CLOUDFLARE_API_TOKEN ortam değişkeni kullanılabilir)
npx wrangler login

# 2) Secret'lar (her komut değeri gizli olarak sorar)
npx wrangler secret put DATABASE_URL
npx wrangler secret put SUPABASE_URL
npx wrangler secret put SUPABASE_JWT_AUDIENCE
npx wrangler secret put R2_ACCOUNT_ID
npx wrangler secret put R2_ACCESS_KEY_ID
npx wrangler secret put R2_SECRET_ACCESS_KEY
npx wrangler secret put R2_BUCKET_NAME
npx wrangler secret put R2_ENDPOINT
npx wrangler secret put R2_REGION

# 3) Deploy
npx wrangler deploy
```

## Doğrulama

```bash
curl -sS https://<API_HOST>/health
# {"status":"ok","database":"up"}

# Yetkilendirilmiş yükleme akışı (TOKEN: Supabase erişim token'ı)
curl -sS -X POST https://<API_HOST>/v1/media/upload-url \
  -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"mime_type":"image/png","byte_size":12345}'

# Dönen upload_url'e dosyayı, dönen content-type başlığıyla PUT et, sonra:
curl -sS -X POST https://<API_HOST>/v1/media/<MEDIA_ID>/complete -H "Authorization: Bearer $TOKEN"
curl -sS https://<API_HOST>/v1/media/<MEDIA_ID>/url -H "Authorization: Bearer $TOKEN"
```

Beklenen davranış: `complete` gerçek boyut/tür beyanla uyuşmazsa `422` döner ve kayıt `failed` olur; yayındaki gönderiye bağlı medya `DELETE` ile silinmez.

## CI

`.github/workflows/api-ci.yml` her PR'da `cargo fmt --check`, `cargo clippy -D warnings`, `cargo test`, release build ve Docker image build çalıştırır. Deploy iş akışı bilerek eklenmedi: repo secret'ları ve plan yükseltmesi tamamlanmadan çalıştırmak yanıltıcı olur.

## Geri alma

```bash
npx wrangler deployments list
npx wrangler rollback
```

Secret'lar deploy'dan bağımsızdır; geri alma veritabanı veya R2 içeriğini etkilemez.
