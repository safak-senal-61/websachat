"use client";

import Image from "next/image";
import { useGsapScope } from "../hooks/useGsapScope";
import { Avatar } from "./mockups/PhoneFrame";
import { ChevronRight, Sparkles, Video } from "lucide-react";

const INTERESTS = ["Müzik", "Sohbet", "Oyun"];

export default function Discover() {
  const root = useGsapScope<HTMLElement>(({ gsap }) => {
    gsap.utils.toArray<HTMLElement>("[data-reveal]").forEach((el, i) => {
      gsap.from(el, {
        y: 46,
        opacity: 0,
        duration: 0.9,
        ease: "power3.out",
        delay: (i % 3) * 0.08,
        scrollTrigger: { trigger: el, start: "top 88%", once: true },
      });
    });
  });

  return (
    <section
      ref={root}
      id="kesfet"
      className="sec bg-paper text-ink"
      aria-labelledby="kesfet-title"
    >
      <div className="wrap-x">
        <header className="flex flex-col gap-7 lg:flex-row lg:items-end lg:justify-between">
          <div>
            <span className="kicker text-deep">03 — Keşfet</span>
            <span className="mt-3 block font-mono text-[10.5px] tracking-[0.18em] text-slate-ink uppercase">
              Discover New Connections.
            </span>
            <h2 id="kesfet-title" className="h2 mt-4 max-w-[13ch]">
              Yeni bağlantılar keşfet.
            </h2>
          </div>
          <p className="lead max-w-[27rem] text-slate-ink lg:pb-2">
            Kategorilere göre odaları ve canlı yayınları gez. İlgi alanlarına
            göre insanlar bul, profilleri incele ve sohbeti başlat.
          </p>
        </header>

        <div className="mt-12 grid gap-4 lg:mt-16 lg:grid-cols-12 lg:gap-5">
          {/* Large room card */}
          <article
            data-reveal
            className="group relative overflow-hidden rounded-[28px] border border-ink/10 bg-[#fbfaf6] lg:col-span-7"
          >
            <div className="relative h-[280px] overflow-hidden sm:h-[340px]">
              <Image
                src="/app/room-night.webp"
                alt="Gece Frekansı odasının neon dalga kapak görseli"
                width={900}
                height={675}
                sizes="(min-width: 1024px) 58vw, 100vw"
                className="h-full w-full object-cover transition-transform duration-700 ease-out group-hover:scale-[1.04]"
              />
              <div className="absolute inset-0 bg-linear-to-t from-[#050b14]/90 via-[#050b14]/15 to-transparent" />
              <span className="pill-live absolute top-4 left-4">
                <i />
                CANLI
              </span>
              <div className="absolute right-5 bottom-4 left-5 flex items-end justify-between gap-4 text-paper">
                <div>
                  <b className="block font-display text-[22px] tracking-[-0.02em]">
                    Gece Frekansı
                  </b>
                  <span className="text-[12.5px] text-paper/70">
                    Müzik · Oda · Seviye 07
                  </span>
                </div>
                <div className="flex -space-x-2">
                  <Avatar name="Duru" tone="cyan" size={30} ring />
                  <Avatar name="Emre" tone="amber" size={30} ring />
                  <Avatar name="Selin" tone="pink" size={30} ring />
                </div>
              </div>
            </div>
            <div className="p-6 sm:p-8">
              <span className="font-mono text-[10.5px] tracking-[0.16em] text-deep uppercase">
                Odalar &amp; yayınlar
              </span>
              <h3 className="mt-3 max-w-[20ch] font-display text-[26px] leading-[1.08] font-semibold tracking-[-0.025em] sm:text-[31px]">
                Odaları ve canlı yayınları keşfet
              </h3>
              <p className="mt-3 max-w-[35rem] text-[15px] leading-relaxed text-slate-ink">
                Müzik, sohbet ve oyun kategorilerinde açık odalara göz at. Canlı
                yayınlara katıl; sevdiğin yayıncıları ve yeni insanları bul.
              </p>
              <div className="mt-5 flex flex-wrap gap-2">
                {["Senin için", ...INTERESTS].map((c, i) => (
                  <span
                    key={c}
                    className={`inline-flex items-center gap-1.5 rounded-full px-3.5 py-1.5 text-[12.5px] font-semibold ${
                      i === 0
                        ? "bg-ink text-paper"
                        : "border border-ink/12 bg-ink/4 text-ink/75"
                    }`}
                  >
                    {c}
                    {i === 0 && <ChevronRight size={13} />}
                  </span>
                ))}
              </div>
            </div>
          </article>

          {/* Profile card */}
          <article
            data-reveal
            className="relative overflow-hidden rounded-[28px] bg-ink p-6 text-paper sm:p-8 lg:col-span-5"
          >
            <div
              className="beam top-[-120px] right-[-100px] h-[300px] w-[300px] bg-sky/30"
              aria-hidden="true"
            />
            <span className="kicker relative text-cyan">Profiller</span>
            <h3 className="relative mt-4 font-display text-[26px] leading-[1.08] font-semibold tracking-[-0.025em] sm:text-[31px]">
              Profilleri incele
            </h3>
            <p className="relative mt-3 text-[15px] leading-relaxed text-mist">
              Gönderileri, yazıları, videoları ve odaları tek profilde gör.
              Takip et, mesaj gönder ve profil bağlantını paylaş.
            </p>

            <div className="relative mt-6 rounded-[22px] border border-paper/10 bg-paper/[0.05] p-4">
              <div className="flex items-center gap-3">
                <Avatar name="Duru" tone="cyan" size={44} ring />
                <div className="min-w-0">
                  <b className="block truncate text-[15px]">Duru Yılmaz</b>
                  <span className="text-[12px] text-mist">@duru</span>
                </div>
                <span className="ml-auto shrink-0 rounded-full bg-paper px-3.5 py-1.5 text-[11.5px] font-bold text-ink">
                  Takip et
                </span>
              </div>
              <div className="mt-4 flex gap-1 border-b border-paper/10 text-[11.5px] font-semibold text-mist">
                <span className="border-b-2 border-cyan px-2 pb-2 text-paper">
                  Gönderiler
                </span>
                <span className="px-2 pb-2">Yazılar</span>
                <span className="px-2 pb-2">Videolar</span>
                <span className="px-2 pb-2">Odalar</span>
              </div>
              <div className="mt-3 grid grid-cols-3 gap-1.5">
                {[
                  "/app/post-coast.webp",
                  "/app/post-paper.webp",
                  "/app/post-studio.webp",
                ].map((src) => (
                  <span key={src} className="overflow-hidden rounded-xl">
                    <Image
                      src={src}
                      alt="Profil ızgarasındaki gönderi görseli"
                      width={240}
                      height={300}
                      sizes="(min-width: 1024px) 120px, 30vw"
                      className="aspect-[4/5] w-full object-cover"
                    />
                  </span>
                ))}
              </div>
            </div>
          </article>

          {/* Live stream card */}
          <article
            data-reveal
            className="group relative min-h-[320px] overflow-hidden rounded-[28px] lg:col-span-4"
          >
            <Image
              src="/app/room-city.webp"
              alt="Şehrin Sesi odası: yağmurlu akşamda tarihi tramvay"
              fill
              sizes="(min-width: 1024px) 32vw, 100vw"
              className="object-cover transition-transform duration-700 ease-out group-hover:scale-[1.05]"
            />
            <div className="absolute inset-0 bg-linear-to-t from-[#050b14] via-[#050b14]/40 to-[#050b14]/10" />
            <div className="absolute inset-x-0 bottom-0 p-6 text-paper">
              <span className="kicker text-cyan">Canlı yayınlar</span>
              <h3 className="mt-3 font-display text-[25px] leading-tight font-semibold tracking-[-0.02em]">
                Yayına katıl
              </h3>
              <p className="mt-2 text-[14px] leading-relaxed text-paper/75">
                Yayıncıyı izle, sohbete mesaj yaz ve izleyicilerle birlikte ol.
              </p>
            </div>
          </article>

          {/* Video match card */}
          <article
            data-reveal
            className="relative flex min-h-[320px] flex-col overflow-hidden rounded-[28px] bg-linear-to-br from-deep via-[#0f2e52] to-[#0a1a30] p-6 text-paper sm:p-7 lg:col-span-4"
          >
            <div
              className="absolute -top-16 -right-16 h-[220px] w-[220px] rounded-full bg-cyan/25 blur-3xl"
              aria-hidden="true"
            />
            <span className="relative grid h-12 w-12 place-items-center rounded-2xl border border-paper/15 bg-paper/10 text-cyan">
              <Video size={22} />
            </span>
            <h3 className="relative mt-6 font-display text-[25px] leading-tight font-semibold tracking-[-0.02em]">
              Görüntülü eşleşme
            </h3>
            <p className="relative mt-2 text-[14px] leading-relaxed text-paper/75">
              Kaydır, yeni insanlarla canlı görüntülü sohbet et.
            </p>
            <div className="relative mt-auto flex items-center gap-2 pt-6">
              <span className="flex -space-x-2">
                <Avatar name="Emre" tone="amber" size={30} ring />
                <Avatar name="Deniz" tone="teal" size={30} ring />
              </span>
              <span className="ml-auto inline-flex items-center gap-1.5 rounded-full border border-paper/15 bg-paper/5 px-3 py-1.5 font-mono text-[10px] tracking-[0.14em] text-paper/75 uppercase">
                Kaydır <ChevronRight size={12} />
              </span>
            </div>
          </article>

          {/* Interests card */}
          <article
            data-reveal
            className="relative flex min-h-[320px] flex-col overflow-hidden rounded-[28px] border border-ink/10 bg-[#fbfaf6] p-6 sm:p-7 lg:col-span-4"
          >
            <span className="grid h-12 w-12 place-items-center rounded-2xl bg-ink/6 text-deep">
              <Sparkles size={22} />
            </span>
            <h3 className="mt-6 font-display text-[25px] leading-tight font-semibold tracking-[-0.02em]">
              İlgi alanlarınla başla
            </h3>
            <p className="mt-2 text-[14px] leading-relaxed text-slate-ink">
              İlgi alanlarını seç. Akışın, önerilerin ve keşfettiğin odalar sana
              göre şekillensin.
            </p>
            <div className="mt-auto flex flex-wrap gap-2 pt-6">
              {INTERESTS.map((i) => (
                <span
                  key={i}
                  className="rounded-full border border-ink/12 bg-ink/4 px-3.5 py-1.5 text-[12.5px] font-semibold text-ink/80"
                >
                  {i}
                </span>
              ))}
            </div>
          </article>
        </div>
      </div>
    </section>
  );
}
