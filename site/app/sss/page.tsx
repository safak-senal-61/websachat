import type { Metadata } from "next";
import Link from "next/link";
import { Mail, Plus } from "lucide-react";
import PageShell, { PageHero } from "../../components/PageShell";
import { breadcrumbSchema, faqSchema, pageMeta } from "../../lib/seo";

export const metadata: Metadata = pageMeta({
  title: "Sık Sorulan Sorular · Websachat",
  description:
    "Websachat hesabı, sesli odalar, görüntülü sohbet, parti oyunları, gizlilik ve güvenlik hakkında en çok sorulan soruların yanıtları.",
  path: "/sss/",
});

type Group = {
  title: string;
  items: ReadonlyArray<{ q: string; a: string }>;
};

const GROUPS: ReadonlyArray<Group> = [
  {
    title: "Hesap ve kayıt",
    items: [
      {
        q: "Websachat nedir?",
        a: "Websachat; sosyal keşif, mesajlaşma, sesli odalar, görüntülü görüşme ve parti oyunlarını tek uygulamada birleştiren bir sosyal platformdur. Yeni insanlarla tanışabilir, ilgi alanına göre oda bulabilir ve arkadaşlarınla aynı anda oyun oynayabilirsin.",
      },
      {
        q: "Nasıl kayıt olurum?",
        a: "Uygulamayı Android cihazına kur, e-posta adresinle kayıt ol ve gelen kutundaki doğrulama bağlantısına dokun. Doğrulama tamamlandığında profilini oluşturup ilgi alanlarını seçebilirsin. Doğrulanmamış hesaplar mesajlaşma ve oda oluşturma gibi özellikleri kullanamaz.",
      },
      {
        q: "Hesabımı nasıl silerim?",
        a: "Ayarlar > Hesap > Hesabı sil adımını izle. Silme talebi 30 gün içinde tamamlanır; yedeklerden temizlik en fazla 90 gün sürebilir. Yasal olarak saklanması gereken kayıtlar (örneğin ödeme ve fatura kayıtları) bu sürenin dışında tutulur.",
      },
      {
        q: "Şifremi unuttum, ne yapmalıyım?",
        a: "Giriş ekranındaki “Şifremi unuttum” bağlantısını kullan. Kayıtlı e-posta adresine sıfırlama bağlantısı gönderilir. Bağlantı 30 dakika geçerlidir; gelmezse spam klasörünü kontrol et ve support@websachat.com adresine yaz.",
      },
      {
        q: "Aynı hesabı birden fazla cihazda kullanabilir miyim?",
        a: "Evet. Hesabın tek; oturumlar cihaz bazında açılır. Güvenlik için tanımadığın bir cihaz görürsen Ayarlar > Güvenlik bölümünden o oturumu kapatabilirsin.",
      },
    ],
  },
  {
    title: "Sesli odalar ve görüntülü sohbet",
    items: [
      {
        q: "Sesli sohbeti nasıl kullanırım?",
        a: "Sesli oda açabilir, sahneye çıkıp konuşabilir veya dinleyici olarak katılabilirsin. Oda içinde tepki gönderebilir, mikrofonunu kapatabilir ve istersen parti oyunu başlatabilirsin. Oda kuralları oda sahibi tarafından belirlenir.",
      },
      {
        q: "Görüntülü sohbet var mı?",
        a: "Evet. Görüntülü arama başlatabilir, canlı video yayını açabilir veya görüntülü eşleşme ile yeni insanlarla tanışabilirsin. Görüntülü eşleşmede kamera ve mikrofon izinlerini yalnızca sen verirsin; istediğin an kapatabilirsin.",
      },
      {
        q: "Oda açmak ücretli mi?",
        a: "Oda açmak ve odalara katılmak ücretsizdir. Bazı hediye ve abonelik özellikleri isteğe bağlı ücretlidir; bu işlemler uygulama içinde açıkça gösterilir ve onayın olmadan tahsilat yapılmaz.",
      },
      {
        q: "Yayınımı kimler görebilir?",
        a: "Canlı yayınlar, yayını başlattığın odanın görünürlük ayarına göre listelenir. Yayını istediğin an durdurabilir, kaydı kapatabilir ve yayını odadan kaldırabilirsin.",
      },
    ],
  },
  {
    title: "Parti oyunları",
    items: [
      {
        q: "Parti oyunları nasıl çalışır?",
        a: "Bir odadayken parti oyunları menüsünü aç, Kim Casus?, Doğruluk mu Cesaret mi veya Hızlı Bilgi Yarışması arasından seç. Oyun odadaki herkesle birlikte oynanır; puanlar oturum boyunca canlı güncellenir.",
      },
      {
        q: "Oyun için ayrı bir uygulama gerekiyor mu?",
        a: "Hayır. Parti oyunları Websachat içinde çalışır. Oyun başlatan kişi oda sahibi veya moderatör olmalıdır; diğer katılımcılar odaya katıldıklarında otomatik olarak oyuna dahil olur.",
      },
      {
        q: "Oyun sırasında bağlantım koparsa ne olur?",
        a: "Kısa süreli kopmalarda oyuna geri dönebilirsin; oturum birkaç dakika açık tutulur. Uzun kopmalarda oyun senin adına devam eder ve tur sonunda puanlar korunur.",
      },
    ],
  },
  {
    title: "Gizlilik ve güvenlik",
    items: [
      {
        q: "Hangi verilerimi topluyorsunuz?",
        a: "Hesap bilgileri (e-posta, kullanıcı adı, doğrulama durumu), kullandığın özelliklere ait içerikler, cihaz ve oturum bilgileri ile güvenlik kayıtları. Ayrıntılı liste ve işleme amaçları Gizlilik Politikası’nda yer alır.",
      },
      {
        q: "Mesajlarım uçtan uca şifreli mi?",
        a: "Aktarım sırasında tüm trafik TLS ile şifrelenir. Sunucuda saklanan içerikler şifreli disklerde tutulur ve yalnızca yetkili sistemler erişebilir. Moderasyon incelemeleri kayıt altına alınır.",
      },
      {
        q: "Rahatsız edici bir kullanıcıyı nasıl bildiririm?",
        a: "Mesaj, profil veya oda menüsündeki “Bildir” seçeneğini kullan. Bildirimler moderasyon kuyruğuna düşer; yüksek öncelikli raporlar önce incelenir. İstersen kullanıcıyı engelleyebilir veya sessize alabilirsin.",
      },
      {
        q: "Engellediğim kişi beni görebilir mi?",
        a: "Engelleme sonrasında o kişi senin profilini ve içeriklerini göremez, sana mesaj gönderemez. Karşılıklı etkileşim gerektiren özelliklerde eşleşme yapılmaz.",
      },
      {
        q: "Yaş sınırı var mı?",
        a: "Websachat 18 yaş ve üzeri kullanıcılar içindir. Kayıt sırasında yaş beyanı alınır; yaş sınırı ihlali bildirimleri öncelikli olarak incelenir ve gerekli görüldüğünde hesap kapatılır.",
      },
    ],
  },
  {
    title: "Uygulama ve erişim",
    items: [
      {
        q: "iOS sürümü ne zaman çıkacak?",
        a: "iOS sürümü geliştirme aşamasında. Yayına alındığında duyuru websachat.com üzerinden ve uygulama içi bildirimle yapılacak. Şu anda uygulama Android’de yayında.",
      },
      {
        q: "Websachat’i web tarayıcısından kullanabilir miyim?",
        a: "websachat.com üzerinden hesabına giriş yapabilir, paylaşım bağlantılarını açabilir ve profilleri görüntüleyebilirsin. Sesli oda ve görüntülü görüşme deneyimi şimdilik mobil uygulamada tam sürümüyle sunuluyor.",
      },
      {
        q: "Bildirimleri nasıl kapatırım?",
        a: "Ayarlar > Bildirimler bölümünden push, e-posta ve uygulama içi bildirimleri ayrı ayrı kapatabilirsin. Sessiz saatler tanımlayarak belirli aralıklarda bildirim almayı tamamen durdurabilirsin.",
      },
      {
        q: "Destek ekibine nasıl ulaşırım?",
        a: "support@websachat.com adresine e-posta gönderebilirsin. Hesap ve güvenlik taleplerinde kullanıcı adını eklemen incelemeyi hızlandırır. Yanıt süresi hedefi iş günlerinde 24 saattir.",
      },
    ],
  },
];

