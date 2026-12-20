import type { Metadata } from "next";
import Link from "next/link";
import {
  ArrowUpRight,
  Gamepad2,
  MessageSquare,
  Mic,
  ShieldCheck,
  UserPlus,
  Video,
} from "lucide-react";
import PageShell, { PageHero } from "../../components/PageShell";
import { breadcrumbSchema, pageMeta, SITE } from "../../lib/seo";

export const metadata: Metadata = pageMeta({
  title: "Nasıl Çalışır? · Websachat",
  description:
    "Websachat nasıl çalışır: hesap oluşturma, ilgi alanına göre keşif, sesli odalar, görüntülü sohbet ve parti oyunları. Beş adımda başlangıç rehberi.",
  path: "/nasil-calisir/",
});

const STEPS = [
  {
    icon: UserPlus,
    title: "Hesabını oluştur",
    body: "E-posta adresinle kayıt ol, doğrulama bağlantısına dokun ve profilini tamamla. Doğrulanmış hesap, topluluk özelliklerinin tamamına erişir.",
    note: "Yaklaşık 2 dakika",
  },
  {
    icon: MessageSquare,
    title: "İlgi alanlarını seç",
    body: "Müzik, sohbet, oyun, yayın gibi kategorilerden ilgi alanlarını işaretle. Keşfet akışı bu seçimlere göre şekillenir; istediğin zaman değiştirebilirsin.",
    note: "Kişiselleştirilmiş akış",
  },
  {
    icon: Mic,
    title: "Sesli odaya katıl",
    body: "Açık odaları gez, dinleyici olarak katıl veya sahneye çıkıp konuş. Oda içinde tepki gönderebilir, mikrofonunu yönetebilirsin.",
    note: "Canlı ses",
  },
  {
    icon: Video,
    title: "Görüntülü tanış",
    body: "Görüntülü arama başlat, canlı yayın aç veya görüntülü eşleşme ile yeni insanlarla tanış. Kamera ve mikrofon izinleri tamamen senin kontrolünde.",
    note: "İsteğe bağlı kamera",
  },
  {
    icon: Gamepad2,
    title: "Oyunu başlat",
    body: "Odadayken parti oyunları menüsünden Kim Casus?, Doğruluk mu Cesaret mi veya Hızlı Bilgi Yarışması seç. Oyun odadaki herkesle birlikte oynanır.",
    note: "3 oyun modu",
  },
];

const SAFETY = [
  {
    icon: ShieldCheck,
    title: "Moderasyon kuyruğu",
    body: "Bildirimler öncelik sırasına göre incelenir; yüksek öncelikli raporlar öne alınır. Kararlar denetim kaydına yazılır.",
  },
  {
    icon: MessageSquare,
    title: "Engelle ve sessize al",
    body: "Rahatsız eden bir kullanıcıyı engellediğinde profilin ve içeriklerin ona görünmez, mesaj gönderemez.",
  },
  {
    icon: ShieldCheck,
    title: "Şeffaf veri kullanımı",
    body: "Hangi verinin hangi amaçla işlendiği Gizlilik Politikası’nda madde madde yazılı. Silme talebi 30 gün içinde tamamlanır.",
  },
];

