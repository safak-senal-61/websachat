"use client";

import { useEffect, useMemo, useState } from "react";
import type { ReactNode } from "react";
import {
  ArrowUpRight,
  MessageSquare,
  Radio,
  ShieldAlert,
  UserPlus,
  Users,
  Wallet,
} from "lucide-react";
import {
  MEMBERS,
  REPORTS,
  ROOMS,
  SERIES,
  type Member,
  type ModuleKey,
  type Report,
  type Severity,
} from "./data";
import {
  AreaChart,
  Badge,
  downloadCsv,
  Bars,
  Chip,
  Kpi,
  MiniAction,
  Panel,
  SectionHead,
  cx,
  EmptyState,
  tableCx,
  tdCx,
  thCx,
} from "./ui";
import { moderationAppeals, reviewModerationAppeal, saveRecord } from "./store";
import { useQueueStream } from "./live";
import {
  bandLabel,
  classify,
  repeatDecision,
  type RiskBand,
} from "../../lib/moderation";

const nf = (n: number) => n.toLocaleString("tr-TR");

const bandTone: Record<RiskBand, "red" | "amber" | "neutral" | "green"> = {
  critical: "red",
  high: "amber",
  review: "neutral",
  low: "green",
};

const severityTone: Record<Severity, "red" | "amber" | "neutral"> = {
  high: "red",
  medium: "amber",
  low: "neutral",
};

/* ------------------------------- Overview ------------------------------ */

const LIVE: { icon: ReactNode; text: string; time: string; tone: string }[] = [];

const HEALTH: { name: string; value: string; status: string }[] = [];

