import Link from 'next/link';

type Section = {
  title: string;
  body: React.ReactNode;
};

export default function LegalPage({
  title,
  subtitle,
  updated,
  sections,
  english = false,
  alternateHref,
  alternateLabel,
}: {
  title: string;
  subtitle: string;
  updated: string;
  sections: Section[];
  english?: boolean;
  alternateHref?: string;
  alternateLabel?: string;
}) {
  return (
    <main
      id="top"
      lang={english ? 'en' : 'tr'}
      className="min-h-screen bg-ink text-paper"
    >
      <div className="wrap-x pt-10 pb-6">
        <Link
          href={english ? '/en/' : '/'}
          className="inline-flex items-center gap-2.5"
          aria-label={english ? 'Websachat home' : 'Websachat ana sayfa'}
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
        </Link>
      </div>

      <section className="sec">
        <div className="wrap-x max-w-[760px]">
          <span className="kicker text-cyan">{english ? 'Legal' : 'Yasal'}</span>
          <h1 className="h2 mt-4">{title}</h1>
          <p className="lead mt-5 text-mist">{subtitle}</p>
          <p className="mt-4 font-mono text-[11px] tracking-[0.14em] text-paper/50 uppercase">
            {english ? 'Last updated' : 'Son güncelleme'}: {updated}
          </p>

          <div className="mt-12 space-y-10">
            {sections.map((s) => (
              <article key={s.title}>
                <h2 className="font-display text-[22px] font-bold tracking-[-0.02em]">
                  {s.title}
                </h2>
                <div className="mt-3 space-y-3 text-[15.5px] leading-relaxed text-mist">
                  {s.body}
                </div>
              </article>
            ))}
          </div>

          <div className="mt-14 border-t border-paper/10 pt-6 text-[13px] text-mist">
            <p>
              {english ? 'Questions? Email ' : 'Soruların için '}
              <a
                href="mailto:support@websachat.com"
                className="text-cyan hover:underline"
              >
                support@websachat.com
              </a>
              {english ? '.' : ' adresine yazabilirsin.'}
            </p>
            <p className="mt-3">
              <Link
                href={english ? '/en/' : '/'}
                className="text-cyan hover:underline"
              >
                {english ? 'Back to home' : 'Ana sayfaya dön'}
              </Link>
            </p>
            {alternateHref && alternateLabel && (
              <p className="mt-2">
                <Link
                  href={alternateHref}
                  hrefLang={english ? 'tr' : 'en'}
                  className="text-cyan hover:underline"
                >
                  {alternateLabel}
                </Link>
              </p>
            )}
          </div>
        </div>
      </section>
    </main>
  );
}