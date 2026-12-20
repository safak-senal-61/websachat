"use client";

import { useEffect, useRef } from "react";

/**
 * Thin scroll-progress line pinned above the navbar. Reads the document height
 * on resize and writes a single transform per frame, so it stays cheap.
 */
export default function ScrollProgress() {
  const bar = useRef<HTMLSpanElement>(null);

  useEffect(() => {
    const el = bar.current;
    if (!el) return;

    let frame = 0;
    let max = 1;

    const measure = () => {
      max = Math.max(
        1,
        document.documentElement.scrollHeight - window.innerHeight,
      );
    };

    const paint = () => {
      frame = 0;
      const progress = Math.min(1, Math.max(0, window.scrollY / max));
      el.style.transform = `scaleX(${progress})`;
    };

    const onScroll = () => {
      if (frame) return;
      frame = window.requestAnimationFrame(paint);
    };

    measure();
    paint();
    window.addEventListener("scroll", onScroll, { passive: true });
    window.addEventListener("resize", measure);
    window.addEventListener("load", measure);

    return () => {
      window.removeEventListener("scroll", onScroll);
      window.removeEventListener("resize", measure);
      window.removeEventListener("load", measure);
      if (frame) window.cancelAnimationFrame(frame);
    };
  }, []);

  return (
    <div
      className="pointer-events-none fixed inset-x-0 top-0 z-[80] h-[2px]"
      aria-hidden="true"
    >
      <span
        ref={bar}
        className="block h-full origin-left scale-x-0 bg-gradient-to-r from-cyan to-sky will-change-transform"
      />
    </div>
  );
}
