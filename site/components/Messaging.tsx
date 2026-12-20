"use client";

import { useGsapScope } from "../hooks/useGsapScope";
import PhoneFrame from "./mockups/PhoneFrame";
import ChatScreen from "./mockups/ChatScreen";
import {
  Image as ImageIcon,
  MessageSquareText,
  PencilLine,
  Reply,
  Mic,
} from "lucide-react";

const POINTS = [
  {
    icon: <Mic size={17} />,
    title: "Metin, sesli mesaj ve fotoğraf",
    text: "Kısa bir not yaz, sesli mesaj kaydet veya fotoğraf paylaş.",
  },
  {
    icon: <Reply size={17} />,
    title: "Alıntılı yanıtlar",
    text: "Bir mesajı yanıtla; konuşma bağlamını kaybetme.",
  },
  {
    icon: <PencilLine size={17} />,
    title: "Düzenleme ve paylaşım",
    text: "Gönderdiğin mesajı düzenle veya kopyalayıp paylaş.",
  },
];

export default function Messaging() {
  const root = useGsapScope<HTMLElement>(({ gsap, mm, root }) => {
    mm.add(
      "(min-width: 1024px) and (prefers-reduced-motion: no-preference)",
      () => {
        gsap.fromTo(
          "[data-msg-phone]",
          { y: 80, rotate: 2 },
          {
            y: -60,
            rotate: -2,
            ease: "none",
            scrollTrigger: {
              trigger: root,
              start: "top 80%",
              end: "bottom 20%",
              scrub: 0.6,
            },
          },
        );
        gsap.fromTo(
          "[data-bubble]",
          { opacity: 0, y: 18, scale: 0.95 },
          {
            opacity: 1,
            y: 0,
            scale: 1,
            ease: "power2.out",
            stagger: 0.22,
            scrollTrigger: {
              trigger: root,
              start: "top 55%",
              end: "center 42%",
              scrub: 0.6,
            },
          },
        );
      },
    );

    mm.add(
      "(max-width: 1023px) and (prefers-reduced-motion: no-preference)",
      () => {
        gsap.from("[data-bubble]", {
          opacity: 0,
          y: 16,
          duration: 0.5,
          ease: "power2.out",
          stagger: 0.09,
          scrollTrigger: { trigger: root, start: "top 50%", once: true },
        });
      },
    );
  });

  return (
    <section
      ref={root}
      id="mesajlasma"
      className="sec relative overflow-hidden bg-ink-2"
      aria-labelledby="mesajlasma-title"
    >
      <div
        className="absolute inset-x-0 top-0 h-px bg-linear-to-r from-transparent via-paper/15 to-transparent"
        aria-hidden="true"
      />
      <div
        className="beam top-[20%] left-[-160px] h-[420px] w-[420px] bg-cyan/12"
        aria-hidden="true"
      />

      <div className="wrap-x relative grid items-center gap-14 lg:grid-cols-[0.92fr_1.08fr] lg:gap-10">
        <div>
          <span className="kicker text-cyan">04 — Mesajlaşma</span>
          <span className="mt-3 block font-mono text-[10.5px] tracking-[0.18em] text-mist uppercase">
            Conversations Made Better.
          </span>
          <h2 id="mesajlasma-title" className="h2 mt-4 max-w-[12ch]">
            Sohbetler daha güzel.
          </h2>
          <p className="lead mt-6 max-w-[30rem] text-mist">
            Mesajlar, telefonun için tasarlanmış akıcı bir arayüzde.
            Baloncuklar, alıntılı yanıtlar ve sesli mesajlar konuşmayı doğal
            tutar.
          </p>

          <ul className="mt-10 grid gap-5">
            {POINTS.map((p) => (
              <li key={p.title} className="flex items-start gap-4">
                <span className="grid h-10 w-10 shrink-0 place-items-center rounded-xl border border-paper/12 bg-paper/5 text-cyan">
                  {p.icon}
                </span>
                <div>
                  <b className="block text-[15px] font-semibold">{p.title}</b>
                  <span className="text-[14px] leading-relaxed text-mist">
                    {p.text}
                  </span>
                </div>
              </li>
            ))}
          </ul>

          <p className="mt-9 inline-flex items-center gap-2 font-mono text-[10.5px] tracking-[0.16em] text-paper/60 uppercase">
            <MessageSquareText size={14} className="text-cyan" />
            Gelen kutusu · Yeni mesaj · Sohbet
          </p>
        </div>

        <div className="relative flex justify-center lg:justify-end">
          <div
            className="absolute top-1/2 left-1/2 h-[520px] w-[520px] -translate-x-1/2 -translate-y-1/2 rounded-full bg-[radial-gradient(circle,rgba(42,140,255,0.28),transparent_68%)] blur-2xl"
            aria-hidden="true"
          />
          <div data-msg-phone className="relative lg:mr-10">
            <PhoneFrame>
              <ChatScreen />
            </PhoneFrame>
          </div>

          <div
            className="floaty absolute top-[24%] -right-2 hidden items-center gap-2 rounded-full border border-paper/12 bg-ink/85 py-2 pr-3.5 pl-2.5 shadow-[0_20px_50px_-12px_rgba(0,0,0,0.65)] backdrop-blur-md sm:flex lg:right-2"
            aria-hidden="true"
          >
            <span className="grid h-6 w-6 place-items-center rounded-full bg-cyan text-ink">
              <ImageIcon size={13} />
            </span>
            <span className="text-[11.5px] font-semibold">
              Fotoğraf paylaşıldı
            </span>
          </div>
        </div>
      </div>
    </section>
  );
}
