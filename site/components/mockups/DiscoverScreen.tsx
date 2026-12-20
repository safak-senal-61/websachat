import {
  Bell,
  Compass,
  Gamepad2,
  Home,
  MessageCircle,
  Search,
  User,
} from "lucide-react";

export default function DiscoverScreen() {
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
          <div className="flex items-center gap-2">
            <span className="grid h-7 w-7 place-items-center rounded-[9px] bg-paper">
              <img
                src="/brand/logo.png"
                alt=""
                className="h-5 w-5 object-contain"
              />
            </span>
            <b className="font-display text-[15px] tracking-tight">Keşfet</b>
          </div>
          <div className="flex gap-1.5 text-white/70">
            <span className="grid h-7 w-7 place-items-center rounded-full bg-white/8">
              <Search size={13} />
            </span>
            <span className="grid h-7 w-7 place-items-center rounded-full bg-white/8">
              <Bell size={13} />
            </span>
          </div>
        </div>

        <div className="flex gap-1.5 overflow-hidden">
          <span className="scr-chip on">Senin için</span>
          <span className="scr-chip">Müzik</span>
          <span className="scr-chip">Sohbet</span>
          <span className="scr-chip">Oyun</span>
        </div>

        <div className="scr-room-card h-[170px]">
          <img src="/app/room-night.webp" alt="" loading="lazy" />
          <div className="absolute inset-0 bg-linear-to-t from-[#050b14] via-[#050b14]/25 to-transparent" />
          <div className="absolute inset-x-0 top-0 flex items-center justify-between p-2.5">
            <span className="pill-live">
              <i />
              CANLI
            </span>
            <span className="rounded-full bg-black/45 px-2 py-0.5 text-[8.5px] font-semibold backdrop-blur">
              Müzik
            </span>
          </div>
          <div className="absolute inset-x-0 bottom-0 p-2.5">
            <b className="block text-[13px] font-bold">Gece Frekansı</b>
            <div className="mt-0.5 flex items-center justify-between text-[9px] text-white/65">
              <span>Oda · Seviye 07</span>
              <span className="eq text-cyan" aria-hidden="true">
                {Array.from({ length: 9 }).map((_, i) => (
                  <i key={i} style={{ animationDelay: `${(i % 5) * 0.12}s` }} />
                ))}
              </span>
            </div>
          </div>
        </div>

        <div className="grid grid-cols-2 gap-2">
          <div className="scr-room-card h-[114px]">
            <img src="/app/room-city.webp" alt="" loading="lazy" />
            <div className="absolute inset-0 bg-linear-to-t from-[#050b14] via-transparent to-transparent" />
            <div className="absolute inset-x-0 bottom-0 p-2">
              <b className="block text-[10.5px] font-bold">Şehrin Sesi</b>
              <span className="text-[8.5px] text-white/60">Sohbet · Oda</span>
            </div>
          </div>
          <div className="scr-room-card h-[114px]">
            <img src="/app/room-studio.webp" alt="" loading="lazy" />
            <div className="absolute inset-0 bg-linear-to-t from-[#050b14] via-transparent to-transparent" />
            <div className="absolute inset-x-0 bottom-0 p-2">
              <b className="block text-[10.5px] font-bold">Stüdyo Gecesi</b>
              <span className="text-[8.5px] text-white/60">Müzik · Yayın</span>
            </div>
          </div>
          <div className="scr-room-card h-[114px] bg-linear-to-br from-[#1f7fff] to-[#0b1b30]">
            <div className="absolute inset-0 bg-linear-to-t from-[#050b14]/70 via-transparent to-transparent" />
            <span className="absolute top-2 right-2 grid h-6 w-6 place-items-center rounded-full bg-lime/90 text-ink">
              <Gamepad2 size={12} />
            </span>
            <div className="absolute inset-x-0 bottom-0 p-2">
              <b className="block text-[10.5px] font-bold">Oyun Gecesi</b>
              <span className="text-[8.5px] text-white/70">Oyun · Oda</span>
            </div>
          </div>
          <div className="scr-room-card h-[114px]">
            <img src="/app/post-paper.webp" alt="" loading="lazy" />
            <div className="absolute inset-0 bg-linear-to-t from-[#050b14] via-transparent to-transparent" />
            <div className="absolute inset-x-0 bottom-0 p-2">
              <b className="block text-[10.5px] font-bold">Sabah Kahvesi</b>
              <span className="text-[8.5px] text-white/60">Sohbet · Oda</span>
            </div>
          </div>
        </div>
      </div>

      <div className="scr-tabbar">
        <span>
          <Home size={15} />
          Akış
        </span>
        <span className="on">
          <Compass size={15} />
          Keşfet
        </span>
        <span>
          <span className="-mt-3 grid h-8 w-8 place-items-center rounded-full bg-linear-to-br from-cyan to-sky text-ink shadow-[0_6px_16px_rgba(31,211,242,.45)]">
            <span className="text-[17px] leading-none font-bold">+</span>
          </span>
          Oda
        </span>
        <span>
          <MessageCircle size={15} />
          Mesaj
        </span>
        <span>
          <User size={15} />
          Profil
        </span>
      </div>
    </>
  );
}
