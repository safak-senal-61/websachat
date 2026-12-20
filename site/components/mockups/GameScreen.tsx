import { Check, Timer, Trophy } from "lucide-react";

const OPTIONS = [
  { text: "Ankara", correct: true },
  { text: "İstanbul", correct: false },
  { text: "İzmir", correct: false },
  { text: "Bursa", correct: false },
];

export default function GameScreen() {
  return (
    <>
      <div className="scr-status">
        <span>9:41</span>
        <span className="bars" aria-hidden="true">
          <i style={{ height: 4 }} />
          <i style={{ height: 6 }} />
          <i style={{ height: 8 }} />
          <i style={{ height: 10 }} />
        </span>
      </div>

      <div className="scr-body">
        <div className="flex items-center justify-between">
          <b className="font-display text-[15px] tracking-tight">
            Parti Oyunları
          </b>
          <span className="flex items-center gap-1 rounded-full bg-lime/15 px-2 py-0.5 text-[9px] font-bold text-lime">
            <Trophy size={10} /> Tur 3
          </span>
        </div>

        <div className="flex gap-1.5 overflow-hidden">
          <span className="scr-chip">Kim Casus?</span>
          <span className="scr-chip">Doğruluk mu Cesaret mi</span>
          <span className="scr-chip on">Hızlı Bilgi Yarışması</span>
        </div>

        <div className="rounded-[18px] border border-white/10 bg-[linear-gradient(160deg,#16345a,#0b1a2e)] p-3">
          <div className="flex items-center justify-between">
            <span className="text-[9px] font-semibold tracking-wide text-white/55 uppercase">
              Soru 3 / 10
            </span>
            <span className="flex items-center gap-1 rounded-full bg-cyan/15 px-2 py-0.5 text-[10px] font-bold text-cyan">
              <Timer size={11} /> 10 sn
            </span>
          </div>
          <p className="mt-2 text-[12.5px] leading-snug font-semibold">
            Türkiye&apos;nin başkenti neresidir?
          </p>
          <div className="mt-2.5 grid gap-1.5">
            {OPTIONS.map((o) => (
              <span
                key={o.text}
                className={`flex items-center justify-between rounded-xl border px-2.5 py-2 text-[10.5px] font-semibold ${
                  o.correct
                    ? "border-lime/50 bg-lime/15 text-lime"
                    : "border-white/8 bg-white/4 text-white/70"
                }`}
              >
                {o.text}
                {o.correct && <Check size={12} />}
              </span>
            ))}
          </div>
        </div>

        <div className="flex items-center justify-between rounded-2xl border border-white/8 bg-white/4 px-3 py-2 text-[9.5px] text-white/60">
          <span>Oda: Gece Frekansı</span>
          <span className="font-semibold text-white/80">Sıra: Duru</span>
        </div>
      </div>

      <div className="px-3 pb-5">
        <span className="block rounded-full bg-linear-to-r from-lime to-[#a8e94a] py-2.5 text-center text-[11px] font-bold text-ink">
          Sonraki soru
        </span>
      </div>
    </>
  );
}
