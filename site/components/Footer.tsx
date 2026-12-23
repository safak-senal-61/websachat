import { ArrowUpRight, Mail } from "lucide-react";
import CookiePreferencesLink from "./CookiePreferencesLink";

const PRODUCT = [
  { label: "Keşfet", href: "#kesfet" },
  { label: "Mesajlaşma", href: "#mesajlasma" },
  { label: "Sesli odalar", href: "#sesli" },
  { label: "Görüntülü", href: "#goruntulu" },
  { label: "Parti oyunları", href: "#oyunlar" },
];

const APP = [
  { label: "Giriş yap", href: "websachat://app/login" },
  { label: "Katıl", href: "websachat://app/register" },
  { label: "Şifremi sıfırla", href: "websachat://app/forgot-password" },
  { label: "E-posta doğrulama", href: "/dogrulandi/" },
];

const ABOUT = [
  { label: "Nasıl çalışır", href: "/nasil-calisir/" },
  { label: "Sık sorulan sorular", href: "/sss/" },
  { label: "Blog", href: "/blog/" },
  { label: "İndir", href: "/indir/" },
  { label: "Gizlilik Politikası", href: "/gizlilik/" },
  { label: "Kullanım Şartları", href: "/kosullar/" },
  { label: "E-posta Politikası", href: "/email-policy/" },
  { label: "İletişim", href: "/iletisim/" },
  { label: "English", href: "/en/" },
];

export default function Footer({ base = "" }: { base?: string }) {
  const link = (href: string) => (href.startsWith("#") ? `${base}${href}` : href);
  return (
    <footer className="relative border-t border-paper/10 bg-ink pt-16 pb-10">
      <div className="wrap-x">
        <div className="grid gap-12 lg:grid-cols-[1.4fr_0.7fr_0.7fr_0.7fr]">
          <div>
            <a
              href={base || "#top"}
              className="inline-flex items-center gap-2.5"
              aria-label="Websachat ana sayfa"
            >
              <span className="grid h-10 w-10 place-items-center rounded-[12px] bg-paper">
                <img
                  src="/brand/logo.png"
                  alt=""
                  width={28}
                  height={25}
                  className="h-[25px] w-[28px] object-contain"
                />
              </span>
              <span className="font-display text-[22px] font-bold tracking-[-0.03em]">
                websachat
              </span>
            </a>
            <p className="mt-5 max-w-[21rem] text-[14px] leading-relaxed text-mist">
              Sosyal keşif, mesajlaşma, sesli odalar, görüntülü sohbet ve parti
              oyunları tek uygulamada.
            </p>
            <a
              href="mailto:support@websachat.com"
              className="mt-5 inline-flex items-center gap-2 text-[14px] font-semibold text-paper/85 transition-colors hover:text-cyan"
            >
              <Mail size={15} className="text-cyan" />
              support@websachat.com
            </a>
          </div>

          <nav aria-label="Ürün">
            <h2 className="font-mono text-[10.5px] tracking-[0.18em] text-paper/60 uppercase">
              Ürün
            </h2>
            <ul className="mt-4 grid gap-2.5 text-[14px] text-mist">
              {PRODUCT.map((l) => (
                <li key={l.href}>
                  <a
                    href={link(l.href)}
                    className="transition-colors hover:text-paper"
                  >
                    {l.label}
                  </a>
                </li>
              ))}
            </ul>
          </nav>

          <nav aria-label="Uygulama">
            <h2 className="font-mono text-[10.5px] tracking-[0.18em] text-paper/60 uppercase">
              Uygulama
            </h2>
            <ul className="mt-4 grid gap-2.5 text-[14px] text-mist">
              {APP.map((l) => (
                <li key={l.href}>
                  <a
                    href={l.href}
                    className="inline-flex items-center gap-1 transition-colors hover:text-paper"
                  >
                    {l.label}
                    {l.href.startsWith("websachat://") && (
                      <ArrowUpRight size={13} />
                    )}
                  </a>
                </li>
              ))}
            </ul>
          </nav>

          <nav aria-label="Websachat">
            <h2 className="font-mono text-[10.5px] tracking-[0.18em] text-paper/60 uppercase">
              Websachat
            </h2>
            <ul className="mt-4 grid gap-2.5 text-[14px] text-mist">
              {ABOUT.map((l) => (
                <li key={l.href}>
                  <a
                    href={link(l.href)}
                    className="transition-colors hover:text-paper"
                  >
                    {l.label}
                  </a>
                </li>
              ))}
            </ul>
          </nav>
        </div>

        <div className="mt-14 flex flex-col gap-3 border-t border-paper/10 pt-6 text-[12.5px] text-mist sm:flex-row sm:items-center sm:justify-between">
          <span className="flex flex-wrap items-center gap-x-4 gap-y-1">
            <span>© 2026 Websachat · Tüm hakları saklıdır.</span>
            <CookiePreferencesLink />
          </span>
          <span className="font-mono text-[10.5px] tracking-[0.16em] uppercase">
            Connect. Chat. Have Fun.
          </span>
        </div>
      </div>
    </footer>
  );
}