export function Overview({ go }: { go: (key: ModuleKey) => void }) {
  const [range, setRange] = useState<"7g" | "14g" | "30g">("30g");
  const data = useMemo(() => {
    if (range === "7g") return SERIES.dau.slice(-7);
    if (range === "14g") return SERIES.dau.slice(-14);
    return SERIES.dau;
  }, [range]);

  return (
    <div className="grid gap-6">
      <SectionHead
        title="Genel Bakış"
        sub="Bugünün trafiği, topluluk sağlığı ve bekleyen işler tek ekranda."
        action={
          <div className="flex gap-1.5">
            {(["7g", "14g", "30g"] as const).map((r) => (
              <Chip key={r} active={range === r} onClick={() => setRange(r)}>
                {r}
              </Chip>
            ))}
          </div>
        }
      />

      <div className="grid grid-cols-2 gap-3 xl:grid-cols-6">
        <Kpi label="Günlük aktif" value="—" icon={<Users size={15} />} />
        <Kpi label="Yeni kayıt" value="—" icon={<UserPlus size={15} />} />
        <Kpi label="Aktif oda" value="—" icon={<Radio size={15} />} />
        <Kpi label="Mesaj / dk" value="—" icon={<MessageSquare size={15} />} />
        <Kpi label="Açık rapor" value="—" icon={<ShieldAlert size={15} />} />
        <Kpi label="Günlük gelir" value="—" icon={<Wallet size={15} />} />
      </div>

      <div className="grid gap-4 xl:grid-cols-[1.55fr_1fr]">
        <Panel
          title="Günlük aktif kullanıcı"
          sub={`Son ${range.replace("g", " gün")} · tekil kullanıcı`}
          action={<Badge tone="cyan" dot>canlı</Badge>}
        >
          <AreaChart data={data} id="dau" />
          <div className="mt-4 grid grid-cols-3 gap-3 border-t border-white/8 pt-3">
            {[
              { k: "Ortalama oturum", v: "14 dk 20 sn" },
              { k: "Yeni / geri dönen", v: "38% / 62%" },
              { k: "iOS payı", v: "19%" },
            ].map((s) => (
              <div key={s.k}>
                <p className="font-mono text-[9px] tracking-[0.12em] text-mist uppercase">{s.k}</p>
                <p className="mt-1 text-[14px] font-semibold">{s.v}</p>
              </div>
            ))}
          </div>
        </Panel>

        <div className="grid gap-4">
          <Panel title="Canlı aktivite" action={<Badge tone="green" dot>akış</Badge>}>
            <ul className="grid gap-2.5">
              {LIVE.map((item) => (
                <li key={item.text} className="flex items-start gap-2.5 text-[12px]">
                  <span className={cx("mt-0.5 shrink-0", item.tone)}>{item.icon}</span>
                  <span className="min-w-0 text-paper/80">{item.text}</span>
                  <span className="ml-auto shrink-0 font-mono text-[9.5px] text-mist">{item.time}</span>
                </li>
              ))}
            </ul>
          </Panel>

          <Panel title="Sistem durumu">
            <ul className="grid gap-2">
              {HEALTH.map((h) => (
                <li key={h.name} className="flex items-center gap-2 text-[12px]">
                  <i
                    className={cx(
                      "h-1.5 w-1.5 rounded-full",
                      h.status === "ok" ? "bg-lime" : "bg-amber-300",
                    )}
                  />
                  <span className="text-paper/75">{h.name}</span>
                  <span className="ml-auto font-mono text-[10.5px] text-mist">{h.value}</span>
                </li>
              ))}
            </ul>
          </Panel>
        </div>
      </div>

      <div className="grid gap-4 lg:grid-cols-[1fr_1.3fr]">
        <Panel title="Bekleyen işler" sub="Bugün ele alınması gerekenler">
          <ul className="grid gap-2.5">
            {[
              { key: "moderation" as ModuleKey, label: "Yüksek öncelikli rapor", count: "2", tone: "text-[#ff9a9a]" },
              { key: "users" as ModuleKey, label: "Doğrulama bekleyen hesap", count: "2", tone: "text-cyan" },
              { key: "wallet" as ModuleKey, label: "Bekleyen ödeme", count: "1", tone: "text-amber-200" },
            ].map((t) => (
              <li key={t.label}>
                <button
                  type="button"
                  onClick={() => go(t.key)}
                  className="flex w-full items-center gap-3 rounded-xl border border-white/8 bg-white/[0.02] px-3 py-2.5 text-left transition-colors hover:border-white/20"
                >
                  <span className={cx("font-display text-[20px] font-semibold", t.tone)}>{t.count}</span>
                  <span className="text-[12.5px] text-paper/80">{t.label}</span>
                  <ArrowUpRight size={14} className="ml-auto text-mist" />
                </button>
              </li>
            ))}
          </ul>
        </Panel>

        <Panel title="En kalabalık odalar" action={<MiniAction onClick={() => go("rooms")}>Tümü</MiniAction>}>
          <div className="overflow-x-auto" tabIndex={0}>
            <table className={tableCx}>
              <thead>
                <tr>
                  <th className={thCx}>Oda</th>
                  <th className={thCx}>Kategori</th>
                  <th className={thCx}>Dinleyici</th>
                  <th className={thCx}>Süre</th>
                </tr>
              </thead>
              <tbody>
                {ROOMS.slice(0, 4).map((r) => (
                  <tr key={r.id}>
                    <td className={tdCx}>
                      <b className="font-semibold">{r.name}</b>
                      <span className="ml-1.5 font-mono text-[10px] text-mist">{r.host}</span>
                    </td>
                    <td className={tdCx}>{r.category}</td>
                    <td className={cx(tdCx, "font-mono")}>{r.listeners}</td>
                    <td className={cx(tdCx, "font-mono text-mist whitespace-nowrap")}>{r.duration}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </Panel>
      </div>
    </div>
  );
}

/* ------------------------------- Analytics ----------------------------- */

export function Analytics() {
  return (
    <div className="grid gap-6">
      <SectionHead title="Analitik" sub="Büyüme, elde tutma ve ülke dağılımı." />
      <div className="grid grid-cols-2 gap-3 xl:grid-cols-5">
        <Kpi label="Aylık aktif" value="—" />
        <Kpi label="Ortalama oturum" value="—" />
        <Kpi label="1. gün elde tutma" value="—" />
        <Kpi label="7. gün elde tutma" value="—" />
        <Kpi label="Bırakma oranı" value="—" />
      </div>

      <div className="grid gap-4 xl:grid-cols-[1.5fr_1fr]">
        <Panel title="Günlük mesaj hacmi" sub="Son 30 gün">
          <AreaChart data={SERIES.messages} id="msg" format={nf} />
        </Panel>
        <Panel title="Cihaz dağılımı" sub="Son 30 gün">
          <div className="mt-2">
            <Bars
              items={[
                { label: "Android", value: 72 },
                { label: "iOS", value: 19 },
                { label: "Web", value: 9 },
              ]}
              suffix="%"
            />
          </div>
          <div className="mt-5 border-t border-white/8 pt-4">
            <p className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">Dönüşüm hunisi</p>
            <div className="mt-3 grid gap-2.5">
              {[
                { step: "Kayıt ekranı", value: 100 },
                { step: "E-posta doğrulama", value: 78 },
                { step: "İlgi alanları", value: 61 },
                { step: "İlk mesaj", value: 44 },
                { step: "İlk oda katılımı", value: 29 },
              ].map((f) => (
                <div key={f.step} className="flex items-center gap-2">
                  <span className="w-[132px] shrink-0 text-[11.5px] text-paper/75">{f.step}</span>
                  <span className="h-1.5 flex-1 overflow-hidden rounded-full bg-white/6">
                    <span
                      className="block h-full rounded-full bg-gradient-to-r from-cyan to-sky"
                      style={{ width: `${f.value}%` }}
                    />
                  </span>
                  <span className="w-8 text-right font-mono text-[10px] text-mist">{f.value}%</span>
                </div>
              ))}
            </div>
          </div>
        </Panel>
      </div>

      <div className="grid gap-4 xl:grid-cols-[1.4fr_1fr]">
        <Panel title="Elde tutma kohortları" sub="Kayıt gününe göre, sonraki günlerde geri dönen kullanıcı yüzdesi">
          <div className="overflow-x-auto" tabIndex={0}>
            <table className="w-full border-collapse text-center">
              <thead>
                <tr>
                  <th className={cx(thCx, "text-left")}>Kohort</th>
                  {["G0", "G1", "G2", "G3", "G4", "G5", "G6"].map((d) => (
                    <th key={d} className={thCx}>{d}</th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {[
                  { cohort: "13 Ara", values: [100, 62, 48, 41, 36, 33, 31] },
                  { cohort: "14 Ara", values: [100, 64, 51, 43, 38, 34, 0] },
                  { cohort: "15 Ara", values: [100, 61, 47, 42, 37, 0, 0] },
                  { cohort: "16 Ara", values: [100, 66, 53, 45, 0, 0, 0] },
                  { cohort: "17 Ara", values: [100, 63, 49, 0, 0, 0, 0] },
                  { cohort: "18 Ara", values: [100, 67, 0, 0, 0, 0, 0] },
                  { cohort: "19 Ara", values: [100, 0, 0, 0, 0, 0, 0] },
                ].map((row) => (
                  <tr key={row.cohort}>
                    <td className={cx(tdCx, "text-left font-mono text-[11px] text-mist")}>{row.cohort}</td>
                    {row.values.map((v, i) => (
                      <td key={i} className="px-1 py-1">
                        {v ? (
                          <span
                            className="flex h-8 items-center justify-center rounded-md font-mono text-[10.5px] text-paper/90"
                            style={{ background: `rgba(31,211,242,${0.06 + (v / 100) * 0.62})` }}
                          >
                            {v}
                          </span>
                        ) : (
                          <span className="flex h-8 items-center justify-center text-mist/25">·</span>
                        )}
                      </td>
                    ))}
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </Panel>

        <Panel title="Ülkeler" sub="Aylık aktif kullanıcı payı">
          <Bars
            items={[
              { label: "Türkiye · 29.460", value: 61 },
              { label: "Almanya · 6.760", value: 14 },
              { label: "Hollanda · 4.340", value: 9 },
              { label: "Azerbaycan · 3.380", value: 7 },
              { label: "Diğer · 4.340", value: 9 },
            ]}
            suffix="%"
          />
        </Panel>
      </div>
    </div>
  );
}

/* -------------------------------- Users -------------------------------- */

const statusMeta: Record<Member["status"], { label: string; tone: "green" | "red" | "amber" }> = {
  active: { label: "Aktif", tone: "green" },
  suspended: { label: "Askıda", tone: "red" },
  pending: { label: "Beklemede", tone: "amber" },
};

export function UsersPanel() {
  const [list, setList] = useState<Member[]>(MEMBERS);
  const [query, setQuery] = useState("");
  const [filter, setFilter] = useState<"all" | Member["status"]>("all");
  const [selected, setSelected] = useState<string | null>(null);
  const [note, setNote] = useState("");
  const [checked, setChecked] = useState<string[]>([]);

  const rows = list.filter((m) => {
    const q = query.trim().toLowerCase();
    const matchQ =
      !q ||
      m.name.toLowerCase().includes(q) ||
      m.handle.toLowerCase().includes(q) ||
      m.email.toLowerCase().includes(q);
    const matchF = filter === "all" || m.status === filter;
    return matchQ && matchF;
  });

  const member = list.find((m) => m.id === selected) ?? null;

  const update = (id: string, patch: Partial<Member>) => {
    setList((prev) => prev.map((m) => (m.id === id ? { ...m, ...patch } : m)));
    void saveRecord("members", id, patch);
  };

  const bulk = (patch: Partial<Member>) => {
    setList((prev) =>
      prev.map((m) => (checked.includes(m.id) ? { ...m, ...patch } : m)),
    );
    checked.forEach((id) => void saveRecord("members", id, patch));
  };

  const allChecked = rows.length > 0 && rows.every((m) => checked.includes(m.id));
  const toggleAll = () =>
    setChecked(allChecked ? [] : rows.map((m) => m.id));
  const toggleOne = (id: string) =>
    setChecked((prev) =>
      prev.includes(id) ? prev.filter((x) => x !== id) : [...prev, id],
    );

  const exportCsv = () =>
    downloadCsv(
      `kullanicilar-${new Date().toISOString().slice(0, 10)}.csv`,
      rows.map((m) => ({
        id: m.id,
        ad: m.name,
        kullanici_adi: m.handle,
        eposta: m.email,
        durum: m.status,
        rol: m.role,
        cihaz: m.device,
        ulke: m.country,
        kayit: m.joined,
        son_gorulme: m.lastSeen,
        gonderi: m.posts,
        oda: m.rooms,
        rapor: m.reports,
      })),
    );

  return (
    <div className="grid gap-6">
      <SectionHead
        title="Kullanıcılar"
        sub={`${list.length} kayıt · ${list.filter((m) => m.status === "active").length} aktif`}
        action={
          <div className="flex items-center gap-2">
            <Badge tone="cyan">{rows.length} sonuç</Badge>
            <MiniAction onClick={exportCsv}>CSV indir</MiniAction>
          </div>
        }
      />

      <div className="flex flex-wrap items-center gap-2">
        <label className="flex min-w-[240px] flex-1 items-center gap-2 rounded-xl border border-white/10 bg-white/[0.03] px-3 py-2.5">
          <SearchIcon />
          <input
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Ad, kullanıcı adı veya e-posta ara"
            aria-label="Kullanıcı ara"
            className="w-full bg-transparent text-[13px] outline-none placeholder:text-mist/60"
          />
        </label>
        <div className="flex flex-wrap gap-1.5">
          {(
            [
              ["all", "Tümü"],
              ["active", "Aktif"],
              ["suspended", "Askıda"],
              ["pending", "Beklemede"],
            ] as const
          ).map(([key, label]) => (
            <Chip key={key} active={filter === key} onClick={() => setFilter(key)}>
              {label}
            </Chip>
          ))}
        </div>
      </div>

      {checked.length > 0 && (
        <div className="flex flex-wrap items-center gap-2 rounded-xl border border-cyan/25 bg-cyan/[0.07] px-3 py-2.5">
          <span className="text-[12.5px] font-semibold text-cyan">
            {checked.length} kullanıcı seçildi
          </span>
          <div className="ml-auto flex flex-wrap items-center gap-1.5">
            <MiniAction tone="danger" onClick={() => bulk({ status: "suspended" })}>
              Toplu askıya al
            </MiniAction>
            <MiniAction tone="good" onClick={() => bulk({ status: "active" })}>
              Toplu doğrula
            </MiniAction>
            <MiniAction onClick={() => setChecked([])}>Seçimi temizle</MiniAction>
          </div>
        </div>
      )}

      <Panel flush>
        <div className="overflow-x-auto" tabIndex={0}>
          <table className={tableCx}>
            <thead>
              <tr>
                <th className={cx(thCx, "w-8")}>
                  <input
                    type="checkbox"
                    aria-label="Tümünü seç"
                    checked={allChecked}
                    onChange={toggleAll}
                    className="h-3.5 w-3.5 accent-cyan"
                  />
                </th>
                <th className={thCx}>Kullanıcı</th>
                <th className={thCx}>Durum</th>
                <th className={cx(thCx, "hidden md:table-cell")}>Rol</th>
                <th className={cx(thCx, "hidden md:table-cell")}>Cihaz</th>
                <th className={cx(thCx, "hidden md:table-cell")}>Ülke</th>
                <th className={cx(thCx, "hidden md:table-cell")}>Kayıt</th>
                <th className={thCx}>Son görülme</th>
                <th className={thCx}>Rapor</th>
                <th className={thCx} />
              </tr>
            </thead>
            <tbody>
              {rows.map((m) => (
                <tr key={m.id} className="transition-colors hover:bg-white/[0.03]">
                  <td className={cx(tdCx, "w-8")}>
                    <input
                      type="checkbox"
                      aria-label={`${m.name} seç`}
                      checked={checked.includes(m.id)}
                      onChange={() => toggleOne(m.id)}
                      className="h-3.5 w-3.5 accent-cyan"
                    />
                  </td>
                  <td className={tdCx}>
                    <div className="flex items-center gap-2.5">
                      <span className="grid h-8 w-8 shrink-0 place-items-center rounded-full bg-gradient-to-br from-[#1b3a63] to-[#0a1728] text-[11px] font-bold text-cyan">
                        {m.name.slice(0, 1)}
                      </span>
                      <div className="min-w-0 leading-tight">
                        <b className="block truncate text-[12.5px] font-semibold">{m.name}</b>
                        <span className="font-mono text-[10px] text-mist">@{m.handle}</span>
                      </div>
                    </div>
                  </td>
                  <td className={tdCx}>
                    <Badge tone={statusMeta[m.status].tone} dot>
                      {statusMeta[m.status].label}
                    </Badge>
                  </td>
                  <td className={cx(tdCx, "hidden capitalize text-mist md:table-cell")}>{m.role}</td>
                  <td className={cx(tdCx, "hidden text-mist md:table-cell")}>{m.device}</td>
                  <td className={cx(tdCx, "hidden font-mono text-mist md:table-cell")}>{m.country}</td>
                  <td className={cx(tdCx, "hidden font-mono text-[11px] text-mist md:table-cell")}>{m.joined}</td>
                  <td className={cx(tdCx, "text-[11.5px] text-mist")}>{m.lastSeen}</td>
                  <td className={tdCx}>
                    <span
                      className={cx(
                        "font-mono text-[11.5px]",
                        m.reports > 0 ? "text-[#ff9a9a]" : "text-mist",
                      )}
                    >
                      {m.reports}
                    </span>
                  </td>
                  <td className={tdCx}>
                    <MiniAction
                      onClick={() => {
                        setSelected(m.id);
                        setNote(m.note ?? "");
                      }}
                    >
                      Aç
                    </MiniAction>
                  </td>
                </tr>
              ))}
              {rows.length === 0 && (
                <tr>
                  <td colSpan={10} className="px-3 py-10 text-center text-[12.5px] text-mist">
                    Bu filtreye uyan kullanıcı yok.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </Panel>

      {member && (
        <div className="fixed inset-0 z-50 flex justify-end">
          <button
            type="button"
            aria-label="Paneli kapat"
            onClick={() => setSelected(null)}
            className="absolute inset-0 bg-black/55"
          />
          <aside className="relative z-10 h-full w-full max-w-[420px] overflow-y-auto border-l border-white/10 bg-[#081221] p-5">
            <div className="flex items-start justify-between gap-3">
              <div className="flex items-center gap-3">
                <span className="grid h-11 w-11 place-items-center rounded-full bg-gradient-to-br from-[#1b3a63] to-[#0a1728] text-[14px] font-bold text-cyan">
                  {member.name.slice(0, 1)}
                </span>
                <div>
                  <h2 className="font-display text-[17px] font-semibold">{member.name}</h2>
                  <p className="font-mono text-[10.5px] text-mist">@{member.handle} · {member.id}</p>
                </div>
              </div>
              <button
                type="button"
                onClick={() => setSelected(null)}
                aria-label="Kapat"
                className="grid h-8 w-8 place-items-center rounded-lg border border-white/10 text-mist"
              >
                ×
              </button>
            </div>

            <div className="mt-4 flex flex-wrap gap-1.5">
              <Badge tone={statusMeta[member.status].tone} dot>
                {statusMeta[member.status].label}
              </Badge>
              <Badge tone="neutral">{member.role}</Badge>
              <Badge tone="neutral">{member.device}</Badge>
            </div>

            <dl className="mt-5 grid grid-cols-3 gap-2">
              {[
                ["Gönderi", String(member.posts)],
                ["Oda", String(member.rooms)],
                ["Rapor", String(member.reports)],
              ].map(([k, v]) => (
                <div key={k} className="rounded-xl border border-white/8 bg-white/[0.03] p-2.5 text-center">
                  <dd className="font-display text-[18px] font-semibold">{v}</dd>
                  <dt className="font-mono text-[9px] tracking-[0.1em] text-mist uppercase">{k}</dt>
                </div>
              ))}
            </dl>

            <dl className="mt-5 grid gap-2.5 text-[12.5px]">
              {[
                ["E-posta", member.email],
                ["Ülke", member.country],
                ["Kayıt", member.joined],
                ["Son görülme", member.lastSeen],
              ].map(([k, v]) => (
                <div key={k} className="flex items-center justify-between gap-3 border-b border-white/6 pb-2">
                  <dt className="text-mist">{k}</dt>
                  <dd className="truncate text-right text-paper/85">{v}</dd>
                </div>
              ))}
            </dl>

            <div className="mt-5">
              <label className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase" htmlFor="note">
                Yönetici notu
              </label>
              <textarea
                id="note"
                value={note}
                onChange={(e) => setNote(e.target.value)}
                rows={3}
                placeholder="Bu hesap hakkında not ekle"
                className="mt-1.5 w-full resize-none rounded-xl border border-white/10 bg-white/[0.03] p-3 text-[12.5px] outline-none placeholder:text-mist/50 focus:border-cyan/40"
              />
              <button
                type="button"
                onClick={() => update(member.id, { note })}
                className="mt-2 rounded-lg border border-cyan/25 bg-cyan/10 px-3 py-1.5 text-[11.5px] font-semibold text-cyan"
              >
                Notu kaydet
              </button>
            </div>

            <div className="mt-6 grid gap-2 border-t border-white/8 pt-4">
              <p className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">İşlemler</p>
              <MiniAction tone="good" onClick={() => update(member.id, { status: "active" })}>
                E-postayı doğrula / hesabı aktifleştir
              </MiniAction>
              <MiniAction tone="danger" onClick={() => update(member.id, { status: "suspended" })}>
                Hesabı askıya al
              </MiniAction>
              <MiniAction
                onClick={() =>
                  update(member.id, {
                    role: member.role === "member" ? "moderator" : "member",
                  })
                }
              >
                Rolü {member.role === "member" ? "moderatör yap" : "üyeye çevir"}
              </MiniAction>
            </div>
          </aside>
        </div>
      )}
    </div>
  );
}

function SearchIcon() {
  return (
    <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" className="shrink-0 text-mist" aria-hidden="true">
      <circle cx="11" cy="11" r="7" />
      <path d="m20 20-3.5-3.5" />
    </svg>
  );
}

/* ------------------------------ Moderation ----------------------------- */

type ModerationAppeal = {
  id: string;
  body: string;
  status: string;
  createdAt: string;
  category: string;
  severity: string;
  excerpt: string;
  handle: string;
  name: string;
  alertCreatedAt: string;
  waitMinutes: number;
  priorAlerts: number;
  violationScore: number;
};

const clockNow = () =>
  new Date().toLocaleTimeString("tr-TR", {
    hour: "2-digit",
    minute: "2-digit",
  });

export function Moderation() {
  const [items, setItems] = useState(REPORTS);
  const [sev, setSev] = useState<"all" | Severity>("all");
  const [paused, setPaused] = useState(false);
  const [incoming, setIncoming] = useState(0);
  const [aged, setAged] = useState<number[]>(REPORTS.map(() => 0));
  const [auto, setAuto] = useState(true);
  const [appeals, setAppeals] = useState<ModerationAppeal[]>([]);
  const [appealNotice, setAppealNotice] = useState<string | null>(null);

  useEffect(() => {
    void moderationAppeals()
      .then((data) => {
        if (Array.isArray(data?.items)) setAppeals(data.items as ModerationAppeal[]);
      })
      .catch(() => setAppealNotice("İtirazlar yüklenemedi."));
  }, []);

  const decideAppeal = async (id: string, status: "approved" | "rejected") => {
    const result = await reviewModerationAppeal(id, status, status === "approved" ? "İtiraz kabul edildi." : "İtiraz reddedildi.");
    if (!result || result.error) {
      setAppealNotice(String(result?.error ?? "İtiraz kaydedilemedi."));
      return;
    }
    setAppeals((prev) => prev.filter((appeal) => appeal.id !== id));
    setAppealNotice(status === "approved" ? "İtiraz kabul edildi." : "İtiraz reddedildi.");
    window.setTimeout(() => setAppealNotice(null), 4000);
  };

  // Yeni raporlar SSE akışından gelir; akış tanımlı değilse panel beklemede kalır.
  const streamStatus = useQueueStream((payload) => {
    if (paused) return;
    const candidate = (payload ?? {}) as Partial<Report>;
    if (!candidate.reason) return;
    setItems((prev) => [
      {
        id: candidate.id ?? `RPT-${9100 + prev.length}`,
        type: candidate.type ?? "Mesaj",
        target: candidate.target ?? "—",
        reason: candidate.reason ?? "",
        severity: candidate.severity ?? "low",
        reporter: candidate.reporter ?? "otomatik",
        time: candidate.time ?? clockNow(),
        excerpt: candidate.excerpt ?? "",
        status: "open",
      },
      ...prev,
    ]);
    setAged((prev) => [0, ...prev]);
    setIncoming((n) => n + 1);
  });

  // Gerçek zamanlı kuyruk: panel açıkken yeni raporlar akar, yaş sayacı artar.
  useEffect(() => {
    const tick = setInterval(() => {
      setAged((prev) => prev.map((v) => v + 1));
    }, 60000);
    return () => clearInterval(tick);
  }, []);


  const rows = items.filter((r) => sev === "all" || r.severity === sev);
  const open = items.filter((r) => r.status !== "resolved").length;

  const riskOf = (r: Report) => classify(`${r.reason} ${r.excerpt}`, r.severity);

  const bands = rows.reduce(
    (acc, r) => {
      acc[riskOf(r).band] += 1;
      return acc;
    },
    { critical: 0, high: 0, review: 0, low: 0 } as Record<RiskBand, number>,
  );

  // Tekrarlayan ihlal: kullanıcının geçmiş rapor sayısı + mevcut raporun risk bandı.
  const decisions = rows
    .filter((r) => r.status !== "resolved")
    .map((r) => {
      const cls = riskOf(r);
      const handle = r.target.startsWith("@") ? r.target.slice(1) : null;
      const member = handle ? MEMBERS.find((m) => m.handle === handle) : null;
      const criticalCount = cls.band === "critical" ? 1 : 0;
      const highCount = (member?.reports ?? 0) + (cls.band === "high" ? 1 : 0);
      return {
        id: r.id,
        target: r.target,
        cls,
        decision: repeatDecision(criticalCount, highCount),
      };
    })
    .filter((d) => d.decision.suspend || d.cls.band === "critical")
    .slice(0, 4);

  const setStatus = (id: string, status: ReportStatus) => {
    setItems((prev) => prev.map((r) => (r.id === id ? { ...r, status } : r)));
    void saveRecord("reports", id, { status });
  };

  return (
    <div className="grid gap-6">
      <SectionHead
        title="Moderasyon"
        sub="Rapor kuyruğu. Yüksek öncelikli içerikler önce gösterilir."
        action={
          <div className="flex items-center gap-2">
            <Badge tone={open > 0 ? "red" : "green"} dot>
              {open} açık rapor
            </Badge>
            <button
              type="button"
              onClick={() => setPaused((v) => !v)}
              disabled={streamStatus === "unconfigured"}
              className={cx(
                "flex items-center gap-1.5 rounded-full border px-2.5 py-1 font-mono text-[10px] tracking-[0.08em] uppercase transition-colors disabled:opacity-60",
                streamStatus === "live" && !paused
                  ? "border-lime/35 bg-lime/10 text-lime"
                  : streamStatus === "error"
                    ? "border-[#ff6b6b]/35 bg-[#ff6b6b]/10 text-[#ff9a9a]"
                    : "border-white/12 text-mist",
              )}
              aria-pressed={!paused}
              title={
                streamStatus === "unconfigured"
                  ? "Canlı akış için NEXT_PUBLIC_ADMIN_STREAM tanımlanmalı"
                  : undefined
              }
            >
              <span
                className={cx(
                  "h-1.5 w-1.5 rounded-full",
                  streamStatus === "live" && !paused ? "animate-pulse bg-lime" : "bg-mist",
                )}
              />
              {streamStatus === "unconfigured"
                ? "akış kapalı"
                : streamStatus === "connecting"
                  ? "bağlanıyor"
                  : streamStatus === "error"
                    ? "bağlantı hatası"
                    : paused
                      ? "duraklatıldı"
                      : "canlı"}
            </button>
          </div>
        }
      />

      {appeals.length > 0 && (
        <Panel
          title="Kullanıcı itirazları"
          sub="İtirazları incele; kabul edilen kayıt kullanıcı geçmişinde kapatılır."
        >
          <div className="grid gap-3">
            {appealNotice && (
              <p className="rounded-xl border border-cyan/25 bg-cyan/[0.07] px-3 py-2 text-[11.5px] text-cyan">
                {appealNotice}
              </p>
            )}
            {appeals.map((appeal) => (
              <article key={appeal.id} className="rounded-xl border border-white/8 bg-white/[0.025] p-3">
                <div className="flex flex-wrap items-center gap-2">
                  <Badge tone="amber">{appeal.category}</Badge>
                  <Badge tone={appeal.waitMinutes >= 180 ? "red" : appeal.waitMinutes >= 60 ? "amber" : "neutral"}>
                    yanıt {appeal.waitMinutes} dk
                  </Badge>
                  {appeal.violationScore >= 6 && (
                    <Badge tone={appeal.violationScore >= 15 ? "red" : "amber"}>
                      tekrar puanı {appeal.violationScore}
                    </Badge>
                  )}
                  <span className="font-mono text-[10.5px] text-mist">@{appeal.handle}</span>
                  <span className="ml-auto text-[10.5px] text-mist">{appeal.name}</span>
                </div>
                <p className="mt-2 text-[12px] text-paper/75">{appeal.excerpt}</p>
                <p className="mt-2 rounded-lg bg-[#0a1524] px-3 py-2 text-[12px] text-cyan">{appeal.body}</p>
                <div className="mt-3 flex flex-wrap gap-2">
                  <button
                    type="button"
                    onClick={() => void decideAppeal(appeal.id, "approved")}
                    className="rounded-lg border border-lime/30 bg-lime/10 px-3 py-1.5 text-[11.5px] font-semibold text-lime"
                  >
                    İtirazı kabul et
                  </button>
                  <button
                    type="button"
                    onClick={() => void decideAppeal(appeal.id, "rejected")}
                    className="rounded-lg border border-red-300/25 bg-red-300/[0.07] px-3 py-1.5 text-[11.5px] font-semibold text-red-200"
                  >
                    Reddet
                  </button>
                </div>
              </article>
            ))}
          </div>
        </Panel>
      )}

      <div className="grid gap-4 xl:grid-cols-[1.6fr_1fr]">
        <div className="grid gap-3">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <div className="flex flex-wrap gap-1.5">
            {(
              [
                ["all", "Tümü"],
                ["high", "Yüksek"],
                ["medium", "Orta"],
                ["low", "Düşük"],
              ] as const
            ).map(([k, label]) => (
              <Chip key={k} active={sev === k} onClick={() => setSev(k)}>
                {label}
              </Chip>
              ))}
            </div>
            <p className="font-mono text-[10px] text-mist">
              {incoming > 0
                ? `bu oturumda ${incoming} yeni rapor geldi`
                : streamStatus === "live"
                  ? "kuyruk canlı dinleniyor"
                  : "canlı akış bekleniyor"}
            </p>
          </div>

          {rows.length === 0 && (
            <EmptyState
              title="Moderasyon kuyruğu boş"
              body="Canlı akıştan rapor geldiğinde burada listelenir. Akış adresi tanımlanana kadar kuyruk beklemede kalır."
            />
          )}

          {rows.map((r) => (
            <article
              key={r.id}
              className={cx(
                "rounded-2xl border bg-[#0a1524]/80 p-4",
                r.status === "resolved" ? "border-white/6 opacity-60" : "border-white/8",
              )}
            >
              <div className="flex flex-wrap items-center gap-2">
                <Badge tone={severityTone[r.severity]} dot>
                  {r.severity === "high" ? "yüksek" : r.severity === "medium" ? "orta" : "düşük"}
                </Badge>
                <Badge tone="neutral">{r.type}</Badge>
                <span className="font-mono text-[10.5px] text-mist">{r.id}</span>
                <span
                  className="ml-auto flex items-center gap-1.5"
                  title={riskOf(r)
                    .signals.slice(0, 3)
                    .map((s) => `${s.label} +${s.weight}`)
                    .join(" · ")}
                >
                  <Badge tone={bandTone[riskOf(r).band]}>
                    risk {riskOf(r).score}
                  </Badge>
                  <span className="font-mono text-[10px] text-mist">{r.time}</span>
                </span>
              </div>

              <h3 className="mt-3 text-[13.5px] font-semibold text-paper">
                {r.target} · {r.reason}
              </h3>
              <p className="mt-1.5 rounded-xl border border-white/6 bg-black/20 px-3 py-2 text-[12.5px] leading-relaxed text-paper/70">
                {r.excerpt}
              </p>
              <p className="mt-2 font-mono text-[10px] text-mist">
                Bildiren: {r.reporter} · Durum:{" "}
                {r.status === "resolved" ? "çözüldü" : r.status === "reviewing" ? "inceleniyor" : "açık"}
              </p>

              {r.status !== "resolved" && (
                <div className="mt-3 flex flex-wrap gap-2">
                  <MiniAction tone="good" onClick={() => setStatus(r.id, "resolved")}>
                    İçeriği kaldır
                  </MiniAction>
                  <MiniAction onClick={() => setStatus(r.id, "reviewing")}>İncelemeye al</MiniAction>
                  <MiniAction onClick={() => setStatus(r.id, "resolved")}>Raporu kapat</MiniAction>
                </div>
              )}
            </article>
          ))}
        </div>

        <div className="grid content-start gap-4">
          <Panel title="Kuyruk özeti">
            <div className="grid gap-3">
              {[
                ["Mesaj", items.filter((r) => r.type === "Mesaj").length],
                ["Oda", items.filter((r) => r.type === "Oda").length],
                ["Gönderi", items.filter((r) => r.type === "Gönderi").length],
                ["Profil", items.filter((r) => r.type === "Profil").length],
                ["Yayın", items.filter((r) => r.type === "Yayın").length],
              ].map(([label, count]) => (
                <div key={String(label)} className="flex items-center justify-between text-[12px]">
                  <span className="text-paper/75">{label}</span>
                  <span className="font-mono text-[11px] text-mist">{count}</span>
                </div>
              ))}
            </div>
          </Panel>

          <Panel title="Yanıt süresi">
            <div className="flex items-end gap-2">
              <b className="font-display text-[30px] leading-none font-semibold">18 dk</b>
              <span className="mb-1 font-mono text-[10.5px] text-lime">hedefin altında</span>
            </div>
            <p className="mt-2 text-[11.5px] text-mist">Yüksek öncelikli raporlarda ortalama ilk yanıt süresi.</p>
            <div className="mt-4 grid gap-2 border-t border-white/8 pt-3 text-[11.5px]">
              <div className="flex justify-between"><span className="text-mist">Hedef</span><span>30 dk</span></div>
              <div className="flex justify-between"><span className="text-mist">Bugün kapatılan</span><span>12</span></div>
              <div className="flex justify-between"><span className="text-mist">Otomatik gizlenen</span><span>3</span></div>
            </div>
          </Panel>

          <Panel
            title="Otomatik sınıflandırma"
            sub="Rapor metni puana çevrilir; eşik üstü içerik otomatik işlenir."
            action={
              <button
                type="button"
                onClick={() => setAuto((v) => !v)}
                aria-pressed={auto}
                className={cx(
                  "rounded-full border px-2.5 py-1 font-mono text-[9.5px] tracking-[0.08em] uppercase transition-colors",
                  auto
                    ? "border-lime/35 bg-lime/10 text-lime"
                    : "border-white/12 text-mist",
                )}
              >
                {auto ? "açık" : "kapalı"}
              </button>
            }
          >
            <div className="grid gap-3">
              <Bars
                items={[
                  { label: "Kritik", value: bands.critical, color: "linear-gradient(90deg,#ff6b6b,#ff9a9a)" },
                  { label: "Yüksek", value: bands.high, color: "linear-gradient(90deg,#f5b544,#ffd28a)" },
                  { label: "İnceleme", value: bands.review, color: "linear-gradient(90deg,#1fd3f2,#2a8cff)" },
                  { label: "Düşük", value: bands.low, color: "linear-gradient(90deg,#6ee7a8,#a7f3c9)" },
                ]}
              />

              <div className="grid gap-2 border-t border-white/8 pt-3">
                <p className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">
                  politika
                </p>
                <p className="text-[11.5px] leading-relaxed text-mist">
                  7 günde 3 kritik ihlalde 24 saat, 30 günde 5 yüksek riskli ihlalde 7 gün
                  otomatik askı uygulanır. Eşik altında yalnızca içerik gizlenir.
                </p>
              </div>

              <div className="grid gap-2">
                {decisions.length === 0 && (
                  <p className="text-[11.5px] text-mist">
                    Şu an eşiği aşan tekrarlayan ihlal yok.
                  </p>
                )}
                {decisions.map((d) => (
                  <div
                    key={d.id}
                    className="rounded-xl border border-white/8 bg-white/[0.02] px-3 py-2"
                  >
                    <div className="flex items-center justify-between gap-2">
                      <span className="truncate text-[12px] font-semibold text-paper">
                        {d.target}
                      </span>
                      <Badge tone={bandTone[d.cls.band]}>{bandLabel(d.cls.band)}</Badge>
                    </div>
                    <p className="mt-1 text-[11px] leading-relaxed text-mist">
                      {d.decision.suspend
                        ? `${d.decision.reason} → ${d.decision.hours} saat askı`
                        : d.decision.reason}
                    </p>
                    {d.decision.suspend && (
                      <span
                        className={cx(
                          "mt-1.5 inline-block font-mono text-[9.5px] tracking-[0.08em] uppercase",
                          auto ? "text-lime" : "text-mist",
                        )}
                      >
                        {auto ? "otomatik uygulandı" : "beklemede · otomasyon kapalı"}
                      </span>
                    )}
                  </div>
                ))}
              </div>
            </div>
          </Panel>
        </div>
      </div>
    </div>
  );
}

type ReportStatus = "open" | "reviewing" | "resolved";

/* -------------------------------- Rooms -------------------------------- */

export function Rooms() {
  const [list, setList] = useState(ROOMS);
  const live = list.filter((r) => r.status === "live");
  const listeners = live.reduce((sum, r) => sum + r.listeners, 0);

  return (
    <div className="grid gap-6">
      <SectionHead title="Odalar & Yayın" sub="Canlı odalar, katılımcı sayıları ve moderasyon durumu." />
      <div className="grid gap-3 sm:grid-cols-3">
        <Kpi label="Canlı oda" value="—" icon={<Radio size={15} />} />
        <Kpi label="Toplam dinleyici" value="—" icon={<Users size={15} />} />
        <Kpi label="Raporlu oda" value="—" icon={<ShieldAlert size={15} />} />
      </div>

      <Panel flush>
        <div className="overflow-x-auto" tabIndex={0}>
          <table className={tableCx}>
            <thead>
              <tr>
                <th className={thCx}>Oda</th>
                <th className={thCx}>Kategori</th>
                <th className={thCx}>Dinleyici</th>
                <th className={thCx}>Konuşmacı</th>
                <th className={thCx}>Süre</th>
                <th className={thCx}>Rapor</th>
                <th className={thCx}>Durum</th>
                <th className={thCx} />
              </tr>
            </thead>
            <tbody>
              {list.map((r) => (
                <tr key={r.id} className="transition-colors hover:bg-white/[0.03]">
                  <td className={tdCx}>
                    <b className="font-semibold">{r.name}</b>
                    <span className="ml-1.5 font-mono text-[10px] text-mist">{r.host}</span>
                  </td>
                  <td className={cx(tdCx, "text-mist")}>{r.category}</td>
                  <td className={cx(tdCx, "font-mono")}>{r.listeners}</td>
                  <td className={cx(tdCx, "font-mono")}>{r.speakers}</td>
                  <td className={cx(tdCx, "font-mono text-mist whitespace-nowrap")}>{r.duration}</td>
                  <td className={tdCx}>
                    <span className={cx("font-mono text-[11.5px]", r.reports ? "text-[#ff9a9a]" : "text-mist")}>
                      {r.reports}
                    </span>
                  </td>
                  <td className={tdCx}>
                    <Badge tone={r.status === "live" ? "green" : r.status === "locked" ? "red" : "neutral"} dot>
                      {r.status === "live" ? "canlı" : r.status === "locked" ? "kilitli" : "boş"}
                    </Badge>
                  </td>
                  <td className={tdCx}>
                    <MiniAction
                      tone={r.status === "locked" ? "good" : "danger"}
                      onClick={() => {
                        const next = r.status === "locked" ? "live" : "locked";
                        setList((prev) => prev.map((x) => (x.id === r.id ? { ...x, status: next } : x)));
                        void saveRecord("rooms", r.id, { status: next });
                      }}
                    >
                      {r.status === "locked" ? "Kilidi aç" : "Kilitle"}
                    </MiniAction>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </Panel>

      <div className="grid gap-4 lg:grid-cols-2">
        <Panel title="Kategori dağılımı">
          <Bars
            items={[
              { label: "Sohbet", value: 2 },
              { label: "Müzik", value: 2 },
              { label: "Oyun", value: 2 },
              { label: "Yayın", value: 1 },
            ]}
          />
        </Panel>
        <Panel title="Oda sağlığı" sub="Son 24 saat">
          <div className="grid gap-3 text-[12px]">
            {[
              ["Ortalama dinleme süresi", "23 dk"],
              ["Oda açma → ilk katılımcı", "1 dk 42 sn"],
              ["Teknik hata bildirimi", "4"],
              ["Kapatılan oda", "2"],
            ].map(([k, v]) => (
              <div key={k} className="flex items-center justify-between border-b border-white/6 pb-2">
                <span className="text-mist">{k}</span>
                <span className="font-semibold text-paper/90">{v}</span>
              </div>
            ))}
          </div>
        </Panel>
      </div>
    </div>
  );
}

export * from "./modules2";
