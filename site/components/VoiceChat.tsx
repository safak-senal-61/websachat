"use client";

import Image from "next/image";
import { useGsapScope } from "../hooks/useGsapScope";
import { Avatar } from "./mockups/PhoneFrame";
import {
  Gamepad2,
  Heart,
  Mic,
  MicOff,
  PhoneOff,
  Smile,
  Sparkles,
  Volume2,
} from "lucide-react";

const MEMBERS: {
  name: string;
  tone: "cyan" | "amber" | "green" | "pink" | "violet" | "teal";
  muted?: boolean;
}[] = [
  { name: "Emre", tone: "amber" },
  { name: "Selin", tone: "pink", muted: true },
  { name: "Mert", tone: "green" },
  { name: "Can", tone: "violet", muted: true },
  { name: "Deniz", tone: "teal" },
  { name: "Ece", tone: "cyan" },
];

const FACTS = [
  "Oda aç ve yönet",
  "Dinleyici olarak katıl",
  "Tepkiler ve parti oyunları",
];

export default function VoiceChat() {
  const root = useGsapScope<HTMLElement>(({ gsap }) => {
    gsap.from("[data-room]", {
      y: 50,
      opacity: 0,
      duration: 1,
      ease: "power3.out",
      scrollTrigger: { trigger: "[data-room]", start: "top 84%", once: true },
    });
    gsap.from("[data-part]", {
      y: 26,
      opacity: 0,
      scale: 0.94,
      duration: 0.7,
      ease: "power3.out",
      stagger: 0.07,
      scrollTrigger: { trigger: "[data-room]", start: "top 74%", once: true },
    });
    gsap.from("[data-pop]", {
      y: 18,
      opacity: 0,
      scale: 0.6,
      duration: 0.6,
      ease: "back.out(1.8)",
      stagger: 0.14,
      scrollTrigger: { trigger: "[data-room]", start: "top 60%", once: true },
    });
  });

  return (
    <section
      ref={root}
      id="sesli"
      className="sec relative overflow-hidden bg-[linear-gradient(180deg,#060e18_0%,#0a213d_46%,#071425_100%)]"
      aria-labelledby="sesli-title"
    >
      <div
        className="beam top-[8%] right-[6%] h-[440px] w-[440px] bg-cyan/16"
        aria-hidden="true"
      />
      <div
        className="grid-lines absolute inset-0 opacity-60"
        aria-hidden="true"
      />

      <div className="wrap-x relative">
        <header className="flex flex-col gap-7 lg:flex-row lg:items-end lg:justify-between">
          <div>
            <span className="kicker text-cyan">05 — Sesli odalar</span>
            <span className="mt-3 block font-mono text-[10.5px] tracking-[0.18em] text-mist uppercase">
              Make Your Voice Heard.
            </span>
            <h2 id="sesli-title" className="h2 mt-4">
              Sesini duyur.
            </h2>
          </div>
          <div className="max-w-[28rem] lg:pb-1">
            <p className="lead text-mist">
              Oda aç, sahneye çık ve konuş. Dinleyici olarak katıl; tepkilerle,
              oda sohbetiyle ve parti oyunlarıyla eşlik et.
            </p>
            <ul className="mt-5 flex flex-wrap gap-x-5 gap-y-2 text-[13px] text-paper/75">
              {FACTS.map((f) => (
                <li key={f} className="flex items-center gap-2">
                  <Sparkles size={13} className="text-cyan" />
                  {f}
                </li>
              ))}
            </ul>
          </div>
        </header>

        <div data-room className="relative mt-12 lg:mt-16">
          <div className="overflow-hidden rounded-[32px] border border-paper/12 bg-[#081221]/85 p-2 shadow-[0_50px_120px_-40px_rgba(0,0,0,0.8)] backdrop-blur-xl sm:p-2.5">
            <div className="overflow-hidden rounded-[25px] bg-[#0a1526]">
              {/* Room cover */}
              <div className="relative h-[210px] sm:h-[250px]">
                <Image
                  src="/app/room-night.webp"
                  alt="Gece Frekansı odasının neon dalga kapak görseli"
                  fill
                  sizes="(min-width: 1240px) 1150px, 100vw"
                  className="object-cover"
                />
                <div className="absolute inset-0 bg-linear-to-t from-[#0a1526] via-[#0a1526]/25 to-[#0a1526]/30" />
                <div className="absolute inset-x-0 top-0 flex items-center justify-between p-5">
                  <span className="pill-live">
                    <i />
                    SESLİ ODA
                  </span>
                  <span className="rounded-full border border-paper/15 bg-black/35 px-3.5 py-1.5 font-mono text-[10px] tracking-[0.14em] text-paper/80 uppercase backdrop-blur">
                    Oda Seviyesi 07
                  </span>
                </div>
                <div className="absolute inset-x-0 bottom-0 flex flex-wrap items-end justify-between gap-3 p-5 sm:p-7">
                  <div>
                    <b className="block font-display text-[26px] leading-tight tracking-[-0.02em] sm:text-[32px]">
                      Gece Frekansı
                    </b>
                    <span className="text-[13px] text-paper/70">
                      Müzik · Oda
                    </span>
                  </div>
                  <span className="hidden items-center gap-2 rounded-full border border-paper/15 bg-black/30 px-3.5 py-2 text-[12px] font-semibold text-paper/85 backdrop-blur sm:inline-flex">
                    <Mic size={14} className="text-cyan" />
                    Sahne açık
                  </span>
                </div>
              </div>

              {/* Room body */}
              <div className="grid gap-5 p-5 sm:p-7 lg:grid-cols-[280px_1fr] lg:gap-7">
                <div
                  data-part
                  className="flex flex-col justify-between gap-5 rounded-[22px] border border-cyan/25 bg-linear-to-b from-cyan/12 to-transparent p-5"
                >
                  <div className="flex items-center gap-3">
                    <Avatar name="Duru" tone="cyan" size={54} ring />
                    <div>
                      <b className="block text-[16px] font-semibold">Duru</b>
                      <span className="text-[12.5px] text-cyan">Yayıncı</span>
                    </div>
                  </div>
                  <div>
                    <div
                      className="flex h-10 items-center gap-1 text-cyan"
                      aria-hidden="true"
                    >
                      {Array.from({ length: 32 }).map((_, i) => (
                        <i
                          key={i}
                          className="w-[3px] flex-1 rounded-full bg-current"
                          style={{
                            height: `${28 + ((i * 7) % 5) * 16}%`,
                            opacity: 0.45 + ((i * 3) % 4) * 0.16,
                          }}
                        />
                      ))}
                    </div>
                    <div className="mt-3 flex items-center gap-2 text-[12.5px] text-paper/70">
                      <span
                        className="flex gap-[3px] text-cyan"
                        aria-hidden="true"
                      >
                        {[0, 1, 2, 3].map((i) => (
                          <span
                            key={i}
                            className="inline-block h-1.5 w-1.5 rounded-full bg-current opacity-80"
                          />
                        ))}
                      </span>
                      Oda mikrofonu açık
                    </div>
                  </div>
                </div>

                <div className="grid grid-cols-2 gap-3 sm:grid-cols-3">
                  {MEMBERS.map((m) => (
                    <div
                      key={m.name}
                      data-part
                      className="flex flex-col items-center justify-center gap-2 rounded-[20px] border border-paper/8 bg-paper/[0.04] px-3 py-5 transition-colors duration-300 hover:border-paper/20 hover:bg-paper/[0.07]"
                    >
                      <Avatar name={m.name} tone={m.tone} size={44} />
                      <span className="text-[13px] font-semibold text-paper/90">
                        {m.name}
                      </span>
                      <span
                        className={`inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-[10px] font-semibold ${
                          m.muted
                            ? "bg-paper/6 text-paper/65"
                            : "bg-cyan/12 text-cyan"
                        }`}
                      >
                        {m.muted ? <MicOff size={10} /> : <Mic size={10} />}
                        {m.muted ? "Sessiz" : "Açık"}
                      </span>
                    </div>
                  ))}
                </div>
              </div>

              {/* Controls */}
              <div
                data-part
                className="flex flex-wrap items-center justify-between gap-4 border-t border-paper/8 px-5 py-4 sm:px-7"
              >
                <div className="flex items-center gap-2 text-[12.5px] text-paper/75">
                  <span className="h-2 w-2 rounded-full bg-lime" />
                  Odadasın
                </div>
                <div className="flex items-center gap-2.5">
                  {[
                    {
                      icon: <Mic size={17} />,
                      label: "Mikrofon aç / kapat",
                      on: true,
                    },
                    {
                      icon: <Volume2 size={17} />,
                      label: "Hoparlör",
                      on: false,
                    },
                    {
                      icon: <Smile size={17} />,
                      label: "Tepki gönder",
                      on: false,
                    },
                    {
                      icon: <Gamepad2 size={17} />,
                      label: "Parti oyunları",
                      on: false,
                    },
                  ].map((b) => (
                    <span
                      key={b.label}
                      title={b.label}
                      className={`grid h-11 w-11 place-items-center rounded-full transition-colors ${
                        b.on
                          ? "bg-paper text-ink"
                          : "border border-paper/12 bg-paper/5 text-paper/80"
                      }`}
                    >
                      {b.icon}
                    </span>
                  ))}
                  <span className="grid h-11 items-center rounded-full bg-[#ff4d6d] px-5 text-white">
                    <PhoneOff size={17} />
                  </span>
                </div>
              </div>
            </div>
          </div>

          {/* Floating reactions */}
          <div
            data-pop
            className="floaty absolute top-[34%] -left-3 hidden items-center gap-2 rounded-full border border-paper/12 bg-ink/85 py-2 pr-3.5 pl-2.5 shadow-[0_20px_50px_-12px_rgba(0,0,0,0.65)] backdrop-blur-md sm:flex lg:-left-6"
            aria-hidden="true"
          >
            <Heart size={13} className="text-[#ff8fb3]" fill="currentColor" />
            <span className="text-[11.5px] font-semibold">Harika!</span>
          </div>
          <div
            data-pop
            className="floaty-slow absolute top-[58%] -right-3 hidden items-center gap-2 rounded-full border border-paper/12 bg-ink/85 py-2 pr-3.5 pl-2.5 shadow-[0_20px_50px_-12px_rgba(0,0,0,0.65)] backdrop-blur-md sm:flex lg:-right-6"
            style={{ animationDelay: "-2.4s" }}
            aria-hidden="true"
          >
            <Gamepad2 size={13} className="text-lime" />
            <span className="text-[11.5px] font-semibold">
              Parti oyunu başladı
            </span>
          </div>
        </div>
      </div>
    </section>
  );
}
