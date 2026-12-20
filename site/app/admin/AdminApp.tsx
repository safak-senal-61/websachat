"use client";

import { useEffect, useState } from "react";
import type { ReactNode } from "react";
import {
  Activity,
  BarChart3,
  Bell,
  Cloud,
  Flag,
  Gamepad2,
  LayoutDashboard,
  LogOut,
  Menu,
  MessageSquare,
  Mic,
  Radio,
  ScrollText,
  Search,
  Settings,
  ShieldAlert,
  Users,
  UsersRound,
  Wallet,
  X,
} from "lucide-react";
import type { ModuleKey } from "./data";
import { cx } from "./ui";
import {
  Analytics,
  AuditLog,
  Flags,
  Games,
  Messages,
  Moderation,
  Notifications,
  Overview,
  Rooms,
  SettingsPanel,
  Team,
  UsersPanel,
  WalletPanel,
} from "./modules";
import { AgoraUsagePanel } from "./modules3";
import { CloudflarePanel } from "./modules4";
import AuthGate from "./AuthGate";
import { logout } from "./auth";
import { loadAdminData, onSaveState, type SaveState } from "./store";

type NavItem = {
  key: ModuleKey;
  label: string;
  icon: ReactNode;
  badge?: string;
};

const NAV: { group: string; items: NavItem[] }[] = [
  {
    group: "Genel",
    items: [
      { key: "overview", label: "Genel Bakış", icon: <LayoutDashboard size={16} /> },
      { key: "analytics", label: "Analitik", icon: <BarChart3 size={16} /> },
    ],
  },
  {
    group: "Topluluk",
    items: [
      { key: "users", label: "Kullanıcılar", icon: <Users size={16} /> },
      { key: "agora", label: "Agora Kullanımı", icon: <Mic size={16} /> },
      {
        key: "moderation",
        label: "Moderasyon",
        icon: <ShieldAlert size={16} />,
      },
      { key: "rooms", label: "Odalar & Yayın", icon: <Radio size={16} /> },
      { key: "messages", label: "Mesaj İzleme", icon: <MessageSquare size={16} /> },
      { key: "games", label: "Parti Oyunları", icon: <Gamepad2 size={16} /> },
    ],
  },
  {
    group: "Gelir",
    items: [{ key: "wallet", label: "Cüzdan & Hediyeler", icon: <Wallet size={16} /> }],
  },
  {
    group: "İletişim",
    items: [{ key: "notifications", label: "Bildirimler", icon: <Bell size={16} /> }],
  },
  {
    group: "Sistem",
    items: [
      { key: "flags", label: "Feature Flags", icon: <Flag size={16} /> },
      { key: "audit", label: "Denetim Kaydı", icon: <ScrollText size={16} /> },
      { key: "team", label: "Ekip & Roller", icon: <UsersRound size={16} /> },
      { key: "cloudflare", label: "Cloudflare", icon: <Cloud size={16} /> },
      { key: "settings", label: "Ayarlar", icon: <Settings size={16} /> },
    ],
  },
];

const TITLES: Record<ModuleKey, string> = {
  overview: "Genel Bakış",
  analytics: "Analitik",
  users: "Kullanıcılar",
  agora: "Agora Kullanımı",
  moderation: "Moderasyon",
  rooms: "Odalar & Yayın",
  messages: "Mesaj İzleme",
  games: "Parti Oyunları",
  wallet: "Cüzdan & Hediyeler",
  notifications: "Bildirimler",
  flags: "Feature Flags",
  audit: "Denetim Kaydı",
  team: "Ekip & Roller",
  settings: "Ayarlar",
  cloudflare: "Cloudflare",
};

function Brand() {
  return (
    <div className="flex items-center gap-2.5 px-5 py-5">
      <span className="grid h-9 w-9 place-items-center rounded-[10px] bg-paper">
        <img
          src="/brand/logo.png"
          alt=""
          width={24}
          height={22}
          className="h-[22px] w-[24px] object-contain"
        />
      </span>
      <div className="leading-tight">
        <b className="block font-display text-[15px] font-bold tracking-[-0.02em] text-paper">
          websachat
        </b>
        <span className="font-mono text-[9px] tracking-[0.16em] text-mist uppercase">
          Yönetim paneli
        </span>
      </div>
    </div>
  );
}

