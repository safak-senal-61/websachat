"use client";

import { useEffect, useRef } from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";

type ScopeArgs<T extends HTMLElement> = {
  gsap: typeof gsap;
  root: T;
  mm: gsap.MatchMedia;
};

/**
 * Runs GSAP code inside a gsap.context scoped to the returned ref.
 * ScrollTrigger is registered on the client only, and every animation and pin
 * is reverted on unmount.
 */
export function useGsapScope<T extends HTMLElement = HTMLDivElement>(
  setup: (args: ScopeArgs<T>) => void,
) {
  const ref = useRef<T>(null);

  useEffect(() => {
    const root = ref.current;
    if (!root) return;

    gsap.registerPlugin(ScrollTrigger);
    const ctx = gsap.context(() => {
      const mm = gsap.matchMedia();
      setup({ gsap, root, mm });
    }, root);

    const refresh = () => ScrollTrigger.refresh();
    const timer = window.setTimeout(refresh, 150);
    window.addEventListener("load", refresh);
    if (document.fonts?.ready)
      document.fonts.ready.then(refresh).catch(() => {});

    return () => {
      window.clearTimeout(timer);
      window.removeEventListener("load", refresh);
      ctx.revert();
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  return ref;
}