export default function HowItWorksPage() {
  return (
    <PageShell
      active="/nasil-calisir/"
      schema={[
        {
          "@context": "https://schema.org",
          "@type": "HowTo",
          name: "Websachat nasıl kullanılır",
          description:
            "Websachat hesabı oluşturup sesli odalara, görüntülü sohbete ve parti oyunlarına katılma adımları.",
          totalTime: "PT5M",
          step: STEPS.map((s, i) => ({
            "@type": "HowToStep",
            position: i + 1,
            name: s.title,
            text: s.body,
            url: `${SITE}/nasil-calisir/#adim-${i + 1}`,
          })),
        },
        breadcrumbSchema([
          { name: "Ana sayfa", path: "/" },
          { name: "Nasıl çalışır", path: "/nasil-calisir/" },
        ]),
      ]}
    >
      <PageHero
        kicker="Rehber"
        title="Beş adımda Websachat."
        lead="Kayıttan ilk oyununa kadar tüm akış tek yerde. Adımlar sırayla ilerliyor; her birinde ne olduğunu ve ne kadar sürdüğünü yazdık."
      >
        <div className="flex flex-wrap gap-2.5">
          <a href="websachat://app/register" className="btn btn-primary">
            Hemen başla
            <ArrowUpRight size={16} />
          </a>
          <Link href="/sss/" className="btn btn-ghost">
            Sık sorulan sorular
          </Link>
        </div>
      </PageHero>

      <section className="bg-paper py-16 text-ink lg:py-24">
        <div className="wrap-x">
          <div className="max-w-2xl">
            <span className="kicker text-deep">Akış</span>
            <h2 className="h2 mt-4">Sırayla ne oluyor?</h2>
            <p className="lead mt-5 text-slate-ink">
              Uygulama, ilk açılışta seni kayıttan keşfete kadar yönlendirir.
              Adımların hiçbiri zorunlu değil; ilgi alanlarını atlayıp doğrudan
              odalara da bakabilirsin.
            </p>
          </div>

          <ol className="mt-12 grid gap-4">
            {STEPS.map((step, i) => {
              const Icon = step.icon;
              return (
                <li
                  key={step.title}
                  id={`adim-${i + 1}`}
                  className="scroll-mt-24 rounded-3xl border border-ink/12 bg-white/60 p-5 sm:p-7"
                >
                  <div className="flex flex-col gap-5 sm:flex-row sm:items-start">
                    <div className="flex items-center gap-3 sm:w-[190px] sm:shrink-0">
                      <span className="grid h-12 w-12 place-items-center rounded-2xl bg-ink text-paper">
                        <Icon size={20} />
                      </span>
                      <span className="font-mono text-[11px] tracking-[0.16em] text-slate-ink uppercase">
                        Adım {String(i + 1).padStart(2, "0")}
                      </span>
                    </div>
                    <div className="min-w-0">
                      <h3 className="font-display text-[22px] font-semibold tracking-[-0.02em] sm:text-[26px]">
                        {step.title}
                      </h3>
                      <p className="mt-2 max-w-[52rem] text-[15px] leading-relaxed text-slate-ink">
                        {step.body}
                      </p>
                      <p className="mt-3 font-mono text-[10.5px] tracking-[0.12em] text-deep uppercase">
                        {step.note}
                      </p>
                    </div>
                  </div>
                </li>
              );
            })}
          </ol>
        </div>
      </section>

      <section className="bg-ink py-16 text-paper lg:py-24">
        <div className="wrap-x">
          <div className="max-w-2xl">
            <span className="kicker text-cyan">Güvenlik</span>
            <h2 className="h2 mt-4 text-paper">Aynı akışta güvenlik.</h2>
            <p className="lead mt-5 text-mist">
              Sosyal bir platformda tanışmak kadar korunmak da önemli. Bu üç
              mekanizma her hesapta varsayılan olarak açık.
            </p>
          </div>
          <div className="mt-10 grid gap-4 sm:grid-cols-3">
            {SAFETY.map((item) => {
              const Icon = item.icon;
              return (
                <article
                  key={item.title}
                  className="rounded-2xl border border-white/10 bg-white/[0.03] p-5"
                >
                  <span className="grid h-10 w-10 place-items-center rounded-xl border border-cyan/25 bg-cyan/10 text-cyan">
                    <Icon size={18} />
                  </span>
                  <h3 className="mt-4 font-display text-[18px] font-semibold">
                    {item.title}
                  </h3>
                  <p className="mt-2 text-[13.5px] leading-relaxed text-mist">
                    {item.body}
                  </p>
                </article>
              );
            })}
          </div>
        </div>
      </section>
    </PageShell>
  );
}
