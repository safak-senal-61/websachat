"use client";

import { useEffect, useRef } from "react";
import { useGsapScope } from "../hooks/useGsapScope";
import Magnetic from "./ui/Magnetic";
import PhoneFrame, { Avatar } from "./mockups/PhoneFrame";
import DiscoverScreen from "./mockups/DiscoverScreen";
import {
  ArrowRight,
  Apple,
  Gamepad2,
  Globe,
  Heart,
  Smartphone,
} from "lucide-react";
import { scrollToTarget } from "../lib/lenis";

const WORDS = [
  { text: "Connect.", accent: false },
  { text: "Chat.", accent: true },
  { text: "Have", accent: false },
  { text: "Fun", accent: false, dot: true },
];

/**
 * Entrance animations run in CSS (see globals.css) so the headline and the
 * phone paint before hydration. GSAP only drives the scroll-linked parallax.
 */
export default function Hero() {
  const glow = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const el = glow.current;
    if (!el) return;
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    if (!window.matchMedia("(pointer: fine)").matches) return;

    let frame = 0;
    const move = (event: PointerEvent) => {
      if (frame) return;
      frame = window.requestAnimationFrame(() => {
        frame = 0;
        const box = el.parentElement?.getBoundingClientRect();
        if (!box) return;
        el.style.transform = `translate3d(${event.clientX - box.left}px, ${
          event.clientY - box.top
        }px, 0)`;
      });
    };

    window.addEventListener("pointermove", move, { passive: true });
    return () => {
      window.removeEventListener("pointermove", move);
      if (frame) window.cancelAnimationFrame(frame);
    };
  }, []);

  const root = useGsapScope<HTMLElement>(({ gsap, mm, root }) => {
    mm.add("(prefers-reduced-motion: no-preference)", () => {
      gsap.to("[data-hero-parallax]", {
        yPercent: -8,
        ease: "none",
        scrollTrigger: {
          trigger: root,
          start: "top top",
          end: "bottom top",
          scrub: true,
        },
      });
      gsap.to("[data-hero-copy]", {
        yPercent: 10,
        opacity: 0.4,
        ease: "none",
        scrollTrigger: {
          trigger: root,
          start: "top top",
          end: "bottom top",
          scrub: true,
        },
      });
    });
  });

  return (
    <section
      ref={root}
      className="mesh-ink relative overflow-hidden pt-[118px] pb-14 lg:pt-[150px] lg:pb-24"
    >
      <div className="grid-lines absolute inset-0" aria-hidden="true" />

      <div
        ref={glow}
        aria-hidden="true"
        className="pointer-events-none absolute top-0 left-0 z-0 hidden lg:block"
      >
        <div className="h-[560px] w-[560px] -translate-x-1/2 -translate-y-1/2 rounded-full bg-[radial-gradient(circle,rgba(31,211,242,0.14),rgba(42,140,255,0.06)_45%,transparent_70%)]" />
      </div>

      <div className="wrap-x relative grid items-center gap-14 lg:grid-cols-[1.05fr_0.95fr] lg:gap-6">
        <div data-hero-copy className="relative z-10">
          <span
            className="hero-rise inline-flex items-center gap-2.5 rounded-full border border-paper/15 bg-paper/8 px-4 py-2 font-mono text-[10.5px] tracking-[0.15em] text-paper/75 uppercase"
            style={{ animationDelay: "0.25s" }}
          >
            <i className="h-1.5 w-1.5 rounded-full bg-cyan shadow-[0_0_0_4px_rgba(31,211,242,0.2)]" />
            Sosyal keşif · Sesli odalar · Oyunlar
          </span>

          <h1 className="h-display mt-7 text-[clamp(2.6rem,6vw,3.75rem)] font-bold">
            <span className="sr-only">Connect. Chat. Have Fun.</span>
            <span
              aria-hidden="true"
              className="block overflow-hidden pb-[0.05em]"
            >
              <span className="hero-word" style={{ animationDelay: "0.05s" }}>
                Connect.
              </span>{" "}
              <span
                className="hero-word"
                style={{ animationDelay: "0.13s" }}
              >
                Chat.
              </span>
            </span>
            <span
              aria-hidden="true"
              className="block overflow-hidden pb-[0.05em]"
            >
              <span className="hero-word" style={{ animationDelay: "0.21s" }}>
                Have
              </span>{" "}
              <span className="hero-word" style={{ animationDelay: "0.29s" }}>
                Fun<span className="text-cyan">.</span>
              </span>
            </span>
          </h1>

          <p className="lead mt-7 max-w-[29rem] text-mist">
            Yeni insanlarla tanış, arkadaşlarınla konuş. Sesli odalar,
            görüntülü sohbet ve parti oyunları aynı uygulamada.
          </p>

          <div
            className="hero-rise mt-9 flex flex-wrap items-center gap-3.5"
            style={{ animationDelay: "0.38s" }}
          >
            <Magnetic>
              <a
                href="#kesfet"
                className="btn btn-primary"
                onClick={(e) => {
                  e.preventDefault();
                  scrollToTarget("#kesfet");
                }}
              >
                Websachat&apos;i keşfet
                <ArrowRight size={18} />
              </a>
            </Magnetic>
            <Magnetic>
              <a href="websachat://app/register" className="btn btn-ghost">
                Katıl
                <ArrowRight size={18} />
              </a>
            </Magnetic>
          </div>

          <ul
            className="hero-rise mt-10 flex flex-wrap gap-x-7 gap-y-2.5 border-t border-paper/10 pt-6 text-[13.5px] text-mist"
            style={{ animationDelay: "0.48s" }}
          >
            <li className="flex items-center gap-2">
              <Smartphone size={15} className="text-cyan" /> Android&apos;de
              yayında
            </li>
            <li className="flex items-center gap-2">
              <Apple size={15} className="text-cyan" /> iOS yakında
            </li>
            <li className="flex items-center gap-2">
              <Globe size={15} className="text-cyan" /> websachat.com
            </li>
          </ul>
        </div>

        <div className="hero-stage relative flex justify-center lg:justify-end">

          <div
            data-hero-parallax
            className="relative mr-2 ml-2 w-fit sm:mr-10 sm:ml-10 lg:mr-12 lg:ml-0"
          >
            <PhoneFrame className="mx-auto">
              <DiscoverScreen />
            </PhoneFrame>

            <div
              className="hero-pop floaty absolute top-[17%] -left-3 z-10 hidden items-center gap-2.5 rounded-2xl border border-paper/12 bg-ink-2 px-3.5 py-2.5 shadow-[0_20px_50px_-12px_rgba(0,0,0,0.65)] sm:flex lg:-left-16"
              style={{ animationDelay: "0.95s" }}
            >
              <Avatar name="Duru" tone="cyan" size={30} />
              <div className="leading-tight">
                <b className="block text-[12px] font-semibold">Duru</b>
                <span className="text-[11px] text-mist">
                  Bu akşam odaya geliyor musun?
                </span>
              </div>
            </div>

            <div
              className="hero-pop floaty-slow absolute -top-3 -right-2 z-10 flex items-center gap-2 rounded-full border border-paper/12 bg-ink-2 py-2 pr-3.5 pl-2.5 shadow-[0_20px_50px_-12px_rgba(0,0,0,0.65)] sm:-right-6 lg:-right-8"
              style={{ animationDelay: "1.08s" }}
            >
              <span className="pill-live">
                <i />
                CANLI
              </span>
              <span className="text-[11.5px] font-semibold">Gece Frekansı</span>
            </div>

            <div
              className="hero-pop floaty absolute bottom-[20%] -right-2 z-10 flex items-center gap-2 rounded-full border border-paper/12 bg-ink-2 px-3.5 py-2 shadow-[0_20px_50px_-12px_rgba(0,0,0,0.65)] sm:-right-8 lg:-right-12"
              style={{ animationDelay: "1.2s" }}
            >
              <Heart size={13} className="text-[#ff8fb3]" fill="currentColor" />
              <span className="text-[11.5px] font-semibold">Harika!</span>
            </div>

            <div
              className="hero-pop floaty-slow absolute bottom-[6%] -left-3 z-10 hidden items-center gap-2 rounded-full border border-paper/12 bg-ink-2 py-2 pr-3.5 pl-2.5 shadow-[0_20px_50px_-12px_rgba(0,0,0,0.65)] sm:flex lg:-left-14"
              style={{ animationDelay: "1.32s" }}
            >
              <span className="grid h-6 w-6 place-items-center rounded-full bg-lime text-ink">
                <Gamepad2 size={13} />
              </span>
              <span className="text-[11.5px] font-semibold">
                Parti oyunu başladı
              </span>
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}
