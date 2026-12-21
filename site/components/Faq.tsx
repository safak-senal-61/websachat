"use client";

import { useState } from "react";
import { AnimatePresence, motion, useReducedMotion } from "motion/react";
import { Plus } from "lucide-react";

const FAQS = [
  {
    q: "Websachat nedir?",
    a: "Websachat; sosyal keşif, mesajlaşma, sesli odalar, görüntülü görüşme ve parti oyunlarını bir arada sunan sosyal platformdur.",
  },
  {
    q: "Websachat’e nasıl katılabilirim?",
    a: "Uygulamayı Android cihazına kur, e-posta adresinle kayıt ol ve e-postandaki doğrulama bağlantısına dokun. Ardından ilgi alanlarını seçip keşfetmeye başla.",
  },
  {
    q: "Sesli sohbeti kullanabilir miyim?",
    a: "Evet. Sesli oda açabilir, sahneye çıkıp konuşabilir veya dinleyici olarak katılabilirsin. Oda içinde tepki gönderebilir ve parti oyunu başlatabilirsin.",
  },
  {
    q: "Görüntülü sohbet var mı?",
    a: "Evet. Görüntülü arama başlatabilir, canlı video yayını açabilir veya görüntülü eşleşme ile yeni insanlarla tanışabilirsin.",
  },
  {
    q: "Parti oyunları nasıl çalışır?",
    a: "Bir odadayken parti oyunları menüsünü aç. Kim Casus?, Doğruluk mu Cesaret mi veya Hızlı Bilgi Yarışması’nı seç. Oyun, odadaki herkesle birlikte oynanır.",
  },
  {
    q: "Websachat’i mobil cihazlarda kullanabilir miyim?",
    a: "Evet, uygulama şu anda Android’de yayında. iOS sürümü yakında gelecek. websachat.com üzerindeki paylaşım bağlantıları telefonda uygulamayı açar.",
  },
];

export default function Faq() {
  const [open, setOpen] = useState<number>(0);
  const reduce = useReducedMotion();

  return (
    <section
      id="sss"
      className="relative bg-paper pb-24 text-ink lg:pb-32"
      aria-labelledby="sss-title"
    >
      <div className="wrap-x">
        <div className="hairline bg-ink" />
        <div className="grid gap-10 pt-16 lg:grid-cols-[0.8fr_1.2fr] lg:gap-16 lg:pt-24">
          <div>
            <span className="kicker text-deep">10 — SSS</span>
            <h2 id="sss-title" className="h2 mt-4 max-w-[10ch]">
              Sık sorulan sorular.
            </h2>
            <p className="lead mt-5 max-w-[24rem] text-slate-ink">
              Aklında başka bir soru varsa{" "}
              <a
                href="mailto:support@websachat.com"
                className="font-semibold text-deep underline decoration-deep/30 underline-offset-4 transition-colors hover:decoration-deep"
              >
                bize yaz
              </a>
              .
            </p>
          </div>

          <div className="border-t border-ink/12">
            {FAQS.map((item, i) => {
              const isOpen = open === i;
              return (
                <div key={item.q} className="border-b border-ink/12">
                  <h3>
                    <button
                      type="button"
                      id={`faq-btn-${i}`}
                      aria-expanded={isOpen}
                      aria-controls={`faq-panel-${i}`}
                      onClick={() => setOpen(isOpen ? -1 : i)}
                      className="flex w-full items-center justify-between gap-6 py-6 text-left"
                    >
                      <span className="font-display text-[19px] leading-snug font-semibold tracking-[-0.015em] sm:text-[23px]">
                        {item.q}
                      </span>
                      <span
                        className={`grid h-9 w-9 shrink-0 place-items-center rounded-full border transition-[transform,background-color,border-color,color] duration-300 ${
                          isOpen
                            ? "rotate-45 border-ink bg-ink text-paper"
                            : "border-ink/20 text-ink"
                        }`}
                        aria-hidden="true"
                      >
                        <Plus size={16} />
                      </span>
                    </button>
                  </h3>
                  <AnimatePresence initial={false}>
                    {isOpen && (
                      <motion.div
                        id={`faq-panel-${i}`}
                        role="region"
                        aria-labelledby={`faq-btn-${i}`}
                        className="faq-panel"
                        initial={reduce ? false : { height: 0, opacity: 0 }}
                        animate={{ height: "auto", opacity: 1 }}
                        exit={reduce ? undefined : { height: 0, opacity: 0 }}
                        transition={{ duration: 0.35, ease: [0.16, 1, 0.3, 1] }}
                      >
                        <p className="max-w-[46rem] pb-6 text-[15px] leading-relaxed text-slate-ink">
                          {item.a}
                        </p>
                      </motion.div>
                    )}
                  </AnimatePresence>
                </div>
              );
            })}
          </div>
        </div>
      </div>
    </section>
  );
}
