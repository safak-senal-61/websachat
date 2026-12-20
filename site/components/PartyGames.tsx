"use client";

import { useGsapScope } from "../hooks/useGsapScope";
import { Check, Eye, Timer, Trophy } from "lucide-react";

const WHEEL =
  "conic-gradient(from 0deg, #1fd3f2 0deg 90deg, #0e2036 90deg 180deg, #2a8cff 180deg 270deg, #0e2036 270deg 360deg)";

export default function PartyGames() {
  const root = useGsapScope<HTMLElement>(({ gsap, mm }) => {
    mm.add("(prefers-reduced-motion: no-preference)", () => {
      gsap.to("[data-wheel]", {
        rotate: 720,
        ease: "none",
        scrollTrigger: {
          trigger: "[data-games-grid]",
          start: "top bottom",
          end: "bottom top",
          scrub: 0.5,
        },
      });
      gsap.fromTo(
        "[data-game]",
        { y: 90, rotate: (i: number) => [-3, 2.5, -2][i] ?? 0, opacity: 0 },
        {
          y: 0,
          rotate: 0,
          opacity: 1,
          ease: "none",
          stagger: 0.1,
          scrollTrigger: {
            trigger: "[data-games-grid]",
            start: "top 90%",
            end: "top 42%",
            scrub: 0.6,
          },
        },
      );
    });
  });

  return (
    <section
      ref={root}
      id="oyunlar"
      className="sec bg-paper text-ink"
      aria-labelledby="oyunlar-title"
    >
      <div className="wrap-x">
        <header className="flex flex-col gap-7 lg:flex-row lg:items-end lg:justify-between">
          <div>
            <span className="kicker text-deep">07 — Parti oyunları</span>
            <span className="mt-3 block font-mono text-[10.5px] tracking-[0.18em] text-slate-ink uppercase">
              Let the Fun Begin.
            </span>
            <h2 id="oyunlar-title" className="h2 mt-4">
              Eğlence başlasın.
            </h2>
          </div>
          <p className="lead max-w-[28rem] text-slate-ink lg:pb-1">
            Odada arkadaşlarınla oyna: Kim Casus?, Doğruluk mu Cesaret mi ve
            Hızlı Bilgi Yarışması. Tepkilerle odayı hareketlendir.
          </p>
        </header>

        <div
          data-games-grid
          className="mt-12 grid gap-5 lg:mt-16 lg:grid-cols-3"
        >
          {/* Kim Casus? */}
          <article
            data-game
            className="group flex flex-col overflow-hidden rounded-[28px] bg-ink p-6 text-paper transition-transform duration-500 ease-[cubic-bezier(0.16,1,0.3,1)] hover:-translate-y-2 sm:p-7"
          >
            <div className="flex items-center justify-between">
              <span className="grid h-11 w-11 place-items-center rounded-2xl border border-paper/12 bg-paper/5 text-cyan">
                <Eye size={20} />
              </span>
              <span className="font-mono text-[10px] tracking-[0.16em] text-paper/65 uppercase">
                Oyun 01
              </span>
            </div>

            <div className="relative mt-7 h-[170px] rounded-[22px] border border-paper/10 bg-navy-2 p-4">
              <div className="absolute top-4 left-4 -rotate-3 rounded-2xl border border-cyan/40 bg-cyan/12 px-4 py-3">
                <span className="block font-mono text-[9px] tracking-[0.16em] text-cyan/80 uppercase">
                  Herkes
                </span>
                <b className="font-display text-[21px] font-semibold">Kahve</b>
              </div>
              <div className="absolute right-4 bottom-4 rotate-3 rounded-2xl border border-lime/40 bg-lime/10 px-4 py-3">
                <span className="block font-mono text-[9px] tracking-[0.16em] text-lime/80 uppercase">
                  Casus
                </span>
                <b className="font-display text-[21px] font-semibold">Çay</b>
              </div>
              <span className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 rounded-full border border-paper/12 bg-ink/85 px-3 py-1 font-mono text-[9.5px] tracking-[0.14em] text-paper/60 uppercase">
                Kim farklı?
              </span>
            </div>

            <h3 className="mt-6 font-display text-[25px] leading-tight font-semibold tracking-[-0.025em]">
              Kim Casus?
            </h3>
            <p className="mt-2 text-[14.5px] leading-relaxed text-mist">
              Herkese aynı kelime gider, casusa farklı kelime! Sesli tartışıp
              casusu bul.
            </p>
          </article>

          {/* Doğruluk mu Cesaret mi */}
          <article
            data-game
            className="group flex flex-col overflow-hidden rounded-[28px] border border-ink/10 bg-[#fbfaf6] p-6 text-ink transition-transform duration-500 ease-[cubic-bezier(0.16,1,0.3,1)] hover:-translate-y-2 sm:p-7"
          >
            <div className="flex items-center justify-between">
              <span className="grid h-11 w-11 place-items-center rounded-2xl bg-ink/6 text-deep">
                <Trophy size={20} />
              </span>
              <span className="font-mono text-[10px] tracking-[0.16em] text-slate-ink uppercase">
                Oyun 02
              </span>
            </div>

            <div className="relative mt-7 flex h-[170px] items-center gap-4 rounded-[22px] border border-ink/10 bg-paper-2/60 p-4">
              <div className="relative h-[118px] w-[118px] shrink-0">
                <span
                  data-wheel
                  className="block h-full w-full rounded-full border-[5px] border-white shadow-[0_14px_30px_-10px_rgba(6,14,24,0.4)] will-change-transform"
                  style={{ background: WHEEL }}
                />
                <span className="absolute top-1/2 left-1/2 grid h-9 w-9 -translate-x-1/2 -translate-y-1/2 place-items-center rounded-full bg-ink text-[10px] font-bold text-paper">
                  ÇEVİR
                </span>
                <span
                  className="absolute -top-1 left-1/2 -translate-x-1/2 text-[14px] text-ink"
                  aria-hidden="true"
                >
                  ▼
                </span>
              </div>
              <div className="min-w-0 rounded-2xl rounded-bl-md border border-ink/10 bg-white p-3 shadow-[0_12px_30px_-14px_rgba(6,14,24,0.3)]">
                <span className="block font-mono text-[9px] tracking-[0.16em] text-deep uppercase">
                  Cesaret
                </span>
                <p className="mt-1.5 text-[12.5px] leading-snug font-semibold">
                  3 saniye boyunca spiker gibi odayı sun!
                </p>
              </div>
            </div>

            <h3 className="mt-6 font-display text-[25px] leading-tight font-semibold tracking-[-0.025em]">
              Doğruluk mu Cesaret mi
            </h3>
            <p className="mt-2 text-[14.5px] leading-relaxed text-slate-ink">
              Çarkı çevir, seçilen oyuncuya soru veya görev gelsin.
            </p>
          </article>

          {/* Hızlı Bilgi Yarışması */}
          <article
            data-game
            className="group flex flex-col overflow-hidden rounded-[28px] bg-deep p-6 text-paper transition-transform duration-500 ease-[cubic-bezier(0.16,1,0.3,1)] hover:-translate-y-2 sm:p-7"
          >
            <div className="flex items-center justify-between">
              <span className="grid h-11 w-11 place-items-center rounded-2xl border border-paper/15 bg-paper/10 text-lime">
                <Timer size={20} />
              </span>
              <span className="font-mono text-[10px] tracking-[0.16em] text-paper/65 uppercase">
                Oyun 03
              </span>
            </div>

            <div className="mt-7 flex h-[170px] flex-col justify-center gap-2 rounded-[22px] border border-paper/12 bg-[#081221]/70 p-4">
              <div className="flex items-center justify-between">
                <span className="text-[11px] font-semibold text-paper/55">
                  Soru 3 / 10
                </span>
                <span className="flex items-center gap-1.5 rounded-full bg-cyan/15 px-2.5 py-1 text-[11px] font-bold text-cyan">
                  <Timer size={12} /> 10 sn
                </span>
              </div>
              <p className="text-[13.5px] leading-snug font-semibold">
                Türkiye&apos;nin başkenti neresidir?
              </p>
              <div className="grid grid-cols-2 gap-1.5">
                <span className="flex items-center justify-between rounded-xl border border-lime/50 bg-lime/15 px-2.5 py-1.5 text-[11.5px] font-semibold text-lime">
                  Ankara <Check size={12} />
                </span>
                <span className="rounded-xl border border-paper/10 bg-paper/5 px-2.5 py-1.5 text-[11.5px] font-semibold text-paper/65">
                  İstanbul
                </span>
                <span className="rounded-xl border border-paper/10 bg-paper/5 px-2.5 py-1.5 text-[11.5px] font-semibold text-paper/65">
                  İzmir
                </span>
                <span className="rounded-xl border border-paper/10 bg-paper/5 px-2.5 py-1.5 text-[11.5px] font-semibold text-paper/65">
                  Bursa
                </span>
              </div>
            </div>

            <h3 className="mt-6 font-display text-[25px] leading-tight font-semibold tracking-[-0.025em]">
              Hızlı Bilgi Yarışması
            </h3>
            <p className="mt-2 text-[14.5px] leading-relaxed text-paper/80">
              10 saniyede doğru cevabı seç, puanları topla.
            </p>
          </article>
        </div>

        <p className="mt-8 font-mono text-[10.5px] tracking-[0.16em] text-slate-ink uppercase">
          Oda içinden başlat · Arkadaşlarınla oyna · Tepkilerle eşlik et
        </p>
      </div>
    </section>
  );
}