const ALL = GROUPS.flatMap((g) => g.items);

export default function FaqPage() {
  return (
    <PageShell
      active="/sss/"
      schema={[
        faqSchema(ALL),
        breadcrumbSchema([
          { name: "Ana sayfa", path: "/" },
          { name: "Sık sorulan sorular", path: "/sss/" },
        ]),
      ]}
    >
      <PageHero
        kicker="Destek"
        title="Sorular ve net yanıtlar."
        lead="Hesap, sesli odalar, parti oyunları, gizlilik ve uygulama erişimi hakkında en çok sorulanlar. Aradığını bulamazsan destek ekibi bir e-posta uzağında."
      >
        <div className="flex flex-wrap gap-2.5">
          <a href="#gruplar" className="btn btn-primary">
            Sorulara git
          </a>
          <a
            href="mailto:support@websachat.com"
            className="btn btn-ghost inline-flex items-center gap-2"
          >
            <Mail size={16} />
            support@websachat.com
          </a>
        </div>
      </PageHero>

      <section id="gruplar" className="bg-paper py-16 text-ink lg:py-24">
        <div className="wrap-x grid gap-14 lg:grid-cols-[0.36fr_0.64fr] lg:gap-16">
          <aside className="lg:sticky lg:top-24 lg:self-start">
            <span className="kicker text-deep">İçindekiler</span>
            <nav aria-label="SSS bölümleri" className="mt-4 grid gap-2">
              {GROUPS.map((g, i) => (
                <a
                  key={g.title}
                  href={`#g-${i}`}
                  className="flex items-baseline justify-between gap-3 border-b border-ink/10 py-2.5 text-[14px] font-semibold text-ink transition-colors hover:text-deep"
                >
                  {g.title}
                  <span className="font-mono text-[10.5px] text-slate-ink">
                    {String(g.items.length).padStart(2, "0")}
                  </span>
                </a>
              ))}
            </nav>
            <p className="mt-6 text-[13px] leading-relaxed text-slate-ink">
              Cevabını bulamadığın bir konu varsa{" "}
              <a
                href="mailto:support@websachat.com"
                className="font-semibold text-deep underline decoration-deep/30 underline-offset-4"
              >
                bize yaz
              </a>
              ; 24 saat içinde dönüş yapıyoruz.
            </p>
          </aside>

          <div className="grid gap-12">
            {GROUPS.map((group, gi) => (
              <section key={group.title} id={`g-${gi}`} className="scroll-mt-24">
                <h2 className="font-display text-[24px] font-semibold tracking-[-0.02em] sm:text-[28px]">
                  {group.title}
                </h2>
                <div className="mt-4 border-t border-ink/12">
                  {group.items.map((item) => (
                    <details
                      key={item.q}
                      className="group border-b border-ink/12 py-1"
                    >
                      <summary className="flex cursor-pointer list-none items-start justify-between gap-6 py-5 [&::-webkit-details-marker]:hidden">
                        <h3 className="font-display text-[17px] leading-snug font-semibold tracking-[-0.01em] sm:text-[20px]">
                          {item.q}
                        </h3>
                        <span
                          aria-hidden="true"
                          className="mt-0.5 grid h-8 w-8 shrink-0 place-items-center rounded-full border border-ink/20 text-ink transition-transform duration-300 group-open:rotate-45 group-open:border-ink group-open:bg-ink group-open:text-paper"
                        >
                          <Plus size={15} />
                        </span>
                      </summary>
                      <p className="max-w-[46rem] pb-5 text-[14.5px] leading-relaxed text-slate-ink">
                        {item.a}
                      </p>
                    </details>
                  ))}
                </div>
              </section>
            ))}
          </div>
        </div>
      </section>

      <section className="bg-ink py-16 text-paper lg:py-20">
        <div className="wrap-x flex flex-col items-start justify-between gap-6 sm:flex-row sm:items-center">
          <div>
            <h2 className="font-display text-[26px] font-semibold tracking-[-0.02em] sm:text-[32px]">
              Hazırsan başlayalım.
            </h2>
            <p className="mt-2 max-w-xl text-[14.5px] text-mist">
              Android’de ücretsiz. Hesabını oluştur, ilgi alanlarını seç ve ilk
              odana katıl.
            </p>
          </div>
          <div className="flex flex-wrap gap-2.5">
            <a href="websachat://app/register" className="btn btn-primary">
              Katıl
            </a>
            <Link href="/nasil-calisir/" className="btn btn-ghost">
              Nasıl çalışır
            </Link>
          </div>
        </div>
      </section>
    </PageShell>
  );
}
