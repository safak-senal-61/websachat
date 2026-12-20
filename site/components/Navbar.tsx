"use client";

import { useEffect, useState } from "react";
import { AnimatePresence, motion, useReducedMotion } from "motion/react";
import { ArrowUpRight, Menu, X } from "lucide-react";
import { lockScroll, scrollToTarget } from "../lib/lenis";

const LINKS = [
  { label: "Keşfet", href: "#kesfet", id: "kesfet" },
  { label: "Özellikler", href: "#ozellikler", id: "ozellikler" },
  { label: "Mesajlaşma", href: "#mesajlasma", id: "mesajlasma" },
  { label: "Oyunlar", href: "#oyunlar", id: "oyunlar" },
  { label: "Hakkında", href: "#hakkinda", id: "hakkinda" },
];

export default function Navbar() {
  const [scrolled, setScrolled] = useState(false);
  const [active, setActive] = useState<string>("");
  const [open, setOpen] = useState(false);
  const reduce = useReducedMotion();

  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 24);
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);

  useEffect(() => {
    const sections = Array.from(
      document.querySelectorAll<HTMLElement>("main section[id]"),
    );
    if (!sections.length) return;
    const io = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          if (entry.isIntersecting) setActive(entry.target.id);
        }
      },
      { rootMargin: "-42% 0px -52% 0px", threshold: 0 },
    );
    sections.forEach((s) => io.observe(s));
    return () => io.disconnect();
  }, []);

  useEffect(() => {
    lockScroll(open);
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === "Escape") setOpen(false);
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [open]);

  const go = (e: React.MouseEvent<HTMLAnchorElement>, href: string) => {
    e.preventDefault();
    setOpen(false);
    if (href === "#top") {
      scrollToTarget("#top");
      return;
    }
    // Let Lenis resume before scrolling.
    window.setTimeout(() => scrollToTarget(href), 0);
  };

  return (
    <>
      <header
        className={`fixed inset-x-0 top-0 z-50 transition-[background-color,border-color,backdrop-filter] duration-500 ${
          scrolled || open
            ? "border-b border-paper/10 bg-ink/80 backdrop-blur-xl"
            : "border-b border-transparent bg-transparent"
        }`}
      >
        <div className="wrap-x flex h-[68px] items-center justify-between gap-6 lg:h-[76px]">
          <a
            href="#top"
            onClick={(e) => go(e, "#top")}
            className="group flex items-center gap-2.5"
            aria-label="Websachat ana sayfa"
          >
            <span className="grid h-9 w-9 place-items-center rounded-[11px] bg-paper shadow-[0_8px_22px_rgba(0,0,0,0.4)] transition-transform duration-300 group-hover:-rotate-3">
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

          <nav
            className="hidden items-center gap-1 lg:flex"
            aria-label="Ana menü"
          >
            {LINKS.map((l) => (
              <a
                key={l.href}
                href={l.href}
                onClick={(e) => go(e, l.href)}
                aria-current={active === l.id ? "true" : undefined}
                className={`relative rounded-full px-4 py-2 text-[14px] font-medium transition-colors duration-200 ${
                  active === l.id ? "text-paper" : "text-mist hover:text-paper"
                }`}
              >
                {active === l.id && (
                  <motion.span
                    layoutId="nav-pill"
                    className="absolute inset-0 -z-10 rounded-full bg-paper/10 ring-1 ring-paper/10"
                    transition={{ type: "spring", stiffness: 420, damping: 34 }}
                  />
                )}
                {l.label}
              </a>
            ))}
          </nav>

          <div className="hidden items-center gap-2 lg:flex">
            <a
              href="websachat://app/login"
              className="rounded-full px-4 py-2 text-[14px] font-semibold text-paper/85 transition-colors hover:text-paper"
            >
              Giriş yap
            </a>
            <a
              href="websachat://app/register"
              className="inline-flex h-10 items-center gap-1.5 rounded-full bg-paper px-5 text-[14px] font-bold text-ink transition-[transform,background-color] duration-200 hover:-translate-y-0.5 hover:bg-white"
            >
              Katıl
              <ArrowUpRight size={15} />
            </a>
          </div>

          <button
            type="button"
            onClick={() => setOpen((v) => !v)}
            className="grid h-10 w-10 place-items-center rounded-full border border-paper/15 bg-paper/5 text-paper lg:hidden"
            aria-expanded={open}
            aria-controls="mobile-menu"
            aria-label={open ? "Menüyü kapat" : "Menüyü aç"}
          >
            {open ? <X size={18} /> : <Menu size={18} />}
          </button>
        </div>
      </header>

      {/* Sibling of <header>: backdrop-filter on the header would otherwise become
          the containing block for this fixed panel. */}
      <AnimatePresence>
        {open && (
          <motion.div
            id="mobile-menu"
            initial={reduce ? false : { opacity: 0, y: -12 }}
            animate={{ opacity: 1, y: 0 }}
            exit={reduce ? undefined : { opacity: 0, y: -12 }}
            transition={{ duration: 0.3, ease: [0.16, 1, 0.3, 1] }}
            className="fixed inset-x-0 top-[68px] bottom-0 z-40 overflow-y-auto border-t border-paper/10 bg-ink/96 px-5 pt-6 pb-10 backdrop-blur-2xl lg:hidden"
          >
            <nav className="flex flex-col" aria-label="Mobil menü">
              {LINKS.map((l, i) => (
                <motion.a
                  key={l.href}
                  href={l.href}
                  onClick={(e) => go(e, l.href)}
                  initial={reduce ? false : { opacity: 0, x: -14 }}
                  animate={{ opacity: 1, x: 0 }}
                  transition={{
                    delay: 0.04 * i + 0.05,
                    duration: 0.35,
                    ease: [0.16, 1, 0.3, 1],
                  }}
                  className="flex items-center justify-between border-b border-paper/10 py-4 font-display text-[28px] font-semibold tracking-[-0.02em] text-paper"
                >
                  {l.label}
                  <ArrowUpRight size={20} className="text-cyan" />
                </motion.a>
              ))}
            </nav>
            <div className="mt-8 grid gap-3">
              <a
                href="websachat://app/register"
                className="btn btn-primary w-full"
              >
                Katıl
                <ArrowUpRight size={18} />
              </a>
              <a href="websachat://app/login" className="btn btn-ghost w-full">
                Giriş yap
              </a>
            </div>
            <p className="mt-8 font-mono text-[11px] tracking-[0.16em] text-mist uppercase">
              Connect. Chat. Have Fun.
            </p>
          </motion.div>
        )}
      </AnimatePresence>
    </>
  );
}