function Sidebar({
  active,
  go,
  onClose,
}: {
  active: ModuleKey;
  go: (key: ModuleKey) => void;
  onClose?: () => void;
}) {
  return (
    <div className="flex h-full flex-col">
      <div className="flex items-center justify-between">
        <Brand />
        {onClose && (
          <button
            type="button"
            onClick={onClose}
            aria-label="Menüyü kapat"
            className="mr-4 grid h-9 w-9 place-items-center rounded-lg border border-white/10 text-paper/70 lg:hidden"
          >
            <X size={16} />
          </button>
        )}
      </div>

      <nav className="flex-1 overflow-y-auto px-3 pb-4" aria-label="Yönetim menüsü">
        {NAV.map((group) => (
          <div key={group.group} className="mb-5">
            <p className="px-2 pb-2 font-mono text-[9px] tracking-[0.18em] text-mist/70 uppercase">
              {group.group}
            </p>
            <ul className="grid gap-0.5">
              {group.items.map((item) => {
                const isActive = active === item.key;
                return (
                  <li key={item.key}>
                    <button
                      type="button"
                      onClick={() => go(item.key)}
                      aria-current={isActive ? "page" : undefined}
                      className={cx(
                        "group flex w-full items-center gap-2.5 rounded-xl px-2.5 py-2 text-left text-[13px] font-medium transition-colors",
                        isActive
                          ? "bg-cyan/12 text-paper ring-1 ring-cyan/20"
                          : "text-mist hover:bg-white/5 hover:text-paper",
                      )}
                    >
                      <span
                        className={cx(
                          "grid h-7 w-7 shrink-0 place-items-center rounded-lg border",
                          isActive
                            ? "border-cyan/30 bg-cyan/10 text-cyan"
                            : "border-white/8 bg-white/[0.03] text-mist group-hover:text-paper/80",
                        )}
                      >
                        {item.icon}
                      </span>
                      <span className="truncate">{item.label}</span>
                      {item.badge && (
                        <span className="ml-auto rounded-full bg-[#ff6b6b]/15 px-1.5 py-0.5 font-mono text-[9.5px] font-bold text-[#ff9a9a]">
                          {item.badge}
                        </span>
                      )}
                    </button>
                  </li>
                );
              })}
            </ul>
          </div>
        ))}
      </nav>

      <div className="border-t border-white/8 p-3">
        <button
          type="button"
          onClick={() => go("cloudflare")}
          className="w-full rounded-xl border border-white/8 bg-white/[0.03] p-3 text-left"
        >
          <span className="font-mono text-[9.5px] tracking-[0.12em] text-cyan uppercase">Cloudflare</span>
          <span className="mt-1.5 block text-[11px] leading-snug text-mist">
            Alan adı, Pages ve Workers bağlantısını yönetin.
          </span>
        </button>
      </div>
    </div>
  );
}

const renderers: Record<ModuleKey, (go: (key: ModuleKey) => void) => ReactNode> = {
  overview: (go) => <Overview go={go} />,
  analytics: () => <Analytics />,
  users: () => <UsersPanel />,
  agora: () => <AgoraUsagePanel />,
  moderation: () => <Moderation />,
  rooms: () => <Rooms />,
  messages: () => <Messages />,
  games: () => <Games />,
  wallet: () => <WalletPanel />,
  notifications: () => <Notifications />,
  flags: () => <Flags />,
  audit: () => <AuditLog />,
  team: () => <Team />,
  settings: () => <SettingsPanel />,
  cloudflare: () => <CloudflarePanel />,
};

