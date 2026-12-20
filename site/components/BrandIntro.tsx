"use client";

import { useGsapScope } from "../hooks/useGsapScope";
import { ArrowDownRight } from "lucide-react";

const STATEMENT: { text: string; accent?: boolean }[] = [
  { text: "Bir" },
  { text: "mesajdan" },
  { text: "fazlası.", accent: true },
  { text: "Tanış," },
  { text: "konuş," },
  { text: "oyna" },
  { text: "ve" },
  { text: "ait" },
  { text: "olduğun" },
  { text: "topluluğu", accent: true },
  { text: "bul." },
];

export default function BrandIntro() {
  const root = useGsapScope<HTMLElement>(({ gsap, mm, root }) => {
    mm.add("(prefers-reduced-motion: no-preference)", () => {
      gsap.fromTo(
        "[data-tw]",
        { color: "rgba(243,241,234,0.42)" },
        {
          color: (i: number, el: HTMLElement) =>
            el.dataset.accent === "true"
              ? "rgb(31,211,242)"
              : "rgb(243,241,234)",
          ease: "none",
          stagger: 0.5,
          scrollTrigger: {
            trigger: root,
            start: "top 68%",
            end: "bottom 82%",
            scrub: 0.5,
          },
        },
      );
    });
    mm.add("(prefers-reduced-motion: reduce)", () => {
      gsap.set('[data-tw][data-accent="true"]', { color: "rgb(31,211,242)" });
      gsap.set('[data-tw][data-accent="false"]', { color: "rgb(243,241,234)" });
    });
  });

  return (
    <section
      ref={root}
      id="hakkinda"
      className="relative overflow-hidden bg-ink py-24 lg:py-36"
      aria-labelledby="hakkinda-title"
    >
      <div
        className="beam top-[10%] right-[-140px] h-[420px] w-[420px] bg-sky/15"
        aria-hidden="true"
      />

      <div className="wrap-x relative">
        <div className="flex flex-col gap-2 sm:flex-row sm:items-center sm:justify-between sm:gap-6">
          <span className="kicker whitespace-nowrap text-cyan">
            02 — Hakkında
          </span>
          <span className="font-mono text-[10.5px] tracking-[0.18em] text-mist uppercase">
            More Than Just a Message.
          </span>
        </div>

        <h2 id="hakkinda-title" className="sr-only">
          Bir mesajdan fazlası.
        </h2>

        <p
          aria-hidden="true"
          className="mt-10 max-w-[1120px] font-display text-[clamp(2.05rem,5.6vw,5.2rem)] leading-[1.03] font-semibold tracking-[-0.035em]"
        >
          {STATEMENT.map((w, i) => (
            <span
              key={i}
              data-tw
              data-accent={w.accent ? "true" : "false"}
              className={w.accent ? "text-cyan" : "text-paper"}
            >
              {w.text}
              {i < STATEMENT.length - 1 ? " " : ""}
            </span>
          ))}
        </p>

        <div className="mt-14 grid gap-8 border-t border-paper/10 pt-8 lg:grid-cols-[1fr_auto] lg:items-end">
          <p className="lead max-w-[34rem] text-mist">
            Websachat; sosyal keşif, mesajlaşma, sesli odalar, görüntülü sohbet
            ve parti oyunlarını tek bir akıcı deneyimde birleştirir. Bir
            uygulamada tanış, konuş, oyna ve topluluğuna katıl.
          </p>
          <a
            href="#kesfet"
            className="group inline-flex items-center gap-3 self-start font-mono text-[11px] tracking-[0.16em] text-paper/80 uppercase transition-colors hover:text-cyan lg:self-end"
          >
            Keşfetmeye başla
            <span className="grid h-9 w-9 place-items-center rounded-full border border-paper/20 transition-[transform,border-color] duration-300 group-hover:translate-x-1 group-hover:border-cyan">
              <ArrowDownRight size={16} />
            </span>
          </a>
        </div>
      </div>
    </section>
  );
}
