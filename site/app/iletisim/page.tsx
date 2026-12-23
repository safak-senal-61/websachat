import Link from 'next/link';
import { Clock, Mail, ShieldCheck } from 'lucide-react';
import PageShell, { PageHero } from '../../components/PageShell';
import { breadcrumbSchema, pageMeta, SITE } from '../../lib/seo';

export const metadata = pageMeta({
  title: 'İletişim ve Destek · Websachat',
  description:
    'Websachat destek ekibine ulaşın. Hesap, gizlilik, e-posta ve kötüye kullanım konularında support@websachat.com adresine yazabilirsiniz.',
  path: '/iletisim/',
  trPath: '/iletisim/',
  enPath: '/en/contact/',
});

export default function ContactPage() {
  return (
    <PageShell
      active="/iletisim/"
      schema={[
        {
          '@context': 'https://schema.org',
          '@type': 'ContactPage',
          name: 'Websachat İletişim ve Destek',
          url: `${SITE}/iletisim/`,
          inLanguage: 'tr-TR',
          description:
            'Websachat destek ve iletişim bilgileri: hesap, gizlilik, e-posta ve kötüye kullanım konuları.',
        },
        breadcrumbSchema([
          { name: 'Ana sayfa', path: '/' },
          { name: 'İletişim', path: '/iletisim/' },
        ]),
      ]}
    >
      <PageHero
        kicker="İletişim"
        title="Bize ulaş."
        lead="Hesap, gizlilik, e-posta ve kötüye kullanım konularında destek ekibine yazabilirsin. İletişim için giriş yapman veya hesap oluşturman gerekmez."
      >
        <a
          href="mailto:support@websachat.com"
          className="btn btn-primary inline-flex items-center gap-2"
        >
          <Mail size={17} />
          support@websachat.com
        </a>
      </PageHero>

      <section className="bg-paper py-16 text-ink lg:py-24">
        <div className="wrap-x grid gap-8 lg:grid-cols-[1.05fr_0.95fr] lg:gap-14">
          <div>
            <span className="kicker text-deep">Destek</span>
            <h2 className="h2 mt-4">Hangi konuda yazabilirsin?</h2>
            <p className="lead mt-5 text-slate-ink">
              Mesajında hesabında kullandığın e-posta adresini ve konuyu kısaca
              belirt. Şifreni veya başka bir gizli bilgiyi e-postayla paylaşma.
            </p>

            <ul className="mt-8 grid gap-3">
              {[
                'Hesap erişimi, e-posta doğrulama ve şifre sıfırlama sorunları.',
                'Gizlilik, kişisel veri, erişim ve silme talepleri.',
                'Beklenmeyen veya istenmeyen e-posta bildirimleri.',
                'Spam, taciz, sahte hesap ve kötüye kullanım bildirimleri.',
                'Site, uygulama ve politika sayfalarıyla ilgili geri bildirimler.',
              ].map((item) => (
                <li
                  key={item}
                  className="flex items-start gap-3 rounded-2xl border border-ink/12 bg-white/60 p-4 text-[14.5px] leading-relaxed text-slate-ink"
                >
                  <span className="mt-1 grid h-5 w-5 shrink-0 place-items-center rounded-full bg-ink text-paper">
                    <Mail size={11} />
                  </span>
                  {item}
                </li>
              ))}
            </ul>
          </div>

          <div className="grid gap-4 self-start">
            <article className="rounded-3xl border border-ink/12 bg-white/60 p-6 sm:p-8">
              <span className="grid h-11 w-11 place-items-center rounded-xl bg-ink text-paper">
                <ShieldCheck size={19} />
              </span>
              <h2 className="mt-4 font-display text-[23px] font-semibold tracking-[-0.02em]">
                Hizmet operatörü
              </h2>
              <p className="mt-2 text-[14.5px] leading-relaxed text-slate-ink">
                Websachat, Websachat ekibi tarafından işletilen bir sosyal
                uygulamadır. Bu site üzerinden yayımlanan resmî destek adresi
                support@websachat.com&apos;dur.
              </p>
              <a
                href="mailto:support@websachat.com"
                className="mt-4 inline-flex items-center gap-2 text-[14px] font-bold text-deep hover:underline"
              >
                <Mail size={15} />
                support@websachat.com
              </a>
            </article>

            <article className="rounded-3xl border border-ink/12 bg-white/60 p-6 sm:p-8">
              <span className="grid h-11 w-11 place-items-center rounded-xl bg-ink text-paper">
                <Clock size={19} />
              </span>
              <h2 className="mt-4 font-display text-[23px] font-semibold tracking-[-0.02em]">
                Yanıt süresi
              </h2>
              <p className="mt-2 text-[14.5px] leading-relaxed text-slate-ink">
                Gizlilik ve veri taleplerini kimliğini doğruladıktan sonra en geç
                30 gün içinde yanıtlarız. Diğer destek mesajlarını mümkün olan en
                kısa sürede incelemeye çalışırız.
              </p>
              <Link
                href="/gizlilik/"
                className="mt-4 inline-flex text-[14px] font-bold text-deep hover:underline"
              >
                Gizlilik Politikası
              </Link>
            </article>

            <article className="rounded-3xl border border-ink/12 bg-ink p-6 text-paper sm:p-8">
              <h2 className="font-display text-[21px] font-semibold">
                İngilizce politikalar
              </h2>
              <p className="mt-2 text-[13.5px] leading-relaxed text-mist">
                İngilizce gizlilik, kullanım şartları ve e-posta politikası
                sayfaları da yayımlanır.
              </p>
              <div className="mt-4 flex flex-wrap gap-x-4 gap-y-2 text-[13px] font-semibold">
                <Link href="/en/privacy/" className="text-cyan hover:underline">
                  Privacy Policy
                </Link>
                <Link href="/en/terms/" className="text-cyan hover:underline">
                  Terms of Service
                </Link>
                <Link href="/email-policy/" className="text-cyan hover:underline">
                  Email Policy
                </Link>
              </div>
            </article>
          </div>
        </div>
      </section>
    </PageShell>
  );
}
