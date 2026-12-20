"use client";

import { useGsapScope } from "../hooks/useGsapScope";
import { Avatar } from "./mockups/PhoneFrame";
import {
  Mic,
  MicOff,
  MonitorPlay,
  PhoneOff,
  Radio,
  Shuffle,
  SwitchCamera,
  Video,
} from "lucide-react";

const MODES = [
  {
    icon: <Video size={18} />,
    title: "Görüntülü arama",
    text: "Arkadaşlarınla yüz yüze konuş; mikrofon ve kameranı istediğin an aç veya kapat.",
  },
  {
    icon: <Radio size={18} />,
    title: "Canlı yayın",
    text: "Kameranı veya mikrofonunu aç, yayın başlat. İzleyiciler yayına mesaj yazsın.",
  },
  {
    icon: <Shuffle size={18} />,
    title: "Görüntülü eşleşme",
    text: "Kaydır, yeni insanlarla canlı görüntülü sohbet et.",
  },
];

export default function VideoChat() {
  const root = useGsapScope<HTMLElement>(({ gsap, mm }) => {
    mm.add(
      "(min-width: 1024px) and (prefers-reduced-motion: no-preference)",
      () => {
        gsap.set("[data-vc-frame]", { scale: 0.88 });
        gsap.set("[data-vc-side]", { opacity: 0, x: 44 });
        gsap.set("[data-vc-tile]", { opacity: 0, y: 26, scale: 0.9 });
        gsap.set("[data-vc-controls]", { opacity: 0, y: 24 });

        const tl = gsap.timeline({
          defaults: { ease: "power2.out" },
          scrollTrigger: {
            trigger: "[data-vc-stage]",
            start: "top 12%",
            end: "+=115%",
            pin: true,
            scrub: 0.7,
            anticipatePin: 1,
          },
        });
        tl.to("[data-vc-frame]", { scale: 1, duration: 1 }, 0)
          .to("[data-vc-side]", { opacity: 1, x: 0, duration: 0.8 }, 0.25)
          .to(
            "[data-vc-tile]",
            { opacity: 1, y: 0, scale: 1, stagger: 0.16, duration: 0.5 },
            0.35,
          )
          .to("[data-vc-controls]", { opacity: 1, y: 0, duration: 0.5 }, 0.5);
      },
    );

    mm.add(
      "(max-width: 1023px) and (prefers-reduced-motion: no-preference)",
      () => {
        gsap.from("[data-vc-frame]", {
          y: 44,
          opacity: 0,
          duration: 0.9,
          ease: "power3.out",
          scrollTrigger: {
            trigger: "[data-vc-stage]",
            start: "top 86%",
            once: true,
          },
        });
        gsap.from("[data-vc-tile]", {
          opacity: 0,
          y: 20,
          duration: 0.5,
          stagger: 0.1,
          delay: 0.25,
          scrollTrigger: {
            trigger: "[data-vc-stage]",
            start: "top 78%",
            once: true,
          },
        });
      },
    );

    mm.add("(prefers-reduced-motion: no-preference)", () => {
      gsap.from("[data-vc-mode]", {
        y: 30,
        opacity: 0,
        duration: 0.7,
        ease: "power3.out",
        stagger: 0.1,
        scrollTrigger: {
          trigger: "[data-vc-modes]",
          start: "top 88%",
          once: true,
        },
      });
    });
  });

  return (
    <section
      ref={root}
      id="goruntulu"
      className="relative overflow-hidden bg-ink pt-24 pb-24 lg:pt-32 lg:pb-28"
      aria-labelledby="goruntulu-title"
    >
      <div
        className="beam top-[10%] left-[4%] h-[460px] w-[460px] bg-sky/16"
        aria-hidden="true"
      />

      <div className="wrap-x relative">
        <header className="flex flex-col gap-6 lg:flex-row lg:items-end lg:justify-between">
          <div>
            <span className="kicker text-cyan">06 — Görüntülü</span>
            <span className="mt-3 block font-mono text-[10.5px] tracking-[0.18em] text-mist uppercase">
              Bring People Closer.
            </span>
            <h2 id="goruntulu-title" className="h2 mt-4">
              İnsanları yakınlaştır.
            </h2>
          </div>
          <p className="lead max-w-[29rem] text-mist lg:pb-1">
            Görüntülü aramalar, canlı video yayınları ve tek dokunuşla yeni
            insanlarla görüntülü eşleşme. Hepsi aynı uygulamada.
          </p>
        </header>

        <div data-vc-stage className="relative mt-12 lg:mt-14">
          <div
            data-vc-frame
            className="relative mx-auto w-full max-w-[1060px] rounded-[32px] border border-paper/12 bg-[#081221]/90 p-2 shadow-[0_60px_130px_-50px_rgba(0,0,0,0.85)] backdrop-blur-xl sm:p-2.5"
          >
            <div className="grid gap-2.5 lg:grid-cols-[1fr_290px]">
              {/* Main call view */}
              <div className="relative aspect-[4/5] overflow-hidden rounded-[24px] border border-paper/8 bg-[radial-gradient(120%_95%_at_22%_0%,#1d4f8b_0%,#0d2340_52%,#081524_100%)] sm:aspect-[16/11] lg:aspect-auto lg:min-h-[540px]">
                <div className="absolute inset-0 grid place-items-center">
                  <div className="flex flex-col items-center gap-3">
                    <Avatar name="Duru" tone="cyan" size={92} ring />
                    <div className="text-center">
                      <b className="block text-[18px] font-semibold">Duru</b>
                      <span className="rounded-full border border-paper/12 bg-black/30 px-3 py-1 text-[11.5px] text-paper/75 backdrop-blur">
                        Görüntülü görüşme
                      </span>
                    </div>
                  </div>
                </div>

                <div className="absolute top-4 left-4 flex items-center gap-2">
                  <span className="pill-live">
                    <i />
                    GÖRÜNTÜLÜ
                  </span>
                </div>

                {/* Peer tiles */}
                <div className="absolute top-4 right-4 flex flex-col gap-2">
                  {[
                    { name: "Emre", tone: "amber" as const, muted: false },
                    { name: "Selin", tone: "pink" as const, muted: true },
                  ].map((p) => (
                    <div
                      key={p.name}
                      data-vc-tile
                      className="flex items-center gap-2 rounded-2xl border border-paper/15 bg-[#122a47]/90 px-2.5 py-2 backdrop-blur sm:pr-3.5"
                    >
                      <Avatar name={p.name} tone={p.tone} size={30} />
                      <div className="hidden leading-tight sm:block">
                        <b className="block text-[12px] font-semibold">
                          {p.name}
                        </b>
                        <span className="text-[10.5px] text-paper/70">
                          {p.muted ? "Sessiz" : "Açık"}
                        </span>
                      </div>
                      <span className={p.muted ? "text-paper/40" : "text-cyan"}>
                        {p.muted ? <MicOff size={13} /> : <Mic size={13} />}
                      </span>
                    </div>
                  ))}
                </div>

                {/* Self preview */}
                <div
                  data-vc-tile
                  className="absolute bottom-24 left-4 flex items-center gap-2 rounded-2xl border border-paper/15 bg-black/45 py-1.5 pr-3.5 pl-1.5 backdrop-blur sm:bottom-5"
                >
                  <Avatar name="Sen" tone="lime" size={28} />
                  <span className="text-[12px] font-semibold">Sen</span>
                </div>

                {/* Call controls */}
                <div
                  data-vc-controls
                  className="absolute inset-x-0 bottom-5 hidden justify-center sm:flex"
                >
                  <div className="flex items-center gap-2.5 rounded-full border border-paper/12 bg-black/45 px-3 py-2 backdrop-blur-md">
                    {[
                      <Mic key="m" size={17} />,
                      <Video key="v" size={17} />,
                      <SwitchCamera key="s" size={17} />,
                    ].map((icon, i) => (
                      <span
                        key={i}
                        className="grid h-10 w-10 place-items-center rounded-full bg-paper/10 text-paper"
                      >
                        {icon}
                      </span>
                    ))}
                    <span className="grid h-10 w-10 place-items-center rounded-full bg-[#ff4d6d] text-white">
                      <PhoneOff size={17} />
                    </span>
                  </div>
                </div>
              </div>

              {/* Side panel */}
              <aside
                data-vc-side
                className="flex flex-col gap-3 rounded-[24px] border border-paper/10 bg-paper/[0.04] p-4"
              >
                <div className="flex items-center justify-between">
                  <b className="text-[13px] font-semibold">Aramadaki kişiler</b>
                  <span className="flex items-center gap-1.5 font-mono text-[10px] tracking-[0.12em] text-cyan uppercase">
                    <MonitorPlay size={12} /> Canlı
                  </span>
                </div>

                <ul className="grid gap-2">
                  {[
                    {
                      name: "Duru",
                      tone: "cyan" as const,
                      label: "Konuşmacı",
                      muted: false,
                    },
                    {
                      name: "Emre",
                      tone: "amber" as const,
                      label: "Katıldı",
                      muted: false,
                    },
                    {
                      name: "Selin",
                      tone: "pink" as const,
                      label: "Sessiz",
                      muted: true,
                    },
                  ].map((p) => (
                    <li
                      key={p.name}
                      className="flex items-center gap-2.5 rounded-2xl border border-paper/8 bg-paper/[0.04] px-2.5 py-2"
                    >
                      <Avatar name={p.name} tone={p.tone} size={30} />
                      <div className="min-w-0 leading-tight">
                        <b className="block truncate text-[12.5px] font-semibold">
                          {p.name}
                        </b>
                        <span className="text-[10.5px] text-paper/70">
                          {p.label}
                        </span>
                      </div>
                      <span
                        className={`ml-auto ${p.muted ? "text-paper/35" : "text-cyan"}`}
                      >
                        {p.muted ? <MicOff size={13} /> : <Mic size={13} />}
                      </span>
                    </li>
                  ))}
                </ul>

                <div className="mt-1 border-t border-paper/10 pt-3">
                  <b className="text-[13px] font-semibold">Canlı sohbet</b>
                  <div className="mt-2.5 flex flex-col gap-2">
                    <div className="max-w-[92%] self-start rounded-2xl rounded-bl-md border border-paper/8 bg-paper/[0.06] px-3 py-2 text-[11.5px] leading-snug">
                      <b className="mr-1.5 text-[10.5px] text-cyan">Emre</b>
                      Bağlantı çok iyi, seni net görüyoruz.
                    </div>
                    <div className="max-w-[92%] self-start rounded-2xl rounded-bl-md border border-paper/8 bg-paper/[0.06] px-3 py-2 text-[11.5px] leading-snug">
                      <b className="mr-1.5 text-[10.5px] text-[#ffb3d1]">
                        Selin
                      </b>
                      Ben de katıldım.
                    </div>
                  </div>
                  <div className="mt-3 flex items-center gap-2 rounded-full border border-paper/10 bg-paper/[0.05] px-3.5 py-2 text-[11.5px] text-paper/40">
                    Mesaj yaz…
                  </div>
                </div>
              </aside>
            </div>
          </div>
        </div>

        {/* Modes */}
        <div
          data-vc-modes
          className="mt-12 grid gap-4 lg:mt-16 lg:grid-cols-3 lg:gap-5"
        >
          {MODES.map((m) => (
            <article
              key={m.title}
              data-vc-mode
              className="rounded-[24px] border border-paper/10 bg-paper/[0.035] p-6 transition-colors duration-300 hover:border-paper/22 hover:bg-paper/[0.06]"
            >
              <span className="grid h-11 w-11 place-items-center rounded-2xl border border-paper/12 bg-paper/5 text-cyan">
                {m.icon}
              </span>
              <h3 className="mt-5 font-display text-[21px] font-semibold tracking-[-0.02em]">
                {m.title}
              </h3>
              <p className="mt-2 text-[14.5px] leading-relaxed text-mist">
                {m.text}
              </p>
            </article>
          ))}
        </div>
      </div>
    </section>
  );
}
