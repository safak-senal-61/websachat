import type { Metadata } from "next";
import Link from "next/link";
import { ArrowUpRight, Check, Smartphone, Star } from "lucide-react";
import PageShell, { PageHero } from "../../components/PageShell";
import { breadcrumbSchema, pageMeta, SITE } from "../../lib/seo";

export const metadata: Metadata = pageMeta({
  title: "Websachat İndir · Android’de ücretsiz",
  description:
    "Websachat’i Android cihazına indir. Sesli odalar, görüntülü sohbet, mesajlaşma ve parti oyunları tek uygulamada, ücretsiz. iOS sürümü yolda.",
  path: "/indir/",
});

const SHOTS = [
  { src: "/app/room-night.avif", alt: "Gece Frekansı sesli oda ekranı", label: "Sesli odalar" },
  { src: "/app/room-studio.avif", alt: "Stüdyo sohbeti ekranı", label: "Canlı sohbet" },
  { src: "/app/post-coast.avif", alt: "Kıyı temalı gönderi ekranı", label: "Keşfet akışı" },
  { src: "/app/post-paper.avif", alt: "Kağıt temalı gönderi ekranı", label: "Profil" },
  { src: "/app/post-studio.avif", alt: "Stüdyo temalı gönderi ekranı", label: "Gönderiler" },
  { src: "/app/room-city.avif", alt: "Şehrin Sesi oda ekranı", label: "Odalar" },
];

const FEATURES = [
  "İlgi alanına göre keşif akışı",
  "Birebir ve grup mesajlaşma",
  "Sesli odalarda sahne ve dinleyici modu",
  "Görüntülü arama, canlı yayın ve eşleşme",
  "Parti oyunları: Kim Casus?, Doğruluk mu Cesaret mi, Hızlı Bilgi Yarışması",
  "Engelleme, sessize alma ve raporlama",
  "Hediye ve abonelik yönetimi",
  "Türkçe arayüz, KVKK uyumlu veri işleme",
];

