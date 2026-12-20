"use client";

import { useGsapScope } from "../hooks/useGsapScope";
import {
  ArrowUpRight,
  ShieldCheck,
  SlidersHorizontal,
  UserX,
  Users,
} from "lucide-react";

const ITEMS = [
  {
    icon: <ShieldCheck size={20} />,
    title: "E-posta doğrulama",
    text: "Hesabını e-posta adresinle doğrula. Doğrulama bağlantısı yalnızca e-postandaki bağlantıyla açılır.",
  },
  {
    icon: <UserX size={20} />,
    title: "Engelle ve şikayet et",
    text: "Rahatsız eden kullanıcıları engelle. Gönderi, kullanıcı, oda veya canlı yayını bildir.",
  },
  {
    icon: <Users size={20} />,
    title: "Oda yönetimi",
    text: "Oda sahibi olarak yönetim araçlarını kullan; katılımcıları ve odayı kontrol et.",
  },
  {
    icon: <SlidersHorizontal size={20} />,
    title: "Bildirimler ve hesap ayarları",
    text: "Bildirimlerini ve hesap ayarlarını tek ekrandan yönet.",
  },
];

export default function Privacy() {
  const root = useGsapScope<HTMLElement>(({ gsap }) => {
    gsap.from("[data-trust]", {
      y: 36,
      opacity: 0,
      duration: 0.8,
      ease: "power3.out",
      stagger: 0.09,
      scrollTrigger: {
        trigger: "[data-trust-grid]",
        start: "top 84%",
        once: true,
      },
    });
  });

  return (
    <section
      ref={root}
      id="guvenlik"
      className="sec bg-paper text-ink"
      aria-labelledby="guvenlik-title"
    >
      <div className="wrap-x">
        <div className="grid gap-12 lg:grid-cols-[0.85fr_1.15fr] lg:gap-16">
          <div>
            <span className="kicker text-deep">09 — Güvenlik</span>
            <span className="mt-3 block font-mono text-[10.5px] tracking-[0.18em] text-slate-ink uppercase">
              Stay Connected. Feel Secure.
            </span>
            <h2 id="guvenlik-title" className="h2 mt-4 max-w-[12ch]">
              Bağlantıda kal. Güvende hisset.
            </h2>
            <p className="lead mt-6 max-w-[28rem] text-slate-ink">
              Güvenlik ve kontrol senin elinde. Hesabını, bildirimlerini ve
              odalarını yönetebileceğin araçlar uygulamanın içinde.
            </p>
            <a href="websachat://app/safety" className="btn btn-ink mt-8">
              Güvenlik ayarlarını aç
              <ArrowUpRight size={17} />
            </a>
            <p className="mt-4 font-mono text-[10.5px] tracking-[0.14em] text-slate-ink uppercase">
              Uygulama içi: Ayarlar · Güvenlik
            </p>
          </div>

          <div data-trust-grid className="grid gap-4 sm:grid-cols-2">
            {ITEMS.map((it) => (
              <article
                key={it.title}
                data-trust
                className="rounded-[24px] border border-ink/10 bg-[#fbfaf6] p-6 transition-colors duration-300 hover:border-ink/25 sm:p-7"
              >
                <span className="grid h-11 w-11 place-items-center rounded-2xl bg-ink text-cyan">
                  {it.icon}
                </span>
                <h3 className="mt-5 font-display text-[20px] leading-snug font-semibold tracking-[-0.02em]">
                  {it.title}
                </h3>
                <p className="mt-2 text-[14.5px] leading-relaxed text-slate-ink">
                  {it.text}
                </p>
              </article>
            ))}
          </div>
        </div>
      </div>
    </section>
  );
}
