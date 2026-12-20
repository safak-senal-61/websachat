import {
  Check,
  ChevronLeft,
  Image as ImageIcon,
  Mic,
  Play,
  Plus,
} from "lucide-react";
import { Avatar } from "./PhoneFrame";

export default function ChatScreen() {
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

      <div className="flex items-center gap-2.5 border-b border-white/8 px-3 pt-1 pb-2.5">
        <ChevronLeft size={16} className="text-white/55" />
        <Avatar name="Duru" tone="cyan" size={30} ring />
        <div className="leading-tight">
          <b className="block text-[12.5px]">Duru</b>
          <span className="text-[9.5px] text-white/50">Mesajlar</span>
        </div>
        <span className="ml-auto grid h-7 w-7 place-items-center rounded-full bg-white/8 text-white/70">
          <ImageIcon size={13} />
        </span>
      </div>

      <div className="scr-body gap-2 pt-3">
        <span className="self-center rounded-full bg-white/6 px-2.5 py-0.5 text-[8.5px] text-white/70">
          Bugün
        </span>

        <div className="bubble in" data-bubble>
          Bu akşam odaya geliyor musun?
        </div>

        <div className="bubble out" data-bubble>
          Geliyorum. Parti oyunu da oynayalım mı?
          <span className="meta">
            21:04 <Check size={9} />
          </span>
        </div>

        <div className="bubble in flex items-center gap-2 !py-2" data-bubble>
          <span className="grid h-6 w-6 shrink-0 place-items-center rounded-full bg-cyan text-ink">
            <Play size={11} fill="currentColor" />
          </span>
          <span className="eq text-cyan/90" aria-hidden="true">
            {Array.from({ length: 14 }).map((_, i) => (
              <i key={i} style={{ animationDelay: `${(i % 6) * 0.1}s` }} />
            ))}
          </span>
          <span className="text-[9px] text-white/55">0:12</span>
        </div>

        <div className="bubble out overflow-hidden !p-1.5" data-bubble>
          <img
            src="/app/post-coast.avif"
            alt=""
            width={150}
            height={112}
            loading="lazy"
            className="h-[112px] w-[150px] rounded-[11px] object-cover"
          />
          <span className="meta pr-1">21:05</span>
        </div>

        <div className="bubble in" data-bubble>
          Harika, o zaman görüşürüz.
        </div>
      </div>

      <div className="flex items-center gap-2 px-3 pt-2 pb-4">
        <span className="grid h-8 w-8 shrink-0 place-items-center rounded-full bg-white/8 text-white/70">
          <Plus size={14} />
        </span>
        <span className="flex-1 rounded-full border border-white/8 bg-white/6 px-3 py-2 text-[10.5px] text-white/70">
          Mesaj yaz…
        </span>
        <span className="grid h-8 w-8 shrink-0 place-items-center rounded-full bg-linear-to-br from-cyan to-sky text-ink">
          <Mic size={14} />
        </span>
      </div>
    </>
  );
}