export default function DownloadPage() {
  return (
    <PageShell
      active="/indir/"
      schema={[
        {
          "@context": "https://schema.org",
          "@type": "SoftwareApplication",
          name: "Websachat",
          applicationCategory: "SocialNetworkingApplication",
          operatingSystem: "Android",
          url: `${SITE}/indir/`,
          downloadUrl: `${SITE}/indir/`,
          inLanguage: "tr-TR",
          description:
            "Sosyal keşif, mesajlaşma, sesli odalar, görüntülü sohbet ve parti oyunlarını tek uygulamada birleştiren sosyal platform.",
          offers: { "@type": "Offer", price: "0", priceCurrency: "TRY" },
          featureList: FEATURES,
          publisher: {
            "@type": "Organization",
            name: "Websachat",
            url: SITE,
          },
        },
        breadcrumbSchema([
          { name: "Ana sayfa", path: "/" },
          { name: "İndir", path: "/indir/" },
        ]),
      ]}
    >
      <PageHero
        kicker="İndir"
        title="Cebinde bir topluluk."
        lead="Websachat Android’de ücretsiz. Kur, hesabını oluştur ve aynı akşam bir sesli odaya katıl. iOS sürümü geliştirme aşamasında."
      >
        <div className="flex flex-wrap items-center gap-3">
          <a
            href="websachat://app/register"
            className="btn btn-primary inline-flex items-center gap-2"
          >
            <Smartphone size={17} />
            Android’de aç
          </a>
          <Link href="/nasil-calisir/" className="btn btn-ghost">
            Nasıl çalışır
          </Link>
          <span className="font-mono text-[10.5px] tracking-[0.14em] text-mist uppercase">
            Ücretsiz · Android
          </span>
        </div>
      </PageHero>

      <section className="bg-paper py-16 text-ink lg:py-24">
        <div className="wrap-x grid gap-12 lg:grid-cols-[0.9fr_1.1fr] lg:items-center lg:gap-16">
          <div>
            <span className="kicker text-deep">Uygulama</span>
            <h2 className="h2 mt-4">Ne kuruyorsun?</h2>
            <p className="lead mt-5 text-slate-ink">
              Tek uygulamada keşif, mesajlaşma, sesli oda, görüntülü görüşme ve
              oyun. Ayrı ayrı uygulama kurmaya gerek yok; hesabın hepsinde aynı.
            </p>

            <ul className="mt-8 grid gap-2.5">
              {FEATURES.map((f) => (
                <li key={f} className="flex items-start gap-2.5 text-[14.5px]">
                  <span className="mt-0.5 grid h-5 w-5 shrink-0 place-items-center rounded-full bg-ink text-paper">
                    <Check size={12} />
                  </span>
                  <span className="text-slate-ink">{f}</span>
                </li>
              ))}
            </ul>

            <div className="mt-8 flex flex-wrap items-center gap-4 rounded-2xl border border-ink/12 bg-white/60 p-4">
              <img
                src="/qr.svg"
                alt="Websachat indirme bağlantısı için QR kod"
                width={84}
                height={84}
                className="h-[84px] w-[84px] rounded-lg bg-white p-1"
              />
              <div>
                <p className="font-display text-[16px] font-semibold">
                  Telefonla aç
                </p>
                <p className="mt-1 max-w-[22rem] text-[13px] leading-relaxed text-slate-ink">
                  QR kodu kameranla okut, uygulama doğrudan açılır. Masaüstünden
                  katılmak için{" "}
                  <a
                    href="websachat://app/register"
                    className="font-semibold text-deep underline decoration-deep/30 underline-offset-4"
                  >
                    bu bağlantıyı
                  </a>{" "}
                  kullan.
                </p>
              </div>
            </div>
          </div>

          <div className="grid grid-cols-2 gap-3 sm:grid-cols-3">
            {SHOTS.map((shot) => (
              <figure
                key={shot.src}
                className="overflow-hidden rounded-2xl border border-ink/12 bg-white/60"
              >
                <img
                  src={shot.src}
                  alt={shot.alt}
                  width={360}
                  height={640}
                  loading="lazy"
                  className="aspect-[3/4] w-full object-cover"
                />
                <figcaption className="border-t border-ink/10 px-3 py-2 font-mono text-[9.5px] tracking-[0.12em] text-slate-ink uppercase">
                  {shot.label}
                </figcaption>
              </figure>
            ))}
          </div>
        </div>
      </section>

      <section className="bg-ink py-16 text-paper lg:py-24">
        <div className="wrap-x grid gap-8 lg:grid-cols-3">
          <article className="rounded-2xl border border-white/10 bg-white/[0.03] p-6">
            <span className="grid h-10 w-10 place-items-center rounded-xl border border-lime/25 bg-lime/10 text-lime">
              <Smartphone size={18} />
            </span>
            <h2 className="mt-4 font-display text-[20px] font-semibold">
              Android
            </h2>
            <p className="mt-2 text-[13.5px] leading-relaxed text-mist">
              Şu anda yayında. Uygulama içi satın almalar isteğe bağlıdır ve
              onayın olmadan tahsilat yapılmaz.
            </p>
            <a
              href="websachat://app/register"
              className="mt-4 inline-flex items-center gap-1.5 text-[13px] font-bold text-cyan"
            >
              Uygulamada aç
              <ArrowUpRight size={14} />
            </a>
          </article>

          <article className="rounded-2xl border border-white/10 bg-white/[0.03] p-6">
            <span className="grid h-10 w-10 place-items-center rounded-xl border border-amber-300/25 bg-amber-300/10 text-amber-200">
              <Star size={18} />
            </span>
            <h2 className="mt-4 font-display text-[20px] font-semibold">iOS</h2>
            <p className="mt-2 text-[13.5px] leading-relaxed text-mist">
              Geliştirme aşamasında. Yayına alındığında duyuru websachat.com
              üzerinden ve uygulama içi bildirimle yapılacak.
            </p>
            <span className="mt-4 inline-block font-mono text-[10px] tracking-[0.14em] text-mist uppercase">
              Yakında
            </span>
          </article>

          <article className="rounded-2xl border border-white/10 bg-white/[0.03] p-6">
            <span className="grid h-10 w-10 place-items-center rounded-xl border border-cyan/25 bg-cyan/10 text-cyan">
              <Check size={18} />
            </span>
            <h2 className="mt-4 font-display text-[20px] font-semibold">Web</h2>
            <p className="mt-2 text-[13.5px] leading-relaxed text-mist">
              Paylaşım bağlantıları ve profiller tarayıcıda açılır; sesli oda ve
              görüntülü deneyim mobil uygulamada tam sürümüyle sunulur.
            </p>
          </article>
        </div>
      </section>
    </PageShell>
  );
}
