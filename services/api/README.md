# Websachat API

Rust API ve PostgreSQL migration alanı.

Henüz çalışan bir Rust servisi yok. Neon üzerinde çekirdek uygulama şeması uygulandı; kimlik doğrulama Supabase Auth'a, uygulama verisi Neon'a ayrıldı.

## Mevcut içerik

```text
migrations/
  0001_core_schema.sql
```

`0001_core_schema.sql` profil, medya, gönderi, yorum, beğeni, kaydetme ve takip tablolarını oluşturur. `profiles.id` Supabase Auth kullanıcı UUID'sidir; iki veritabanı arasında foreign key yoktur. API yazılırken bu kimlik yalnızca doğrulanmış JWT `sub` değerinden alınmalıdır.

Şema Neon `production` branch'ine uygulandı ve tablolar/kısıtlar doğrulandı. Migration SQLx geçmişine işlenmedi; servis eklenirken mevcut şemayı bozmadan migration yöntemi belirlenecek. Dosyayı körlemesine yeniden çalıştırma.

## Planlanan servis

Axum + Tokio, SQLx, Supabase JWT doğrulama, Redis rate limit, Cloudflare R2 presigned upload, WebSocket mesajlaşma ve FCM. Modüller, güvenlik sınırları ve aşamalar `docs/ARCHITECTURE.md`, `docs/INFRASTRUCTURE.md` ve `docs/ROADMAP.md` içinde.

Sırlar repoya yazılmaz. Neon bağlantısı `DATABASE_URL`, R2 anahtarları ve diğer servis sırları yalnızca çalışma ortamında tutulacak.
