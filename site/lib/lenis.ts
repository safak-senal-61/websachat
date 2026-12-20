import type Lenis from "lenis";

let instance: Lenis | null = null;

export function setLenis(next: Lenis | null) {
  instance = next;
}

export function lockScroll(locked: boolean) {
  if (!instance) return;
  if (locked) instance.stop();
  else instance.start();
}

/** Scroll to a section id (or the top) with Lenis when it is active. */
export function scrollToTarget(target: string) {
  const el = target === "#top" ? document.body : document.querySelector(target);
  if (!el) return;
  if (instance) {
    instance.scrollTo(target === "#top" ? 0 : (el as HTMLElement), {
      offset: -72,
    });
  } else {
    const top =
      target === "#top"
        ? 0
        : (el as HTMLElement).getBoundingClientRect().top + window.scrollY - 72;
    window.scrollTo({ top, behavior: "auto" });
  }
}
