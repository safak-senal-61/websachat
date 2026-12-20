"use client";

import type { ReactNode } from "react";
import { useGsapScope } from "../hooks/useGsapScope";
import PhoneFrame from "./mockups/PhoneFrame";
import DiscoverScreen from "./mockups/DiscoverScreen";
import ChatScreen from "./mockups/ChatScreen";
import VoiceScreen from "./mockups/VoiceScreen";
import VideoScreen from "./mockups/VideoScreen";
import GameScreen from "./mockups/GameScreen";
import { Compass, Gamepad2, MessageCircle, Mic, Video } from "lucide-react";

const SCENES: {
  id: string;
  n: string;
  title: string;
  text: string;
  icon: ReactNode;
  screen: ReactNode;
}[] = [
  {
    id: "kesfet",
    n: "01",
    title: "Sosyal keşif",
    text: "Odaları, canlı yayınları ve yeni insanları kategorilere göre gez. İlgi alanlarına göre öneriler gör.",
    icon: <Compass size={26} className="text-cyan" />,
    screen: <DiscoverScreen />,
  },
  {
    id: "mesaj",
    n: "02",
    title: "Mesajlaşma",
    text: "Metin, sesli mesaj, fotoğraf ve alıntılı yanıtlar. Sohbetler mobile özel arayüzde.",
    icon: <MessageCircle size={26} className="text-cyan" />,
    screen: <ChatScreen />,
  },
  {
    id: "sesli",
    n: "03",
    title: "Sesli odalar",
    text: "Oda aç, sahneye çık veya dinleyici olarak katıl. Tepkiler ve parti oyunlarıyla eşlik et.",
    icon: <Mic size={26} className="text-cyan" />,
    screen: <VoiceScreen />,
  },
  {
    id: "video",
    n: "04",
    title: "Görüntülü",
    text: "Görüntülü arama, canlı yayın ve yeni insanlarla görüntülü eşleşme.",
    icon: <Video size={26} className="text-cyan" />,
    screen: <VideoScreen />,
  },
  {
    id: "oyun",
    n: "05",
    title: "Parti oyunları",
    text: "Kim Casus?, Doğruluk mu Cesaret mi ve Hızlı Bilgi Yarışması odanda hazır.",
    icon: <Gamepad2 size={26} className="text-cyan" />,
    screen: <GameScreen />,
  },
];

