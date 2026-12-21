"use client";

import { useMemo, useState } from "react";
import { Clock, KeyRound, Mic, Search, Timer, Users } from "lucide-react";
import { MEMBERS, type AgoraUsage } from "./data";
import { decryptMessages, useAgoraUsage, type DecryptedMessage } from "./api";
import { formatDuration } from "../../lib/moderation";
import {
  Badge,
  Bars,
  Chip,
  EmptyState,
  Kpi,
  MiniAction,
  Panel,
  SectionHead,
  cx,
  downloadCsv,
  tableCx,
  tdCx,
  thCx,
} from "./ui";

const nf = (n: number) => n.toLocaleString("tr-TR");
const minutes = (seconds: number) => Math.round(seconds / 60);

type Row = AgoraUsage & { name: string; handle: string; status: string };

const qualityTone = {
  iyi: "green",
  orta: "amber",
  zayıf: "red",
} as const;

export function AgoraUsagePanel() {
  const [sort, setSort] = useState<"seconds" | "sessions">("seconds");
  const [onlyActive, setOnlyActive] = useState(false);
  const { rows: usage, status } = useAgoraUsage();

  const rows: Row[] = useMemo(() => {
    const joined = usage.map((u) => {
      return {
        ...u,
        name: u.name ?? "—",
        handle: u.handle ?? u.memberId,
        status: u.status ?? "active",
      };
    });
    const filtered = onlyActive ? joined.filter((r) => r.seconds > 0) : joined;
    return filtered.sort((a, b) => b[sort] - a[sort]);
  }, [sort, onlyActive, usage]);

  const totalSeconds = rows.reduce((sum, r) => sum + r.seconds, 0);
  const totalSessions = rows.reduce((sum, r) => sum + r.sessions, 0);
  const billedMinutes = rows.reduce((sum, r) => sum + Math.ceil(r.seconds / 60), 0);
  const speakers = rows.filter((r) => r.seconds > 0).length;
  const perUser = speakers > 0 ? totalSeconds / speakers : 0;
  const top = rows.reduce<Row | null>(
    (best, r) => (!best || r.seconds > best.seconds ? r : best),
    null,
  );

  const exportCsv = () =>
    downloadCsv(
      `agora-kullanim-${new Date().toISOString().slice(0, 10)}.csv`,
      rows.map((r) => ({
        kullanici: r.handle,
        ad: r.name,
        saniye: r.seconds,
        dakika: minutes(r.seconds),
        oturum: r.sessions,
        en_uzun_oturum_sn: r.longest,
        son_oturum: r.lastAt,
        ses_kalitesi: r.quality,
      })),
    );

  return (
    <div className="grid gap-6">
      <SectionHead
        title="Agora kullanımı"
        sub="Sesli odalarda geçirilen süre · bu hafta · saniye ve dakika bazında"
        action={
          <div className="flex items-center gap-2">
            <Badge tone={status === "ready" ? "cyan" : status === "loading" ? "amber" : "red"}>
              {status === "ready"
                ? `${speakers} konuşmacı`
                : status === "loading"
                  ? "veri alınıyor"
                  : status === "empty"
                    ? "kayıt yok"
                    : "veri kaynağı yok"}
            </Badge>
            <MiniAction onClick={exportCsv}>CSV indir</MiniAction>
          </div>
        }
      />

      <div className="grid grid-cols-2 gap-3 xl:grid-cols-4">
        <Kpi
          label="Toplam süre"
          value={rows.length ? `${nf(minutes(totalSeconds))} dk` : "—"}
          hint={`${nf(totalSeconds)} saniye · ${nf(billedMinutes)} faturalanabilir dakika`}
          icon={<Mic size={15} />}
          delta={12}
        />
        <Kpi
          label="Kullanıcı başına"
          value={rows.length ? `${nf(Math.round(perUser / 60))} dk` : "—"}
          hint={`ortalama ${formatDuration(perUser)} konuşma`}
          icon={<Users size={15} />}
        />
        <Kpi
          label="Toplam oturum"
          value={rows.length ? nf(totalSessions) : "—"}
          hint={`oturum başına ortalama ${formatDuration(totalSeconds / Math.max(1, totalSessions))}`}
          icon={<Timer size={15} />}
        />
        <Kpi
          label="En yoğun kullanıcı"
          value={top ? `@${top.handle}` : "—"}
          hint={
            top
              ? `${nf(minutes(top.seconds))} dk · ${nf(top.seconds)} saniye`
              : "Henüz veri yok"
          }
          icon={<Clock size={15} />}
        />
      </div>

      <div className="grid gap-4 xl:grid-cols-[1.55fr_1fr]">
        <Panel
          title="Kullanıcı bazında süre"
          sub="Agora oturum webhook'undan gelen saniye toplamları"
          action={
            <div className="flex flex-wrap gap-1.5">
              <Chip active={sort === "seconds"} onClick={() => setSort("seconds")}>
                Süre
              </Chip>
              <Chip active={sort === "sessions"} onClick={() => setSort("sessions")}>
                Oturum
              </Chip>
              <Chip active={onlyActive} onClick={() => setOnlyActive((v) => !v)}>
                Sadece konuşanlar
              </Chip>
            </div>
          }
          flush
        >
          <div className="overflow-x-auto" tabIndex={0}>
            <table className={tableCx}>
              <thead>
                <tr>
                  <th className={thCx}>Kullanıcı</th>
                  <th className={thCx}>Saniye</th>
                  <th className={thCx}>Dakika</th>
                  <th className={thCx}>Oturum</th>
                  <th className={cx(thCx, "hidden sm:table-cell")}>En uzun</th>
                  <th className={thCx}>Son oturum</th>
                  <th className={cx(thCx, "hidden sm:table-cell")}>Kalite</th>
                </tr>
              </thead>
              <tbody>
                {rows.length === 0 && (
                  <tr>
                    <td className={tdCx} colSpan={7}>
                      <EmptyState
                        title="Agora kullanım verisi yok"
                        body="Veriler /v1/admin/agora-usage ucundan gelir. Agora oturum webhook'u bağlandığında saniye ve dakika toplamları burada listelenir."
                      />
                    </td>
                  </tr>
                )}
                {rows.map((r) => (
                  <tr key={r.memberId}>
                    <td className={tdCx}>
                      <span className="font-semibold text-paper">@{r.handle}</span>
                      <span className="ml-2 text-[11px] text-mist">{r.name}</span>
                    </td>
                    <td className={tdCx}>
                      <span className="font-mono text-[11.5px]">{nf(r.seconds)}</span>
                    </td>
                    <td className={tdCx}>
                      <span className="font-mono text-[11.5px]">{nf(minutes(r.seconds))}</span>
                    </td>
                    <td className={tdCx}>
                      <span className="font-mono text-[11.5px]">{nf(r.sessions)}</span>
                    </td>
                    <td className={cx(tdCx, "hidden sm:table-cell")}>
                      <span className="font-mono text-[11.5px]">
                        {r.longest > 0 ? formatDuration(r.longest) : "—"}
                      </span>
                    </td>
                    <td className={tdCx}>
                      <span className="text-[11.5px] text-mist">{r.lastAt}</span>
                    </td>
                    <td className={cx(tdCx, "hidden sm:table-cell")}>
                      <Badge tone={qualityTone[r.quality]}>{r.quality}</Badge>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </Panel>

        <div className="grid content-start gap-4">
          <Panel title="En çok konuşanlar" sub="Dakika cinsinden ilk sekiz kullanıcı">
            <Bars
              items={rows
                .filter((r) => r.seconds > 0)
                .slice(0, 8)
                .map((r) => ({ label: `@${r.handle}`, value: minutes(r.seconds) }))}
              suffix=" dk"
            />
          </Panel>

          <Panel title="Nasıl hesaplanıyor?">
            <ul className="grid gap-2 text-[11.5px] leading-relaxed text-mist">
              <li>
                Her sesli oturum kapandığında Agora webhook&apos;u oda, kullanıcı ve süre
                bilgisini gönderir; süreler saniye olarak birikir.
              </li>
              <li>
                Tabloda ham saniye ve karşılığı dakika birlikte gösterilir. Dakika değeri
                yuvarlanmıştır, faturalama için oturum başına yukarı yuvarlama kullanılır.
              </li>
              <li>
                Faturalanabilir toplam, tablodaki oturumlardan yukarı yuvarlanarak hesaplanır;
                Agora ses dakikaları aylık kullanım raporundan doğrulanmalı.
              </li>
            </ul>
          </Panel>
        </div>
      </div>
    </div>
  );
}

export function DecryptPanel() {
  const [query, setQuery] = useState("");
  const [selected, setSelected] = useState<string | null>(null);
  const [code, setCode] = useState("");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [result, setResult] = useState<{ messages: DecryptedMessage[]; opened: number; locked: number } | null>(null);

  const matches = useMemo(() => {
    const term = query.trim().toLowerCase();
    if (term.length < 2) return [];
    return MEMBERS.filter((m) =>
      [m.name, m.handle, m.email, m.id].some((field) => (field ?? "").toLowerCase().includes(term)),
    ).slice(0, 8);
  }, [query]);

  const member = selected ? MEMBERS.find((m) => m.id === selected) ?? null : null;

  const run = async () => {
    if (!member || code.trim().length < 8) return;
    setBusy(true);
    setError(null);
    setResult(null);
    try {
      const data = await decryptMessages(member.id, code.trim());
      setResult(data);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Mesajlar çözülemedi.");
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="grid gap-6">
      <SectionHead
        title="Mesaj Çözme"
        sub="Kullanıcıyı ara, anahtar kodunu gir ve o kullanıcının sohbetlerindeki mesajları görüntüle. Her deneme denetim kaydına yazılır."
        action={
          member ? (
            <Badge tone="neutral" dot>
              {member.handle || member.email || member.id.slice(0, 8)}
            </Badge>
          ) : undefined
        }
      />

      <Panel title="Kullanıcı" sub="Ad, kullanıcı adı veya e-posta ile ara.">
        <div className="relative">
          <Search size={14} className="pointer-events-none absolute top-1/2 left-3 -translate-y-1/2 text-mist" />
          <input
            value={query}
            onChange={(event) => {
              setQuery(event.target.value);
              setSelected(null);
              setResult(null);
            }}
            placeholder="Kullanıcı ara (en az 2 karakter)"
            className="w-full rounded-xl border border-white/12 bg-ink/40 py-2.5 pr-3 pl-9 text-[13px] text-paper outline-none placeholder:text-mist/60 focus:border-lime/40"
          />
        </div>
        {matches.length > 0 && (
          <ul className="mt-3 grid gap-1.5">
            {matches.map((m) => (
              <li key={m.id}>
                <button
                  type="button"
                  onClick={() => {
                    setSelected(m.id);
                    setQuery(m.name);
                    setResult(null);
                  }}
                  className={cx(
                    "flex w-full items-center justify-between rounded-lg border px-3 py-2 text-left text-[12px] transition-colors",
                    selected === m.id
                      ? "border-lime/40 bg-lime/10 text-paper"
                      : "border-white/10 bg-white/[0.02] text-mist hover:border-white/20",
                  )}
                >
                  <span className="text-paper">{m.name}</span>
                  <span className="font-mono text-[10px] tracking-[0.06em]">
                    {m.handle || "—"} · {m.email || "e-posta yok"}
                  </span>
                </button>
              </li>
            ))}
          </ul>
        )}
        {member && (
          <p className="mt-3 font-mono text-[10px] tracking-[0.06em] text-mist uppercase">
            Seçili: {member.name} · {member.id}
          </p>
        )}
      </Panel>

      <Panel title="Anahtar kodu" sub="Mesajları şifreleyen base64 anahtar. Kod tarayıcıda saklanmaz.">
        <div className="flex flex-wrap items-center gap-2">
          <div className="relative min-w-[240px] flex-1">
            <KeyRound size={14} className="pointer-events-none absolute top-1/2 left-3 -translate-y-1/2 text-mist" />
            <input
              value={code}
              onChange={(event) => setCode(event.target.value)}
              type="password"
              autoComplete="off"
              placeholder="Anahtar kodunu gir"
              className="w-full rounded-xl border border-white/12 bg-ink/40 py-2.5 pr-3 pl-9 font-mono text-[12px] text-paper outline-none placeholder:text-mist/60 focus:border-lime/40"
            />
          </div>
          <MiniAction onClick={() => void run()} tone={member && code.trim().length >= 8 ? "good" : "neutral"}>
            {busy ? "Çözülüyor…" : "Mesajları çöz"}
          </MiniAction>
        </div>
        <p className="mt-3 text-[11px] text-mist">
          Anahtar yanlışsa mesajlar açılmaz; şifreli kayıtlar kilitli olarak listelenir.
        </p>
        {error && (
          <p className="mt-3 rounded-lg border border-[#ff6b6b]/30 bg-[#ff6b6b]/10 px-3 py-2 text-[12px] text-[#ff9a9a]">
            {error}
          </p>
        )}
      </Panel>

      <Panel
        title="Mesajlar"
        sub="En yeni 200 mesaj. Şifreli olmayan eski kayıtlar doğrudan görünür."
        action={
          result ? (
            <div className="flex items-center gap-2">
              <Badge tone="green">{result.opened} açıldı</Badge>
              {result.locked > 0 && <Badge tone="red">{result.locked} kilitli</Badge>}
            </div>
          ) : undefined
        }
        flush
      >
        {!result ? (
          <EmptyState title="Henüz çözülmedi" body="Kullanıcı seçip anahtar kodunu girdiğinde mesajlar burada listelenir." />
        ) : result.messages.length === 0 ? (
          <EmptyState title="Mesaj yok" body="Bu kullanıcının sohbetlerinde kayıtlı mesaj bulunamadı." />
        ) : (
          <ul className="divide-y divide-white/6">
            {result.messages.map((m) => (
              <li key={m.id} className="grid gap-1 px-4 py-3">
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <span className="font-mono text-[10px] tracking-[0.06em] text-mist uppercase">
                    {m.sender} · {m.time}
                  </span>
                  <span className="flex items-center gap-2">
                    {m.mine && <Badge tone="neutral">kullanıcı</Badge>}
                    {m.encrypted ? <Badge tone="green">şifreli</Badge> : <Badge tone="amber">düz metin</Badge>}
                  </span>
                </div>
                <p className={cx("text-[13px]", m.text ? "text-paper" : "text-mist italic")}>
                  {m.text ?? "Kilitli: anahtar bu mesajı çözemiyor."}
                </p>
              </li>
            ))}
          </ul>
        )}
      </Panel>
    </div>
  );
}
