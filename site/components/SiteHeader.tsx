"use client";

import { useState } from "react";
import { ArrowUpRight, Menu, X } from "lucide-react";
import { setLanguagePreference } from "./GeoLanguage";

const NAV = [
  { label: "Ana sayfa", en: "Home", href: "/" },
  { label: "Nasıl çalışır", en: "How it works", href: "/nasil-calisir/" },
  { label: "SSS", en: "FAQ", href: "/sss/" },
  { label: "Blog", en: "Blog", href: "/blog/" },
  { label: "İndir", en: "Download", href: "/indir/" },
];

export default function SiteHeader({
  active,
  english,
}: {
  active?: string;
  english?: boolean;
}) {
  const [open, setOpen] = useState(false);
  const t = (item: { label: string; en: string }) => (english ? item.en : item.label);

  return (
    <header className="sticky top-0 z-50 border-b border-paper/10 bg-ink/95 backdrop-blur-md">
      <div className="wrap-x flex h-[68px] items-center justify-between gap-6">
        <a
          href="/"
          className="flex items-center gap-2.5"
          aria-label="Websachat ana sayfa"
        >
          <span className="grid h-9 w-9 place-items-center rounded-[11px] bg-paper">
            <img
              src="/brand/logo.png"
              alt=""
              width={26}
              height={23}
              className="h-[23px] w-[26px] object-contain"
            />
          </span>
          <span className="font-display text-[20px] font-bold tracking-[-0.03em]">
            websachat
          </span>
        </a>

        <nav className="hidden items-center gap-1 lg:flex" aria-label="Site menüsü">
          {NAV.map((l) => (
            <a
              key={l.href}
              href={l.href}
              aria-current={active === l.href ? "page" : undefined}
              className={`rounded-full px-4 py-2 text-[14px] font-medium transition-colors ${
                active === l.href
                  ? "bg-paper/10 text-paper ring-1 ring-paper/10"
                  : "text-mist hover:text-paper"
              }`}
            >
              {t(l)}
            </a>
          ))}
          <a
            href={english ? "/" : "/en/"}
            hrefLang={english ? "tr" : "en"}
            onClick={() => setLanguagePreference(english ? "tr" : "en")}
            className="rounded-full px-3 py-2 font-mono text-[11px] tracking-[0.12em] text-mist uppercase transition-colors hover:text-paper"
          >
            {english ? "TR" : "EN"}
          </a>
        </nav>

        <div className="hidden items-center gap-2 lg:flex">
          <a
            href="websachat://app/login"
            className="rounded-full px-4 py-2 text-[14px] font-semibold text-paper/85 transition-colors hover:text-paper"
          >
            {english ? "Sign in" : "Giriş yap"}
          </a>
          <a
            href="websachat://app/register"
            className="inline-flex h-10 items-center gap-1.5 rounded-full bg-paper px-5 text-[14px] font-bold text-ink transition-[transform,background-color] duration-200 hover:-translate-y-0.5 hover:bg-white"
          >
            {english ? "Join" : "Katıl"}
            <ArrowUpRight size={15} />
          </a>
        </div>

        <button
          type="button"
          onClick={() => setOpen((v) => !v)}
          className="grid h-10 w-10 place-items-center rounded-full border border-paper/15 bg-paper/5 text-paper lg:hidden"
          aria-expanded={open}
          aria-controls="site-menu"
          aria-label={open ? "Menüyü kapat" : "Menüyü aç"}
        >
          {open ? <X size={18} /> : <Menu size={18} />}
        </button>
      </div>

      {open && (
        <div
          id="site-menu"
          className="border-t border-paper/10 bg-ink px-5 pt-4 pb-8 lg:hidden"
        >
          <nav className="flex flex-col" aria-label="Mobil site menüsü">
            {NAV.map((l) => (
              <a
                key={l.href}
                href={l.href}
                className="flex items-center justify-between border-b border-paper/10 py-3.5 font-display text-[22px] font-semibold text-paper"
              >
                {t(l)}
                <ArrowUpRight size={18} className="text-cyan" />
              </a>
            ))}
            <a
              href={english ? "/" : "/en/"}
              className="flex items-center justify-between border-b border-paper/10 py-3.5 font-display text-[22px] font-semibold text-paper"
            >
              {english ? "Türkçe" : "English"}
              <ArrowUpRight size={18} className="text-cyan" />
            </a>
          </nav>
          <a
            href="websachat://app/register"
            className="btn btn-primary mt-6 w-full"
          >
            {english ? "Join" : "Katıl"}
            <ArrowUpRight size={18} />
          </a>
        </div>
      )}
    </header>
  );
}
