"use client";

import { useGsapScope } from "../hooks/useGsapScope";

const WORDS = [
  "Sesli odalar",
  "Mesajlaşma",
  "Parti oyunları",
  "Görüntülü sohbet",
  "Yeni insanlar",
];

function Track({ ariaHidden }: { ariaHidden?: boolean }) {
  return (
    <div
      className="flex shrink-0 items-center gap-8 pr-8 font-display text-[clamp(2rem,6vw,4.5rem)] font-semibold tracking-[-0.03em] uppercase whitespace-nowrap sm:gap-12 sm:pr-12"
      aria-hidden={ariaHidden || undefined}
    >
      {WORDS.map((word, i) => (
        <span key={`${word}-${i}`} className="flex items-center gap-8 sm:gap-12">
          <span
            className={
              i % 2 === 0
                ? "text-paper"
                : "text-transparent [-webkit-text-stroke:1px_rgba(243,241,234,0.34)]"
            }
          >
            {word}
          </span>
          <span className="text-[0.55em] text-cyan" aria-hidden="true">
            ✦
          </span>
        </span>
      ))}
    </div>
  );
}

/**
 * Scroll-scrubbed word band. The strip slides as the section passes the
 * viewport, which keeps the motion tied to the reader's own scrolling.
 */
export default function Marquee() {
  const root = useGsapScope<HTMLDivElement>(({ gsap, mm, root }) => {
    mm.add("(prefers-reduced-motion: no-preference)", () => {
      gsap.fromTo(
        "[data-marquee]",
        { xPercent: 0 },
        {
          xPercent: -50,
          ease: "none",
          scrollTrigger: {
            trigger: root,
            start: "top bottom",
            end: "bottom top",
            scrub: 0.4,
          },
        },
      );
    });
  });

  return (
    <section
      aria-label="Websachat özellikleri"
      className="relative overflow-hidden border-y border-paper/10 bg-ink py-8 sm:py-10"
    >
      <div
        ref={root}
        className="flex w-max will-change-transform"
        data-marquee
      >
        <Track />
        <Track ariaHidden />
      </div>
      <p className="sr-only">
        Websachat; sesli odalar, mesajlaşma, parti oyunları, görüntülü sohbet ve
        yeni insanlarla tanışmayı aynı uygulamada sunar.
      </p>
    </section>
  );
}
