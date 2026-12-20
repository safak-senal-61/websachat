import { Mic, PhoneOff, SwitchCamera, Video } from "lucide-react";
import { Avatar } from "./PhoneFrame";

export default function VideoScreen() {
  return (
    <div className="relative flex h-full flex-col bg-[#070f1b]">
      <div className="scr-status relative z-10">
        <span>9:41</span>
        <span className="bars" aria-hidden="true">
          <i style={{ height: 4 }} />
          <i style={{ height: 6 }} />
          <i style={{ height: 8 }} />
          <i style={{ height: 10 }} />
        </span>
      </div>

      <div className="relative mx-3 flex-1 overflow-hidden rounded-[20px] border border-white/10 bg-[radial-gradient(120%_90%_at_20%_0%,#1d4e86_0%,#0c1f38_55%,#071120_100%)]">
        <div className="absolute inset-0 grid place-items-center">
          <div className="flex flex-col items-center gap-2">
            <Avatar name="Duru" tone="cyan" size={72} ring />
            <b className="text-[12.5px]">Duru</b>
            <span className="rounded-full bg-black/40 px-2 py-0.5 text-[8.5px] text-white/70 backdrop-blur">
              Görüntülü görüşme
            </span>
          </div>
        </div>

        <div className="absolute top-2.5 right-2.5 flex flex-col gap-1.5">
          <div className="grid h-[62px] w-[46px] place-items-center rounded-xl border border-white/15 bg-[#122a47]/90">
            <Avatar name="Emre" tone="amber" size={26} />
          </div>
          <div className="grid h-[62px] w-[46px] place-items-center rounded-xl border border-white/15 bg-[#122a47]/90">
            <Avatar name="Selin" tone="pink" size={26} />
          </div>
        </div>

        <div className="absolute bottom-2.5 left-2.5 flex items-center gap-1.5 rounded-xl border border-white/15 bg-black/45 py-1 pr-2.5 pl-1 backdrop-blur">
          <Avatar name="Sen" tone="lime" size={22} />
          <span className="text-[9px] font-semibold">Sen</span>
        </div>
      </div>

      <div className="flex items-center justify-center gap-3.5 px-4 pt-3 pb-5">
        <span className="grid h-10 w-10 place-items-center rounded-full bg-white/10 text-white">
          <Mic size={16} />
        </span>
        <span className="grid h-10 w-10 place-items-center rounded-full bg-white/10 text-white">
          <Video size={16} />
        </span>
        <span className="grid h-10 w-10 place-items-center rounded-full bg-white/10 text-white">
          <SwitchCamera size={16} />
        </span>
        <span className="grid h-10 w-10 place-items-center rounded-full bg-[#ff4d6d] text-white">
          <PhoneOff size={16} />
        </span>
      </div>
    </div>
  );
}