export default function AllInOne() {
  const root = useGsapScope<HTMLElement>(({ gsap, mm, root }) => {
    mm.add(
      "(min-width: 1024px) and (prefers-reduced-motion: no-preference)",
      () => {
        const stage = root.querySelector<HTMLElement>("[data-aio-stage]");
        if (!stage) return;

        const layers = gsap.utils.toArray<HTMLElement>("[data-layer]");
        const steps = gsap.utils.toArray<HTMLElement>("[data-step]");
        const bar = root.querySelector<HTMLElement>("[data-aio-bar]");
        let current = 0;

        gsap.set(layers.slice(1), { autoAlpha: 0, yPercent: 6 });
        gsap.set(bar, { scaleY: 0.04 });

        const tl = gsap.timeline({
          defaults: { ease: "power2.inOut" },
          scrollTrigger: {
            trigger: stage,
            start: "top top",
            end: "+=330%",
            pin: true,
            scrub: 0.6,
            anticipatePin: 1,
            onUpdate: (self) => {
              const idx = Math.min(
                SCENES.length - 1,
                Math.floor(self.progress * SCENES.length),
              );
              if (idx !== current) {
                current = idx;
                steps.forEach((s, i) =>
                  s.classList.toggle("is-active", i === idx),
                );
              }
              if (bar) gsap.set(bar, { scaleY: Math.max(0.04, self.progress) });
            },
          },
        });

        for (let i = 1; i < layers.length; i++) {
          tl.to(
            layers[i - 1],
            { autoAlpha: 0, yPercent: -6, duration: 0.5 },
            i - 0.55,
          ).to(
            layers[i],
            { autoAlpha: 1, yPercent: 0, duration: 0.5 },
            i - 0.25,
          );
        }

        return () => {
          steps.forEach((s, i) => s.classList.toggle("is-active", i === 0));
          gsap.set(layers.slice(1), { clearProps: "all" });
          if (bar) gsap.set(bar, { clearProps: "transform" });
        };
      },
    );

    mm.add(
      "(max-width: 1023px) and (prefers-reduced-motion: no-preference)",
      () => {
        gsap.from("[data-aio-card]", {
          y: 34,
          opacity: 0,
          duration: 0.75,
          ease: "power3.out",
          stagger: 0.1,
          scrollTrigger: {
            trigger: "[data-aio-mobile]",
            start: "top 82%",
            once: true,
          },
        });
      },
    );
  });

  return (
    <section
      ref={root}
      id="ozellikler"
      className="relative overflow-hidden bg-ink"
      aria-labelledby="ozellikler-title"
    >
      <div
        className="beam top-[6%] right-[-160px] h-[520px] w-[520px] bg-sky/18"
        aria-hidden="true"
      />

      <div className="wrap-x relative pt-24 lg:pt-32">
        <div className="flex flex-col gap-7 lg:flex-row lg:items-end lg:justify-between">
          <div>
            <span className="kicker text-cyan">08 — Hepsi bir arada</span>
            <span className="mt-3 block font-mono text-[10.5px] tracking-[0.18em] text-mist uppercase">
              Everything You Need. One Social Experience.
            </span>
            <h2 id="ozellikler-title" className="h2 mt-4 max-w-[16ch]">
              İhtiyacın olan her şey. Tek sosyal deneyim.
            </h2>
          </div>
          <p className="lead max-w-[27rem] text-mist lg:pb-1">
            Kaydırdıkça telefonun ekranı bir deneyimden diğerine geçer: keşif,
            mesaj, sesli oda, görüntü ve oyun.
          </p>
        </div>
      </div>

      {/* Desktop: pinned scroll scene */}
      <div
        data-aio-stage
        className="relative hidden min-h-screen items-center pt-[96px] pb-10 lg:flex"
      >
        <div className="wrap-x grid w-full items-center gap-16 lg:grid-cols-[1fr_auto]">
          <div className="relative pl-9">
            <div className="absolute top-0 bottom-0 left-0 w-px bg-paper/12">
              <span
                data-aio-bar
                className="block h-full w-full origin-top scale-y-[0.04] bg-linear-to-b from-cyan to-sky"
              />
            </div>
            <ol className="grid gap-8">
              {SCENES.map((s, i) => (
                <li
                  key={s.id}
                  data-step
                  className={`aio-step ${i === 0 ? "is-active" : ""}`}
                >
                  <span className="font-mono text-[11px] tracking-[0.18em] text-cyan">
                    {s.n}
                  </span>
                  <h3 className="mt-2 flex items-center gap-3 font-display text-[clamp(1.7rem,3vw,2.7rem)] leading-none font-semibold tracking-[-0.03em]">
                    {s.icon}
                    {s.title}
                  </h3>
                  <p className="mt-2.5 max-w-[31rem] text-[15px] leading-relaxed text-mist">
                    {s.text}
                  </p>
                </li>
              ))}
            </ol>
          </div>

          <div className="relative mr-8">
            <div
              className="absolute top-1/2 left-1/2 h-[520px] w-[520px] -translate-x-1/2 -translate-y-1/2 rounded-full bg-[radial-gradient(circle,rgba(31,211,242,0.22),transparent_68%)] blur-2xl"
              aria-hidden="true"
            />
            <PhoneFrame className="relative mx-auto">
              {SCENES.map((s, i) => (
                <div
                  key={s.id}
                  data-layer
                  className="absolute inset-0 flex flex-col bg-[#0a1322]"
                  style={{ visibility: i === 0 ? "visible" : "hidden" }}
                >
                  {s.screen}
                </div>
              ))}
            </PhoneFrame>
          </div>
        </div>
      </div>

      {/* Mobile: stacked cards */}
      <div
        data-aio-mobile
        className="wrap-x relative grid gap-4 pt-10 pb-24 lg:hidden"
      >
        {SCENES.map((s) => (
          <article
            key={s.id}
            data-aio-card
            className="flex items-start gap-4 rounded-[24px] border border-paper/10 bg-paper/[0.04] p-5"
          >
            <span className="grid h-12 w-12 shrink-0 place-items-center rounded-2xl border border-paper/12 bg-paper/5">
              {s.icon}
            </span>
            <div>
              <span className="font-mono text-[10.5px] tracking-[0.18em] text-cyan">
                {s.n}
              </span>
              <h3 className="font-display text-[22px] leading-tight font-semibold tracking-[-0.025em]">
                {s.title}
              </h3>
              <p className="mt-1.5 text-[14px] leading-relaxed text-mist">
                {s.text}
              </p>
            </div>
          </article>
        ))}
      </div>
    </section>
  );
}
