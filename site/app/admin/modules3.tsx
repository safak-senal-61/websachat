"use client";

import { useMemo, useState } from "react";
import { Mic, Timer, Users, Clock } from "lucide-react";
import { type AgoraUsage } from "./data";
import { useAgoraUsage } from "./api";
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