export default function AdminApp() {
  const [active, setActive] = useState<ModuleKey>("overview");
  const [open, setOpen] = useState(false);
  const [load, setLoad] = useState<"loading" | "ready" | "error">("loading");
  const [loadError, setLoadError] = useState("");
  const [version, setVersion] = useState(0);
  const [save, setSave] = useState<{ state: SaveState; message?: string }>({ state: "idle" });

  useEffect(() => {
    let alive = true;
    setLoad("loading");
    void loadAdminData().then((result) => {
      if (!alive) return;
      setLoadError(result.error ?? "");
      setLoad(result.ok ? "ready" : "error");
    });
    return () => {
      alive = false;
    };
  }, [version]);

  useEffect(() => onSaveState((state, message) => setSave({ state, message })), []);

  const go = (key: ModuleKey) => {
    setActive(key);
    setOpen(false);
    window.scrollTo({ top: 0 });
  };

  return (
    <AuthGate>
    <div className="min-h-screen bg-[#050c15] text-paper">
      <div className="flex">
        {/* Desktop sidebar */}
        <aside className="sticky top-0 hidden h-screen w-[252px] shrink-0 border-r border-white/8 bg-[#070f1a] lg:block">
          <Sidebar active={active} go={go} />
        </aside>

        {/* Mobile drawer */}
        {open && (
          <div className="fixed inset-0 z-50 lg:hidden">
            <button
              type="button"
              aria-label="Menüyü kapat"
              onClick={() => setOpen(false)}
              className="absolute inset-0 bg-black/60"
            />
            <div className="absolute top-0 bottom-0 left-0 w-[280px] border-r border-white/10 bg-[#070f1a]">
              <Sidebar active={active} go={go} onClose={() => setOpen(false)} />
            </div>
          </div>
        )}

        <div className="min-w-0 flex-1">
          <header className="sticky top-0 z-30 border-b border-white/8 bg-[#050c15]/95 backdrop-blur">
            <div className="flex h-[62px] items-center gap-3 px-4 sm:px-6">
              <button
                type="button"
                onClick={() => setOpen(true)}
                aria-label="Menüyü aç"
                className="grid h-9 w-9 place-items-center rounded-lg border border-white/10 text-paper/75 lg:hidden"
              >
                <Menu size={17} />
              </button>

              <div className="min-w-0">
                <p className="hidden font-mono text-[9px] tracking-[0.16em] text-mist/70 uppercase sm:block">
                  Yönetim / {TITLES[active]}
                </p>
                <h1 className="truncate font-display text-[15px] font-semibold tracking-[-0.01em]">
                  {TITLES[active]}
                </h1>
              </div>

              <div className="ml-auto flex items-center gap-2">
                <label className="hidden items-center gap-2 rounded-lg border border-white/10 bg-white/[0.03] px-3 py-2 md:flex">
                  <Search size={14} className="text-mist" />
                  <input
                    type="search"
                    placeholder="Kullanıcı, oda veya rapor ara"
                    aria-label="Panelde ara"
                    className="w-[220px] bg-transparent text-[12.5px] text-paper outline-none placeholder:text-mist/60"
                  />
                  <kbd className="rounded border border-white/12 px-1 font-mono text-[9px] text-mist">
                    ⌘K
                  </kbd>
                </label>

                <span className="hidden items-center gap-1.5 rounded-full border border-lime/20 bg-lime/8 px-2.5 py-1.5 font-mono text-[9.5px] tracking-[0.1em] text-lime uppercase sm:flex">
                  <Activity size={11} />
                  Oturum açık
                </span>

                <button
                  type="button"
                  aria-label="Bildirimler"
                  className="relative grid h-9 w-9 place-items-center rounded-lg border border-white/10 text-paper/75 hover:text-paper"
                >
                  <Bell size={16} />
                  <i className="absolute top-2 right-2 h-1.5 w-1.5 rounded-full bg-cyan" />
                </button>

                <button
                  type="button"
                  onClick={() => {
                    logout();
                    window.location.href = "/admin/giris";
                  }}
                  aria-label="Oturumdan çık"
                  className="grid h-9 w-9 place-items-center rounded-lg border border-white/10 text-paper/75 hover:text-paper"
                >
                  <LogOut size={15} />
                </button>
              </div>
            </div>
          </header>

          <main className="px-4 py-6 sm:px-6 lg:px-8">
            {load === "loading" && (
              <p className="py-16 text-center font-mono text-[10px] tracking-[0.2em] text-mist uppercase">
                veriler yükleniyor
              </p>
            )}
            {load === "error" && active !== "cloudflare" && (
              <div className="mx-auto max-w-md py-12 text-center">
                <p className="font-display text-[15px] font-semibold text-paper">Veriler yüklenemedi</p>
                <p className="mt-1 text-[12px] leading-relaxed break-words text-mist">
                  Yönetim API'sine ulaşılamadı ({loadError}). Cloudflare Access oturumunuz bitmiş olabilir; sayfayı yenileyin.
                </p>
                <button
                  type="button"
                  onClick={() => setVersion((v) => v + 1)}
                  className="mt-4 rounded-xl border border-white/12 px-4 py-2 text-[12px] font-semibold text-paper"
                >
                  Yeniden dene
                </button>
              </div>
            )}
            {(load === "ready" || (load === "error" && active === "cloudflare")) && (
              <div key={`${active}-${version}`}>{renderers[active](go)}</div>
            )}
            <p className="mt-10 border-t border-white/8 pt-4 font-mono text-[9.5px] tracking-[0.1em] text-mist uppercase">
              Websachat yönetim paneli
              {save.state === "saving" && " · kaydediliyor"}
              {save.state === "error" && ` · kaydedilemedi (${save.message})`}
            </p>
          </main>
        </div>
      </div>
    </div>
    </AuthGate>
  );
}
