import {
  ChevronLeft,
  Gamepad2,
  Mic,
  MicOff,
  PhoneOff,
  Smile,
  Volume2,
} from "lucide-react";
import { Avatar } from "./PhoneFrame";

const PEOPLE: {
  name: string;
  tone: "cyan" | "amber" | "green" | "pink" | "violet" | "teal";
  muted?: boolean;
}[] = [
  { name: "Duru", tone: "cyan" },
  { name: "Emre", tone: "amber" },
  { name: "Selin", tone: "pink", muted: true },
  { name: "Mert", tone: "green" },
  { name: "Can", tone: "violet", muted: true },
  { name: "Deniz", tone: "teal" },
];

export default function VoiceScreen() {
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

      <div className="relative mx-3 overflow-hidden rounded-[18px] border border-white/10">
        <img
          src="/app/room-night.webp"
          alt=""
          loading="lazy"
          className="h-[128px] w-full object-cover"
        />
        <div className="absolute inset-0 bg-linear-to-t from-[#060d18] via-[#060d18]/20 to-[#060d18]/30" />
        <div className="absolute inset-x-0 top-0 flex items-center justify-between p-2.5">
          <span className="grid h-6 w-6 place-items-center rounded-full bg-black/45 text-white/85 backdrop-blur">
            <ChevronLeft size={13} />
          </span>
          <span className="pill-live">
            <i />
            SESLİ ODA
          </span>
        </div>
        <div className="absolute inset-x-0 bottom-0 p-2.5">
          <b className="block text-[14px] font-bold">Gece Frekansı</b>
          <span className="text-[9.5px] text-white/65">
            Müzik · Oda Seviyesi 07
          </span>
        </div>
      </div>

      <div className="scr-body gap-2.5 pt-1">
        <div className="flex items-center gap-2 rounded-2xl border border-cyan/25 bg-cyan/8 px-2.5 py-2">
          <Avatar name="Duru" tone="cyan" size={30} ring />
          <div className="leading-tight">
            <b className="block text-[11.5px]">Duru</b>
            <span className="text-[9px] text-cyan">Yayıncı</span>
          </div>
          <span className="eq ml-auto text-cyan" aria-hidden="true">
            {Array.from({ length: 7 }).map((_, i) => (
              <i key={i} style={{ animationDelay: `${(i % 4) * 0.13}s` }} />
            ))}
          </span>
        </div>

        <div className="grid grid-cols-3 gap-2">
          {PEOPLE.slice(1).map((p) => (
            <div
              key={p.name}
              className="flex flex-col items-center gap-1 rounded-2xl border border-white/8 bg-white/4 px-1 py-2.5"
            >
              <Avatar name={p.name} tone={p.tone} size={34} />
              <span className="text-[9px] font-semibold text-white/80">
                {p.name}
              </span>
              <span className={p.muted ? "text-white/35" : "text-cyan"}>
                {p.muted ? <MicOff size={10} /> : <Mic size={10} />}
              </span>
            </div>
          ))}
        </div>
      </div>

      <div className="flex items-center justify-between px-5 pt-2 pb-5">
        {[
          { icon: <Mic size={15} />, label: "Mikrofon", on: true },
          { icon: <Volume2 size={15} />, label: "Ses", on: false },
          { icon: <Smile size={15} />, label: "Tepki", on: false },
          { icon: <Gamepad2 size={15} />, label: "Oyun", on: false },
        ].map((b) => (
          <span
            key={b.label}
            className={`grid h-9 w-9 place-items-center rounded-full ${
              b.on ? "bg-paper text-ink" : "bg-white/9 text-white/80"
            }`}
          >
            {b.icon}
          </span>
        ))}
        <span className="grid h-9 w-9 place-items-center rounded-full bg-[#ff4d6d] text-white">
          <PhoneOff size={15} />
        </span>
      </div>
    </>
  );
}
