import { ArrowUpRight, Globe, Mail } from "lucide-react";

export default function FinalCta() {
  return (
    <section
      id="katil"
      className="relative overflow-hidden bg-ink py-16 lg:py-24"
      aria-labelledby="katil-title"
    >
      <div className="grid-lines absolute inset-0" aria-hidden="true" />

      <div className="wrap-x relative">
        <div className="relative overflow-hidden rounded-[34px] border border-paper/12 bg-[radial-gradient(120%_120%_at_12%_0%,rgba(31,211,242,0.24),transparent_55%),radial-gradient(90%_90%_at_100%_100%,rgba(42,140,255,0.3),transparent_55%),linear-gradient(160deg,#0d2440,#071120)] p-7 sm:p-12 lg:p-16">
          <div className="grid items-center gap-12 lg:grid-cols-[1.15fr_0.85fr]">
            <div>
              <span className="kicker text-cyan">11 — Katıl</span>
              <span className="mt-3 block font-mono text-[10.5px] tracking-[0.18em] text-mist uppercase">
                Ready for a New Social Experience?
              </span>
              <h2 id="katil-title" className="h2 mt-4 max-w-[15ch]">
                Yeni bir sosyal deneyime hazır mısın?
              </h2>
              <p className="lead mt-5 max-w-[31rem] text-mist">
                Websachat&apos;e katıl. Uygulama Android&apos;de yayında; iOS
                sürümü yakında geliyor.
              </p>

              <div className="mt-8 flex flex-wrap gap-3.5">
                <a href="websachat://app/register" className="btn btn-primary">
                  Websachat&apos;e katıl
                  <ArrowUpRight size={18} />
                </a>
                <a href="websachat://app" className="btn btn-ghost">
                  Uygulamayı aç
                </a>
              </div>

              <ul className="mt-8 flex flex-wrap gap-x-6 gap-y-2.5 text-[13.5px] text-mist">
                <li className="flex items-center gap-2">
                  <Globe size={14} className="text-cyan" /> websachat.com
                </li>
                <li className="flex items-center gap-2">
                  <Globe size={14} className="text-cyan" /> api.websachat.com
                </li>
                <li>
                  <a
                    href="mailto:destek@websachat.com"
                    className="flex items-center gap-2 transition-colors hover:text-paper"
                  >
                    <Mail size={14} className="text-cyan" />{" "}
                    destek@websachat.com
                  </a>
                </li>
              </ul>
            </div>

            <div className="flex flex-col items-center gap-4 justify-self-center">
              <div className="rounded-[28px] bg-paper p-5 shadow-[0_30px_70px_-22px_rgba(0,0,0,0.65)]">
                <img
                  src="/qr.svg"
                  alt="websachat.com adresine giden QR kod"
                  width={184}
                  height={184}
                  className="h-[184px] w-[184px]"
                  loading="lazy"
                />
              </div>
              <p className="text-center font-mono text-[10.5px] tracking-[0.16em] text-mist uppercase">
                Telefonla tara
                <span className="mt-1 block text-paper">websachat.com</span>
              </p>
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}
