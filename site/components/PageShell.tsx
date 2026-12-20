import type { ReactNode } from "react";
import SiteHeader from "./SiteHeader";
import Footer from "./Footer";
import { jsonLdScript } from "../lib/seo";

export default function PageShell({
  active,
  english,
  children,
  schema,
}: {
  active?: string;
  english?: boolean;
  children: ReactNode;
  schema?: unknown;
}) {
  return (
    <>
      <SiteHeader active={active} english={english} />
      <main id="top">{children}</main>
      <Footer base="/" />
      {schema ? (
        <script
          type="application/ld+json"
          dangerouslySetInnerHTML={jsonLdScript(schema)}
        />
      ) : null}
    </>
  );
}

export function PageHero({
  kicker,
  title,
  lead,
  children,
}: {
  kicker: string;
  title: ReactNode;
  lead: string;
  children?: ReactNode;
}) {
  return (
    <section className="relative overflow-hidden bg-ink pt-16 pb-16 text-paper lg:pt-24 lg:pb-20">
      <div
        aria-hidden="true"
        className="pointer-events-none absolute -top-32 left-1/2 h-[420px] w-[720px] -translate-x-1/2 rounded-full bg-[radial-gradient(circle,rgba(42,140,255,0.18),transparent_65%)]"
      />
      <div className="wrap-x relative">
        <span className="kicker text-cyan">{kicker}</span>
        <h1 className="mt-5 max-w-[22ch] font-display text-[38px] leading-[0.98] font-bold tracking-[-0.035em] text-balance sm:text-[54px] lg:text-[64px]">
          {title}
        </h1>
        <p className="lead mt-6 max-w-[38rem] text-mist">{lead}</p>
        {children && <div className="mt-8">{children}</div>}
      </div>
    </section>
  );
}
