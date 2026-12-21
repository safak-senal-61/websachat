"use client";

import { useEffect, useState } from "react";
import {
  Bell,
  Check,
  Gamepad2,
  Globe,
  Lock,
  Send,
  Server,
  ShieldAlert,
  Smartphone,
  Wallet,
} from "lucide-react";
import {
  AUDIT,
  FLAGS,
  MEMBERS,
  GAMES,
  NOTIFICATIONS,
  SERIES,
  TEAM,
  TRANSACTIONS,
  type FeatureFlag,
  type Role,
  type TeamMember,
} from "./data";
import { SETTINGS, approveCoinGrant, coinRequests, createRecord, grantCoins, rejectCoinGrant, saveRecord } from "./store";
import {
  AreaChart,
  Badge,
  Bars,
  Chip,
  EmptyState,
  Kpi,
  MiniAction,
  Panel,
  SectionHead,
  Toggle,
  cx,
  downloadCsv,
  tableCx,
  tdCx,
  thCx,
} from "./ui";

const nf = (n: number) => n.toLocaleString("tr-TR");

/* ------------------------------- Messages ------------------------------ */

const FLAGGED: { id: string; from: string; to: string; text: string; reason: string; time: string; severity: "high" | "medium" | "low"; conversation: { side: string; who: string; text: string }[] }[] = [];

export function Messages() {
  const [active, setActive] = useState(FLAGGED[0]?.id ?? "");
  const [hidden, setHidden] = useState<string[]>([]);
  const item = FLAGGED.find((m) => m.id === active) ?? FLAGGED[0] ?? null;

  if (!item) {
    return (
      <div className="grid gap-6">
        <SectionHead title="Mesaj İzleme" sub="Otomatik filtreye takılan mesajlar ve şikâyet edilen sohbetler." />
        <Panel>
          <EmptyState title="İnceleme bekleyen mesaj yok" />
        </Panel>
      </div>
    );
  }

  return (
    <div className="grid gap-6">
      <SectionHead
        title="Mesaj İzleme"
        sub="Otomatik filtreye takılan mesajlar ve şikâyet edilen sohbetler."
        action={<Badge tone="red" dot>{FLAGGED.length} inceleme</Badge>}
      />

      <div className="grid gap-4 lg:grid-cols-[0.9fr_1.3fr]">
        <div className="grid content-start gap-2">
          {FLAGGED.map((m) => (
            <button
              key={m.id}
              type="button"
              onClick={() => setActive(m.id)}
              className={cx(
                "rounded-xl border p-3 text-left transition-colors",
                active === m.id
                  ? "border-cyan/30 bg-cyan/8"
                  : "border-white/8 bg-[#0a1524]/70 hover:border-white/20",
              )}
            >
              <div className="flex items-center gap-2">
                <Badge tone={m.severity === "high" ? "red" : "amber"} dot>
                  {m.reason}
                </Badge>
                <span className="ml-auto font-mono text-[9.5px] text-mist">{m.time}</span>
              </div>
              <p className="mt-2 truncate text-[12px] text-paper/75">{m.text}</p>
              <p className="mt-1 font-mono text-[10px] text-mist">
                {m.from} → {m.to} {hidden.includes(m.id) && "· gizlendi"}
              </p>
            </button>
          ))}
        </div>

        <Panel title={`Sohbet · ${item.from} & ${item.to}`} action={<Badge tone="neutral">{item.id}</Badge>}>
          <div className="grid gap-2 rounded-xl border border-white/6 bg-black/25 p-3">
            {item.conversation.map((b, i) => (
              <div
                key={i}
                className={cx("max-w-[86%] rounded-2xl px-3 py-2 text-[12.5px] leading-snug", b.side === "in" ? "self-start rounded-bl-md border border-white/8 bg-white/[0.06]" : "self-end rounded-br-md bg-gradient-to-br from-[#37b9ff] to-[#1f7fff] font-medium text-[#03101c]")}
              >
                <b className="mb-0.5 block text-[9.5px] opacity-70">{b.who}</b>
                {b.text}
              </div>
            ))}
          </div>

          <div className="mt-4 rounded-xl border border-[#ff6b6b]/20 bg-[#ff6b6b]/5 p-3">
            <p className="flex items-center gap-1.5 font-mono text-[9.5px] tracking-[0.1em] text-[#ff9a9a] uppercase">
              <ShieldAlert size={11} /> Tespit: {item.reason}
            </p>
            <p className="mt-1.5 text-[12px] text-paper/70">
              Mesaj otomatik filtre veya kullanıcı bildirimiyle kuyruğa düştü. İşlem
              uygulanmadan önce bağlamı kontrol et.
            </p>
          </div>

          <div className="mt-4 flex flex-wrap gap-2">
            <MiniAction tone="danger" onClick={() => setHidden((p) => (p.includes(item.id) ? p : [...p, item.id]))}>
              Mesajı gizle
            </MiniAction>
            <MiniAction>Kullanıcıyı uyar</MiniAction>
            <MiniAction tone="good">Sohbeti temiz işaretle</MiniAction>
          </div>
        </Panel>
      </div>
    </div>
  );
}

/* -------------------------------- Games -------------------------------- */

export function Games() {
  return (
    <div className="grid gap-6">
      <SectionHead title="Parti Oyunları" sub="Oyun oturumları, tamamlanma oranı ve ortalama süre." />
      <div className="grid grid-cols-2 gap-3 xl:grid-cols-4">
        <Kpi label="Günlük oturum" value="—" icon={<Gamepad2 size={15} />} />
        <Kpi label="Ortalama süre" value="—" />
        <Kpi label="Tamamlanma" value="—" />
        <Kpi label="Tekrar oynama" value="—" />
      </div>

      <div className="grid gap-4 lg:grid-cols-[1.3fr_1fr]">
        <Panel title="Oyun bazında oturum" sub="Son 30 gün">
          <div className="overflow-x-auto" tabIndex={0}>
            <table className={tableCx}>
              <thead>
                <tr>
                  <th className={thCx}>Oyun</th>
                  <th className={thCx}>Oturum</th>
                  <th className={thCx}>Ortalama süre</th>
                  <th className={thCx}>Tamamlanma</th>
                </tr>
              </thead>
              <tbody>
                {GAMES.map((g) => (
                  <tr key={g.name}>
                    <td className="border-b border-white/6 px-3 py-3 text-[12.5px] font-semibold">{g.name}</td>
                    <td className={cx(tdCx, "font-mono")}>{nf(g.sessions)}</td>
                    <td className={cx(tdCx, "font-mono text-mist")}>{g.avg}</td>
                    <td className={tdCx}>
                      <span className="flex items-center gap-2">
                        <span className="h-1.5 w-16 overflow-hidden rounded-full bg-white/8">
                          <span
                            className="block h-full rounded-full bg-gradient-to-r from-cyan to-sky"
                            style={{ width: `${g.completion}%` }}
                          />
                        </span>
                        <span className="font-mono text-[11px] text-mist">{g.completion}%</span>
                      </span>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </Panel>

        <Panel title="Tamamlanma oranı">
          <Bars
            items={GAMES.map((g) => ({ label: g.name, value: g.completion }))}
            suffix="%"
          />
          <p className="mt-4 border-t border-white/8 pt-3 text-[11.5px] text-mist">
            Hızlı Bilgi Yarışması en yüksek tamamlanma oranına sahip. Kim Casus?
            oturumlarında erken çıkış daha sık.
          </p>
        </Panel>
      </div>

      <Panel title="Oyun başına ortalama oyuncu" sub="Oda içi katılım">
        <Bars
          items={[
            { label: "Kim Casus?", value: 6.4 },
            { label: "Doğruluk mu Cesaret mi", value: 5.1 },
            { label: "Hızlı Bilgi Yarışması", value: 7.8 },
          ]}
        />
      </Panel>
    </div>
  );
}

/* -------------------------------- Wallet ------------------------------- */

const txTone: Record<string, "green" | "amber" | "red" | "neutral"> = {
  completed: "green",
  pending: "amber",
  failed: "red",
  refunded: "neutral",
};

const MONTHLY_REVENUE: { label: string; value: number }[] = [];

type CoinRequest = {
  id: string;
  userId: string;
  handle: string;
  name: string;
  amount: number;
  reason: string;
  requestedBy: string;
  suspicious: boolean;
  createdAt: string;
};

export function WalletPanel() {
  const [list, setList] = useState(TRANSACTIONS);
  const [filter, setFilter] = useState<"all" | "completed" | "pending" | "failed" | "refunded">("all");
  const [refundId, setRefundId] = useState<string | null>(null);
  const [reason, setReason] = useState("Kullanıcı talebi");
  const [done, setDone] = useState<string | null>(null);
  const [grantTarget, setGrantTarget] = useState("");
  const [grantAmount, setGrantAmount] = useState("100");
  const [grantReason, setGrantReason] = useState("Admin jeton yüklemesi");
  const [grantMessage, setGrantMessage] = useState<string | null>(null);
  const [grantError, setGrantError] = useState<string | null>(null);
  const [grantRequests, setGrantRequests] = useState<CoinRequest[]>([]);

  const loadGrantRequests = async () => {
    const data = await coinRequests().catch(() => null);
    if (Array.isArray(data?.items)) setGrantRequests(data.items as CoinRequest[]);
  };

  useEffect(() => {
    void loadGrantRequests();
  }, []);

  const rows = list.filter((t) => filter === "all" || t.status === filter);
  const pending = list.filter((t) => t.status === "pending").length;
  const refunded = list.filter((t) => t.status === "refunded");
  const target = list.find((t) => t.id === refundId) ?? null;

  const applyRefund = () => {
    if (!target) return;
    setList((prev) =>
      prev.map((t) => (t.id === target.id ? { ...t, status: "refunded" } : t)),
    );
    void saveRecord("transactions", target.id, { status: "refunded", refundReason: reason });
    setDone(`${target.id} iade edildi · ${reason}`);
    setRefundId(null);
    window.setTimeout(() => setDone(null), 4000);
  };

  const applyGrant = async () => {
    setGrantMessage(null);
    setGrantError(null);
    const amount = Number(grantAmount);
    if (!grantTarget.trim()) {
      setGrantError("Kullanıcı kimliği veya kullanıcı adı yaz.");
      return;
    }
    if (!Number.isInteger(amount) || amount <= 0 || amount > 25000) {
      setGrantError("Jeton miktarı 1-25000 arasında tam sayı olmalı.");
      return;
    }
    if (grantReason.trim().length < 3) {
      setGrantError("Denetim için en az 3 karakterlik bir not yaz.");
      return;
    }
    if (
      !window.confirm(
        `${grantTarget.trim()} hesabına ${nf(amount)} jeton için ikinci yönetici onayına talep gönderilecek. Devam edilsin mi?`,
      )
    ) {
      return;
    }
    const result = await grantCoins(grantTarget.trim(), amount, grantReason.trim());
    if (!result) {
      setGrantError("Jeton talebi oluşturulamadı. Sunucu bağlantısını kontrol et.");
      return;
    }
    if (result.error) {
      setGrantError(String(result.error));
      return;
    }
    const handle = result.handle ? `@${result.handle}` : grantTarget.trim();
    const suspicious = result.suspicious ? " Şüpheli işlem olarak işaretlendi." : "";
    setGrantMessage(`${handle} için +${nf(amount)} jeton talebi ikinci yönetici onayına gönderildi.${suspicious}`);
    setGrantTarget("");
    await loadGrantRequests();
  };

  const decideGrant = async (id: string, approve: boolean) => {
    if (approve && !window.confirm("Bu jeton talebini onaylıyorsun. Bakiye hemen güncellenecek.")) return;
    const result = approve ? await approveCoinGrant(id) : await rejectCoinGrant(id);
    if (!result || result.error) {
      setGrantError(String(result?.error ?? "Jeton talebi sonuçlandırılamadı."));
      return;
    }
    setGrantError(null);
    setGrantMessage(
      approve
        ? `@${result.handle ?? result.userId} için +${nf(Number(result.amount))} jeton onaylandı${result.coins == null ? "" : ` · yeni bakiye ${nf(Number(result.coins))}`}.`
        : `@${result.handle ?? result.userId} için jeton talebi reddedildi.`,
    );
    await loadGrantRequests();
  };

  const exportCsv = () =>
    downloadCsv(
      `islemler-${new Date().toISOString().slice(0, 10)}.csv`,
      rows.map((t) => ({
        islem: t.id,
        kullanici: t.user,
        tur: t.type,
        tutar: t.amount,
        durum: t.status,
        tarih: t.date,
      })),
    );

  return (
    <div className="grid gap-6">
      <SectionHead
        title="Cüzdan & Hediyeler"
        sub="Gelir, işlemler ve ödeme durumu."
        action={
          <div className="flex items-center gap-2">
            {pending > 0 && <Badge tone="amber" dot>{pending} bekleyen</Badge>}
            <MiniAction onClick={exportCsv}>CSV indir</MiniAction>
          </div>
        }
      />
      <div className="grid grid-cols-2 gap-3 xl:grid-cols-4">
        <Kpi label="Günlük gelir" value="—" icon={<Wallet size={15} />} />
        <Kpi label="Aylık gelir" value="—" />
        <Kpi label="Bekleyen ödeme" value="—" />
        <Kpi
          label="İade"
          value={`₺${nf(refunded.reduce((sum, t) => sum + t.amount, 0))}`}
          hint={`${refunded.length} işlem`}
        />
      </div>

      <Panel
        title="Kullanıcıya jeton yükle"
        sub="Talep oluşturulur; farklı bir yönetici onaylayınca bakiye güncellenir. Tek seferde en fazla 25.000, günde toplam 100.000 jeton."
      >
        <div className="grid gap-3 lg:grid-cols-[1.4fr_0.55fr_1fr_auto]">
          <label className="grid gap-1.5">
            <span className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">Kullanıcı</span>
            <input
              value={grantTarget}
              onChange={(e) => setGrantTarget(e.target.value)}
              list="admin-coin-users"
              placeholder="@kullaniciadi veya UUID"
              className="rounded-xl border border-white/10 bg-white/[0.03] px-3 py-2.5 text-[13px] outline-none focus:border-cyan/40"
            />
            <datalist id="admin-coin-users">
              {MEMBERS.slice(0, 300).map((member) => (
                <option key={member.id} value={member.handle || member.id}>
                  {member.name} · {member.handle}
                </option>
              ))}
            </datalist>
          </label>
          <label className="grid gap-1.5">
            <span className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">Jeton</span>
            <input
              type="number"
              min={1}
              max={25000}
              step={1}
              value={grantAmount}
              onChange={(e) => setGrantAmount(e.target.value)}
              className="rounded-xl border border-white/10 bg-white/[0.03] px-3 py-2.5 text-[13px] outline-none focus:border-cyan/40"
            />
          </label>
          <label className="grid gap-1.5">
            <span className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">Not</span>
            <input
              value={grantReason}
              onChange={(e) => setGrantReason(e.target.value.slice(0, 180))}
              className="rounded-xl border border-white/10 bg-white/[0.03] px-3 py-2.5 text-[13px] outline-none focus:border-cyan/40"
            />
          </label>
          <div className="flex items-end">
            <button
              type="button"
              onClick={() => void applyGrant()}
              className="h-[42px] w-full rounded-xl bg-gradient-to-r from-lime to-cyan px-4 text-[12.5px] font-bold text-[#101b08] lg:w-auto"
            >
              Onaya gönder
            </button>
          </div>
        </div>
        {grantMessage && (
          <p className="mt-3 flex items-center gap-2 rounded-xl border border-lime/25 bg-lime/[0.07] px-3 py-2 text-[11.5px] text-lime">
            <Check size={13} /> {grantMessage}
          </p>
        )}
        {grantError && (
          <p className="mt-3 rounded-xl border border-red-300/25 bg-red-300/[0.07] px-3 py-2 text-[11.5px] text-red-200">
            {grantError}
          </p>
        )}
      </Panel>

      <Panel
        title="İkinci yönetici onayı bekleyen jeton talepleri"
        sub="Talebi oluşturan yönetici kendi talebini onaylayamaz. Yüksek tutarlar şüpheli işlem olarak işaretlenir."
        action={<Badge tone={grantRequests.length > 0 ? "amber" : "neutral"}>{grantRequests.length} bekleyen</Badge>}
      >
        {grantRequests.length === 0 ? (
          <EmptyState title="Onay bekleyen jeton talebi yok" />
        ) : (
          <div className="grid gap-3">
            {grantRequests.map((request) => (
              <article key={request.id} className="rounded-xl border border-white/8 bg-white/[0.025] p-3">
                <div className="flex flex-wrap items-center gap-2">
                  <Badge tone={request.suspicious ? "red" : "neutral"} dot={request.suspicious}>
                    {request.suspicious ? "şüpheli işlem" : "jeton talebi"}
                  </Badge>
                  <span className="font-mono text-[10.5px] text-mist">@{request.handle}</span>
                  <span className="ml-auto font-mono text-[11px] font-semibold text-paper">
                    +{nf(request.amount)} jeton
                  </span>
                </div>
                <p className="mt-2 text-[12px] text-paper/75">{request.reason}</p>
                <p className="mt-1 font-mono text-[10px] text-mist">
                  {request.name} · talep: {request.requestedBy}
                </p>
                <div className="mt-3 flex flex-wrap gap-2">
                  <button
                    type="button"
                    onClick={() => void decideGrant(request.id, true)}
                    className="rounded-lg border border-lime/30 bg-lime/10 px-3 py-1.5 text-[11.5px] font-semibold text-lime"
                  >
                    Onayla ve yükle
                  </button>
                  <MiniAction tone="danger" onClick={() => void decideGrant(request.id, false)}>
                    Reddet
                  </MiniAction>
                </div>
              </article>
            ))}
          </div>
        )}
      </Panel>

      <div className="grid gap-4 xl:grid-cols-[1.5fr_1fr]">
        <Panel title="Gelir eğrisi" sub="Son 30 gün, ₺">
          <AreaChart data={SERIES.revenue} id="rev" format={(n) => `₺${nf(n)}`} />
        </Panel>
        <Panel title="Aylık gelir" sub="2026, ₺">
          <Bars items={MONTHLY_REVENUE} suffix=" ₺" />
        </Panel>
      </div>

      <div className="flex flex-wrap items-center gap-2">
        <div className="flex flex-wrap gap-1.5">
          {(
            [
              ["all", "Tümü"],
              ["completed", "Tamamlandı"],
              ["pending", "Bekliyor"],
              ["failed", "Başarısız"],
              ["refunded", "İade"],
            ] as const
          ).map(([k, label]) => (
            <Chip key={k} active={filter === k} onClick={() => setFilter(k)}>
              {label}
            </Chip>
          ))}
        </div>
        {done && (
          <span className="ml-auto flex items-center gap-1.5 font-mono text-[10.5px] text-lime">
            <Check size={12} /> {done}
          </span>
        )}
      </div>

      <Panel flush>
        <div className="overflow-x-auto" tabIndex={0}>
          <table className={tableCx}>
            <thead>
              <tr>
                <th className={thCx}>İşlem</th>
                <th className={thCx}>Kullanıcı</th>
                <th className={thCx}>Tür</th>
                <th className={thCx}>Tutar</th>
                <th className={thCx}>Durum</th>
                <th className={thCx}>Tarih</th>
                <th className={thCx} />
              </tr>
            </thead>
            <tbody>
              {rows.map((t) => (
                <tr key={t.id} className="transition-colors hover:bg-white/[0.03]">
                  <td className={cx(tdCx, "font-mono text-[11px] text-mist")}>{t.id}</td>
                  <td className={cx(tdCx, "font-mono")}>{t.user}</td>
                  <td className={cx(tdCx, "text-mist")}>{t.type}</td>
                  <td className={cx(tdCx, "font-mono font-semibold")}>₺{nf(t.amount)}</td>
                  <td className={tdCx}>
                    <Badge tone={txTone[t.status]}>
                      {t.status === "completed" ? "tamamlandı" : t.status === "pending" ? "bekliyor" : t.status === "failed" ? "başarısız" : "iade"}
                    </Badge>
                  </td>
                  <td className={cx(tdCx, "font-mono text-[11px] text-mist")}>{t.date}</td>
                  <td className={tdCx}>
                    {t.status === "completed" || t.status === "pending" ? (
                      <MiniAction
                        tone="danger"
                        onClick={() => {
                          setRefundId(t.id);
                          setReason("Kullanıcı talebi");
                        }}
                      >
                        İade et
                      </MiniAction>
                    ) : (
                      <span className="font-mono text-[10.5px] text-mist">—</span>
                    )}
                  </td>
                </tr>
              ))}
              {rows.length === 0 && (
                <tr>
                  <td colSpan={7} className="px-3 py-8 text-center text-[12.5px] text-mist">
                    Bu filtreye uyan işlem yok.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </Panel>

      {target && (
        <div className="fixed inset-0 z-50 grid place-items-center p-4">
          <button
            type="button"
            aria-label="İade penceresini kapat"
            onClick={() => setRefundId(null)}
            className="absolute inset-0 bg-black/60"
          />
          <div className="relative z-10 w-full max-w-[400px] rounded-2xl border border-white/10 bg-[#081221] p-5">
            <h3 className="font-display text-[17px] font-semibold">İade işlemi</h3>
            <p className="mt-1 text-[12px] text-mist">
              {target.id} · {target.user} · ₺{nf(target.amount)}
            </p>
            <label className="mt-4 grid gap-1.5">
              <span className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">
                İade nedeni
              </span>
              <select
                value={reason}
                onChange={(e) => setReason(e.target.value)}
                className="rounded-xl border border-white/10 bg-[#0a1524] px-3 py-2.5 text-[13px] outline-none focus:border-cyan/40"
              >
                {[
                  "Kullanıcı talebi",
                  "Tekrarlanan ödeme",
                  "Hizmet kesintisi",
                  "Hediye gönderilemedi",
                  "Dolandırıcılık şüphesi",
                ].map((r) => (
                  <option key={r}>{r}</option>
                ))}
              </select>
            </label>
            <p className="mt-3 rounded-xl border border-amber-300/20 bg-amber-300/[0.06] px-3 py-2 text-[11.5px] leading-relaxed text-amber-100/90">
              İade 3-5 iş günü içinde ödeme yöntemine yansır ve işlem günlüğüne
              kaydedilir.
            </p>
            <div className="mt-4 flex gap-2">
              <button
                type="button"
                onClick={applyRefund}
                className="rounded-xl bg-gradient-to-r from-cyan to-sky px-4 py-2.5 text-[12.5px] font-bold text-[#03101c]"
              >
                İadeyi onayla
              </button>
              <button
                type="button"
                onClick={() => setRefundId(null)}
                className="rounded-xl border border-white/12 px-4 py-2.5 text-[12.5px] font-semibold text-paper/80"
              >
                Vazgeç
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

/* ----------------------------- Notifications --------------------------- */

export function Notifications() {
  const [history, setHistory] = useState(NOTIFICATIONS);
  const [title, setTitle] = useState("");
  const [body, setBody] = useState("");
  const [audience, setAudience] = useState("Tüm kullanıcılar");
  const [mode, setMode] = useState<"now" | "later">("now");
  const [sent, setSent] = useState(false);
  const [dmUser, setDmUser] = useState(MEMBERS[0]?.handle ?? "");
  const [channel, setChannel] = useState<"email" | "push">("email");
  const [dmSubject, setDmSubject] = useState("Hesabın hakkında bilgilendirme");
  const [dmBody, setDmBody] = useState(
    "Merhaba, hesabınla ilgili bir konuyu netleştirmek istiyoruz. Bu mesaja yanıt vererek bize ulaşabilirsin.",
  );
  const [dmSent, setDmSent] = useState<string | null>(null);

  const sendDirect = () => {
    if (!dmSubject.trim() || !dmBody.trim()) return;
    void createRecord("notifications", { title: `[${channel}] ${dmSubject.trim()}`, body: dmBody.trim(), audience: dmUser, opened: 0, direct: true });
    setDmSent(
      `${dmUser} · ${channel === "email" ? "e-posta" : "push"} kayda alındı (gönderim sağlayıcısı bağlı değil)`,
    );
    window.setTimeout(() => setDmSent(null), 3500);
  };

  const send = () => {
    if (!title.trim() || !body.trim()) return;
    const id = `n${Date.now().toString(36)}`;
    setHistory((prev) => [
      { id, title: title.trim(), audience, sent: "şimdi", opened: 0 },
      ...prev,
    ]);
    void createRecord("notifications", { id, title: title.trim(), body: body.trim(), audience, opened: 0 });
    setSent(true);
    window.setTimeout(() => setSent(false), 2500);
  };

  return (
    <div className="grid gap-6">
      <SectionHead title="Bildirimler" sub="Uygulama içi duyuru ve push bildirimi gönder." />
      <div className="grid gap-4 lg:grid-cols-[1.1fr_0.9fr]">
        <Panel title="Yeni bildirim">
          <div className="grid gap-3">
            <label className="grid gap-1.5">
              <span className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">Başlık</span>
              <input
                value={title}
                onChange={(e) => setTitle(e.target.value.slice(0, 65))}
                className="rounded-xl border border-white/10 bg-white/[0.03] px-3 py-2.5 text-[13px] outline-none focus:border-cyan/40"
              />
              <span className="text-right font-mono text-[9.5px] text-mist">{title.length}/65</span>
            </label>

            <label className="grid gap-1.5">
              <span className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">Mesaj</span>
              <textarea
                value={body}
                onChange={(e) => setBody(e.target.value.slice(0, 180))}
                rows={3}
                className="resize-none rounded-xl border border-white/10 bg-white/[0.03] px-3 py-2.5 text-[13px] outline-none focus:border-cyan/40"
              />
              <span className="text-right font-mono text-[9.5px] text-mist">{body.length}/180</span>
            </label>

            <div className="grid gap-3 sm:grid-cols-2">
              <label className="grid gap-1.5">
                <span className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">Hedef kitle</span>
                <select
                  value={audience}
                  onChange={(e) => setAudience(e.target.value)}
                  className="rounded-xl border border-white/10 bg-[#0a1524] px-3 py-2.5 text-[13px] outline-none focus:border-cyan/40"
                >
                  {["Tüm kullanıcılar", "Aktif kullanıcılar", "Doğrulanmamış", "Oda sahipleri", "Son 7 gün aktif"].map((a) => (
                    <option key={a}>{a}</option>
                  ))}
                </select>
              </label>
              <div className="grid gap-1.5">
                <span className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">Zamanlama</span>
                <div className="flex gap-1.5">
                  <Chip active={mode === "now"} onClick={() => setMode("now")}>Şimdi</Chip>
                  <Chip active={mode === "later"} onClick={() => setMode("later")}>Planla</Chip>
                </div>
                {mode === "later" && (
                  <input
                    type="datetime-local"
                    aria-label="Gönderim zamanı"
                    className="rounded-xl border border-white/10 bg-[#0a1524] px-3 py-2 text-[12px] outline-none focus:border-cyan/40"
                  />
                )}
              </div>
            </div>

            <div className="flex items-center gap-3 pt-1">
              <button
                type="button"
                onClick={send}
                className="inline-flex items-center gap-2 rounded-xl bg-gradient-to-r from-cyan to-sky px-4 py-2.5 text-[12.5px] font-bold text-[#03101c]"
              >
                <Send size={14} />
                {mode === "now" ? "Bildirimi gönder" : "Planla"}
              </button>
              {sent && (
                <span className="flex items-center gap-1.5 font-mono text-[10.5px] text-lime">
                  <Check size={12} /> Kuyruğa alındı
                </span>
              )}
            </div>
          </div>
        </Panel>

        <Panel title="Önizleme" sub="Android kilit ekranı">
          <div className="rounded-[22px] border border-white/10 bg-black/40 p-3">
            <div className="rounded-[16px] border border-white/10 bg-[#0d1728] p-3">
              <div className="flex items-center gap-2">
                <span className="grid h-7 w-7 place-items-center rounded-lg bg-paper">
                  <img src="/brand/logo.png" alt="" width={16} height={15} className="h-[15px] w-[16px] object-contain" />
                </span>
                <span className="text-[10px] font-semibold text-paper/80">websachat · şimdi</span>
                <Bell size={11} className="ml-auto text-mist" />
              </div>
              <p className="mt-2 text-[12.5px] font-semibold leading-snug">{title || "Başlık"}</p>
              <p className="mt-1 text-[11.5px] leading-snug text-paper/65">{body || "Mesaj"}</p>
            </div>
          </div>
          <p className="mt-3 text-[11px] text-mist">
            Bildirimler yalnızca izin veren kullanıcılara gider. Sessiz saatlerde
            gönderim ertelenir.
          </p>
        </Panel>
      </div>

      <Panel
        title="Tek kullanıcıya gönder"
        sub="Destek ve moderasyon için kişiye özel e-posta veya push bildirimi."
      >
        <div className="grid gap-3 md:grid-cols-2">
          <label className="grid gap-1.5">
            <span className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">
              Kullanıcı
            </span>
            <select
              value={dmUser}
              onChange={(e) => setDmUser(e.target.value)}
              className="rounded-xl border border-white/10 bg-[#0a1524] px-3 py-2.5 text-[13px] outline-none focus:border-cyan/40"
            >
              {MEMBERS.map((m) => (
                <option key={m.id} value={m.handle}>
                  {m.name} · @{m.handle} · {m.email}
                </option>
              ))}
            </select>
          </label>

          <div className="grid gap-1.5">
            <span className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">
              Kanal
            </span>
            <div className="flex gap-1.5">
              <Chip active={channel === "email"} onClick={() => setChannel("email")}>
                E-posta
              </Chip>
              <Chip active={channel === "push"} onClick={() => setChannel("push")}>
                Push
              </Chip>
            </div>
          </div>

          <label className="grid gap-1.5 md:col-span-2">
            <span className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">
              Konu
            </span>
            <input
              value={dmSubject}
              onChange={(e) => setDmSubject(e.target.value.slice(0, 90))}
              className="rounded-xl border border-white/10 bg-white/[0.03] px-3 py-2.5 text-[13px] outline-none focus:border-cyan/40"
            />
          </label>

          <label className="grid gap-1.5 md:col-span-2">
            <span className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">
              Mesaj
            </span>
            <textarea
              value={dmBody}
              onChange={(e) => setDmBody(e.target.value.slice(0, 600))}
              rows={3}
              className="resize-none rounded-xl border border-white/10 bg-white/[0.03] px-3 py-2.5 text-[13px] outline-none focus:border-cyan/40"
            />
          </label>
        </div>

        <div className="mt-3 flex flex-wrap items-center gap-3">
          <button
            type="button"
            onClick={sendDirect}
            className="inline-flex items-center gap-2 rounded-xl border border-cyan/30 bg-cyan/10 px-4 py-2.5 text-[12.5px] font-bold text-cyan"
          >
            <Send size={14} /> Gönder
          </button>
          {dmSent && (
            <span className="flex items-center gap-1.5 font-mono text-[10.5px] text-lime">
              <Check size={12} /> {dmSent}
            </span>
          )}
        </div>
      </Panel>

      <Panel title="Gönderim geçmişi" flush>
        <div className="overflow-x-auto" tabIndex={0}>
          <table className={tableCx}>
            <thead>
              <tr>
                <th className={thCx}>Başlık</th>
                <th className={thCx}>Kitle</th>
                <th className={thCx}>Gönderim</th>
                <th className={thCx}>Açılma</th>
              </tr>
            </thead>
            <tbody>
              {history.map((h) => (
                <tr key={h.id}>
                  <td className={cx(tdCx, "font-medium")}>{h.title}</td>
                  <td className={cx(tdCx, "text-mist")}>{h.audience}</td>
                  <td className={cx(tdCx, "font-mono text-[11px] text-mist")}>{h.sent}</td>
                  <td className={cx(tdCx, "font-mono")}>{h.opened ? `${h.opened}%` : "—"}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </Panel>
    </div>
  );
}

/* -------------------------------- Flags -------------------------------- */

export function Flags() {
  const [flags, setFlags] = useState<FeatureFlag[]>(FLAGS);
  const [maintenance, setMaintenance] = useState(
    () => FLAGS.find((f) => f.key === "maintenance")?.enabled ?? false,
  );
  const visibleFlags = flags.filter((f) => f.key !== "maintenance");

  const update = (key: string, patch: Partial<FeatureFlag>) => {
    setFlags((prev) => prev.map((f) => (f.key === key ? { ...f, ...patch } : f)));
    void saveRecord("flags", key, patch);
  };

  return (
    <div className="grid gap-6">
      <SectionHead
        title="Feature Flags"
        sub="Özellikleri kullanıcı yüzdesine göre aç. Değişiklikler anında uygulanır."
        action={<Badge tone="cyan">{visibleFlags.filter((f) => f.enabled).length} açık</Badge>}
      />

      <Panel className="border-amber-300/20 bg-amber-300/[0.04]">
        <div className="flex items-center gap-3">
          <span className="grid h-9 w-9 place-items-center rounded-lg border border-amber-300/25 bg-amber-300/10 text-amber-200">
            <Lock size={16} />
          </span>
          <div>
            <p className="text-[13px] font-semibold">Bakım modu</p>
            <p className="text-[11.5px] text-mist">Açıkken yalnızca yöneticiler uygulamaya girebilir.</p>
          </div>
          <div className="ml-auto">
            <Toggle
              checked={maintenance}
              onChange={(next) => {
                setMaintenance(next);
                void saveRecord("flags", "maintenance", {
                  key: "maintenance",
                  name: "Bakım modu",
                  description: "Açıkken yalnızca yöneticiler uygulamaya girer",
                  enabled: next,
                  rollout: next ? 100 : 0,
                });
              }}
              label="Bakım modu"
            />
          </div>
        </div>
      </Panel>

      <div className="grid gap-3">
        {visibleFlags.map((f) => (
          <article key={f.key} className="rounded-2xl border border-white/8 bg-[#0a1524]/80 p-4">
            <div className="flex flex-wrap items-start gap-3">
              <div className="min-w-0 flex-1">
                <div className="flex flex-wrap items-center gap-2">
                  <h3 className="text-[13.5px] font-semibold">{f.name}</h3>
                  <code className="rounded border border-white/10 bg-black/25 px-1.5 py-0.5 font-mono text-[9.5px] text-cyan">
                    {f.key}
                  </code>
                  <Badge tone={f.enabled ? "green" : "neutral"} dot>
                    {f.enabled ? "yayında" : "kapalı"}
                  </Badge>
                </div>
                <p className="mt-1 text-[12px] text-mist">{f.description}</p>
              </div>
              <Toggle
                checked={f.enabled}
                onChange={(next) => update(f.key, { enabled: next })}
                label={`${f.name} aç/kapat`}
              />
            </div>

            <div className="mt-3 flex items-center gap-3">
              <span className="font-mono text-[9.5px] tracking-[0.1em] text-mist uppercase">Kullanıcı payı</span>
              <input
                type="range"
                min={0}
                max={100}
                step={5}
                value={f.rollout}
                onChange={(e) => update(f.key, { rollout: Number(e.target.value) })}
                aria-label={`${f.name} yayın yüzdesi`}
                className="h-1 flex-1 accent-cyan"
              />
              <span className="w-10 text-right font-mono text-[11px] text-cyan">{f.rollout}%</span>
            </div>
          </article>
        ))}
      </div>
    </div>
  );
}

/* ------------------------------- Audit log ----------------------------- */

const auditTone: Record<string, "neutral" | "amber" | "red"> = {
  info: "neutral",
  warning: "amber",
  critical: "red",
};

export function AuditLog() {
  const [q, setQ] = useState("");
  const [sev, setSev] = useState<"all" | "info" | "warning" | "critical">("all");
  const [actor, setActor] = useState("all");
  const [day, setDay] = useState("all");
  const [kind, setKind] = useState("all");

  const actors = Array.from(new Set(AUDIT.map((a) => a.actor)));
  const days = Array.from(new Set(AUDIT.map((a) => a.time.split(" ").slice(0, 2).join(" "))));
  const dayOf = (time: string) => time.split(" ").slice(0, 2).join(" ");
  const isSystem = (name: string) => !name.startsWith("@");
  const kindOf = (action: string) => {
    const value = action.toLowerCase();
    if (value.includes("jeton") || value.includes("coin") || value.includes("yükle")) return "coins";
    if (
      value.includes("ban") ||
      value.includes("moder") ||
      value.includes("içerik") ||
      value.includes("mesaj") ||
      value.includes("sustur")
    ) return "moderation";
    if (value.includes("ekip") || value.includes("rol") || value.includes("davet")) return "team";
    if (value.includes("özellik") || value.includes("yayın") || value.includes("ayar") || value.includes("duyuru")) return "content";
    return "other";
  };

  const rows = AUDIT.filter((a) => {
    const text = `${a.actor} ${a.action} ${a.target} ${a.ip}`.toLowerCase();
    return (
      (sev === "all" || a.severity === sev) &&
      (actor === "all" || a.actor === actor) &&
      (kind === "all" || kindOf(a.action) === kind) &&
      (!q || text.includes(q.toLowerCase())) &&
      (day === "all" || dayOf(a.time) === day)
    );
  });

  const exportCsv = () =>
    downloadCsv(
      `denetim-kaydi-${new Date().toISOString().slice(0, 10)}.csv`,
      rows.map((a) => ({
        id: a.id,
        zaman: a.time,
        yonetici: a.actor,
        islem: a.action,
        hedef: a.target,
        ip: a.ip,
        seviye: a.severity,
      })),
    );

  return (
    <div className="grid gap-6">
      <SectionHead
        title="Denetim Kaydı"
        sub="Yönetici işlemleri ve sistem olayları. Kayıtlar değiştirilemez."
        action={
          <div className="flex items-center gap-2">
            <Badge tone="neutral">{rows.length} kayıt</Badge>
            <MiniAction onClick={exportCsv}>CSV indir</MiniAction>
          </div>
        }
      />

      <div className="flex flex-wrap items-center gap-2">
        <input
          value={q}
          onChange={(e) => setQ(e.target.value)}
          placeholder="Kişi, işlem, hedef veya IP ara"
          aria-label="Denetim kaydında ara"
          className="min-w-[240px] flex-1 rounded-xl border border-white/10 bg-white/[0.03] px-3 py-2.5 text-[13px] outline-none placeholder:text-mist/60 focus:border-cyan/40"
        />
        <select
          value={actor}
          onChange={(e) => setActor(e.target.value)}
          aria-label="Yöneticiye göre filtrele"
          className="rounded-xl border border-white/10 bg-[#0a1524] px-3 py-2.5 text-[12.5px] outline-none focus:border-cyan/40"
        >
          <option value="all">Tüm yöneticiler</option>
          {actors.map((a) => (
            <option key={a} value={a}>
              {isSystem(a) ? `${a} (sistem)` : a}
            </option>
          ))}
        </select>
        <select
          value={kind}
          onChange={(e) => setKind(e.target.value)}
          aria-label="İşlem türüne göre filtrele"
          className="rounded-xl border border-white/10 bg-[#0a1524] px-3 py-2.5 text-[12.5px] outline-none focus:border-cyan/40"
        >
          <option value="all">Tüm işlem türleri</option>
          <option value="coins">Jeton işlemleri</option>
          <option value="moderation">Moderasyon</option>
          <option value="team">Ekip ve roller</option>
          <option value="content">İçerik ve ayarlar</option>
          <option value="other">Diğer</option>
        </select>
        <select
          value={day}
          onChange={(e) => setDay(e.target.value)}
          aria-label="Güne göre filtrele"
          className="rounded-xl border border-white/10 bg-[#0a1524] px-3 py-2.5 font-mono text-[12px] text-paper/80 outline-none focus:border-cyan/40"
        >
          <option value="all">Tüm günler</option>
          {days.map((d) => (
            <option key={d} value={d}>{d}</option>
          ))}
        </select>
        <div className="flex flex-wrap gap-1.5">
          {(
            [
              ["all", "Tümü"],
              ["info", "Bilgi"],
              ["warning", "Uyarı"],
              ["critical", "Kritik"],
            ] as const
          ).map(([k, label]) => (
            <Chip key={k} active={sev === k} onClick={() => setSev(k)}>
              {label}
            </Chip>
          ))}
        </div>
      </div>

      <Panel flush>
        <div className="overflow-x-auto" tabIndex={0}>
          <table className={tableCx}>
            <thead>
              <tr>
                <th className={thCx}>Zaman</th>
                <th className={thCx}>Yönetici</th>
                <th className={thCx}>İşlem</th>
                <th className={thCx}>Hedef</th>
                <th className={thCx}>IP</th>
                <th className={thCx}>Seviye</th>
              </tr>
            </thead>
            <tbody>
              {rows.map((a) => (
                <tr key={a.id} className="transition-colors hover:bg-white/[0.03]">
                  <td className={cx(tdCx, "font-mono text-[11px] whitespace-nowrap text-mist")}>{a.time}</td>
                  <td className={cx(tdCx, "font-mono text-[11.5px]")}>{a.actor}</td>
                  <td className={tdCx}>{a.action}</td>
                  <td className={cx(tdCx, "font-mono text-[11px] text-cyan")}>{a.target}</td>
                  <td className={cx(tdCx, "font-mono text-[11px] text-mist")}>{a.ip}</td>
                  <td className={tdCx}>
                    <Badge tone={auditTone[a.severity]}>{a.severity}</Badge>
                  </td>
                </tr>
              ))}
              {rows.length === 0 && (
                <tr>
                  <td colSpan={6} className="px-3 py-10 text-center text-[12.5px] text-mist">
                    Kayıt bulunamadı.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </Panel>
    </div>
  );
}

/* --------------------------------- Team -------------------------------- */

const ROLES: { key: Role; label: string }[] = [
  { key: "owner", label: "Sahip" },
  { key: "admin", label: "Yönetici" },
  { key: "moderator", label: "Moderatör" },
  { key: "support", label: "Destek" },
];

const PERMISSIONS: { name: string; roles: Role[] }[] = [
  { name: "Kullanıcı askıya alma", roles: ["owner", "admin", "moderator"] },
  { name: "İçerik kaldırma", roles: ["owner", "admin", "moderator"] },
  { name: "Rol değiştirme", roles: ["owner", "admin"] },
  { name: "Feature flag yönetimi", roles: ["owner", "admin"] },
  { name: "Ödeme / iade", roles: ["owner"] },
  { name: "Denetim kaydı görüntüleme", roles: ["owner", "admin"] },
  { name: "Destek talebi yanıtlama", roles: ["owner", "admin", "moderator", "support"] },
];

export function Team() {
  const [members, setMembers] = useState<TeamMember[]>(TEAM);
  const [email, setEmail] = useState("");
  const [role, setRole] = useState<Role>("moderator");
  const [matrix, setMatrix] = useState(PERMISSIONS);
  const [matrixSaved, setMatrixSaved] = useState(false);

  const togglePerm = (perm: string, r: Role) => {
    if (r === "owner") return; // sahip rolü kısıtlanamaz
    setMatrix((prev) =>
      prev.map((p) =>
        p.name === perm
          ? {
              ...p,
              roles: p.roles.includes(r)
                ? p.roles.filter((x) => x !== r)
                : [...p.roles, r],
            }
          : p,
      ),
    );
    setMatrixSaved(false);
  };

  const saveMatrix = () => {
    setMatrixSaved(true);
    window.setTimeout(() => setMatrixSaved(false), 2500);
  };

  const invite = () => {
    if (!email.includes("@")) return;
    void createRecord("team", { id: email.trim().toLowerCase(), name: email.split("@")[0], email: email.trim().toLowerCase(), role, lastActive: "—", status: "invited" });
    setMembers((prev) => [
      ...prev,
      {
        id: email.trim().toLowerCase(),
        name: email.split("@")[0],
        email,
        role,
        lastActive: "—",
        status: "invited",
      },
    ]);
    setEmail("");
  };

  return (
    <div className="grid gap-6">
      <SectionHead title="Ekip & Roller" sub="Panel erişimi olan kişiler ve yetki matrisi." />
      <div className="grid gap-4 xl:grid-cols-[1.2fr_1fr]">
        <Panel title="Ekip üyeleri" flush>
          <div className="overflow-x-auto" tabIndex={0}>
            <table className={tableCx}>
              <thead>
                <tr>
                  <th className={thCx}>Kişi</th>
                  <th className={thCx}>Rol</th>
                  <th className={thCx}>Son aktif</th>
                  <th className={thCx}>Durum</th>
                </tr>
              </thead>
              <tbody>
                {members.map((m) => (
                  <tr key={m.id}>
                    <td className={tdCx}>
                      <b className="block text-[12.5px] font-semibold">{m.name}</b>
                      <span className="font-mono text-[10px] text-mist">{m.email}</span>
                    </td>
                    <td className={cx(tdCx, "capitalize text-mist")}>{m.role}</td>
                    <td className={cx(tdCx, "text-[11.5px] text-mist")}>{m.lastActive}</td>
                    <td className={tdCx}>
                      <Badge tone={m.status === "active" ? "green" : "amber"} dot>
                        {m.status === "active" ? "aktif" : "davetli"}
                      </Badge>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </Panel>

        <Panel title="Davet gönder">
          <div className="grid gap-2.5">
            <input
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              placeholder="ad@sirket.com"
              aria-label="Davet edilecek e-posta"
              className="rounded-xl border border-white/10 bg-white/[0.03] px-3 py-2.5 text-[13px] outline-none placeholder:text-mist/60 focus:border-cyan/40"
            />
            <select
              value={role}
              onChange={(e) => setRole(e.target.value as Role)}
              aria-label="Rol"
              className="rounded-xl border border-white/10 bg-[#0a1524] px-3 py-2.5 text-[13px] outline-none focus:border-cyan/40"
            >
              {ROLES.filter((r) => r.key !== "owner").map((r) => (
                <option key={r.key} value={r.key}>
                  {r.label}
                </option>
              ))}
            </select>
            <button
              type="button"
              onClick={invite}
              className="rounded-xl bg-gradient-to-r from-cyan to-sky px-4 py-2.5 text-[12.5px] font-bold text-[#03101c]"
            >
              Davet gönder
            </button>
            <p className="text-[11px] text-mist">
              Davet bağlantısı 48 saat geçerlidir. Rol, davet kabul edildiğinde
              uygulanır.
            </p>
          </div>
        </Panel>
      </div>

      <Panel
        title="Yetki matrisi"
        sub="Hücreye tıklayarak rolün yetkisini aç veya kapat. Sahip rolü her zaman tam yetkilidir."
        action={
          <div className="flex items-center gap-2">
            {matrixSaved && (
              <span className="flex items-center gap-1.5 font-mono text-[10px] text-lime">
                <Check size={11} /> kaydedildi
              </span>
            )}
            <MiniAction onClick={saveMatrix}>Matrisi kaydet</MiniAction>
          </div>
        }
      >
        <div className="overflow-x-auto" tabIndex={0}>
          <table className={tableCx}>
            <thead>
              <tr>
                <th className={thCx}>Yetki</th>
                {ROLES.map((r) => (
                  <th key={r.key} className={cx(thCx, "text-center")}>{r.label}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {matrix.map((p) => (
                <tr key={p.name}>
                  <td className={tdCx}>{p.name}</td>
                  {ROLES.map((r) => (
                    <td key={r.key} className={cx(tdCx, "text-center")}>
                      <button
                        type="button"
                        onClick={() => togglePerm(p.name, r.key)}
                        disabled={r.key === "owner"}
                        aria-pressed={p.roles.includes(r.key)}
                        aria-label={`${p.name} · ${r.label}`}
                        className={cx(
                          "mx-auto grid h-6 w-6 place-items-center rounded-md border transition-colors",
                          p.roles.includes(r.key)
                            ? "border-lime/30 bg-lime/10 text-lime"
                            : "border-white/10 text-mist/40 hover:border-white/25",
                          r.key === "owner" && "cursor-default opacity-70",
                        )}
                      >
                        {p.roles.includes(r.key) ? (
                          <Check size={13} />
                        ) : (
                          <span className="text-[11px]">—</span>
                        )}
                      </button>
                    </td>
                  ))}
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </Panel>
    </div>
  );
}

/* ------------------------------- Settings ------------------------------ */

export function SettingsPanel() {
  const [saved, setSaved] = useState(false);
  const [signup, setSignup] = useState(true);
  const [verify, setVerify] = useState(true);
  const [ageCheck, setAgeCheck] = useState(true);
  const [autoFilter, setAutoFilter] = useState(true);
  const [retention, setRetention] = useState("90");
  const twoFactor = true;

  useEffect(() => {
    const stored = SETTINGS.retentionDays;
    if (stored) setRetention(String(stored));
    if (typeof SETTINGS.siteName === "string") setSiteName(SETTINGS.siteName);
    if (typeof SETTINGS.supportEmail === "string") setEmail(SETTINGS.supportEmail);
    for (const [key, set] of [["signup", setSignup], ["verify", setVerify], ["ageCheck", setAgeCheck], ["autoFilter", setAutoFilter]] as const) {
      if (typeof SETTINGS[key] === "boolean") set(SETTINGS[key] as boolean);
    }
  }, []);
  const [siteName, setSiteName] = useState("Websachat");
  const [email, setEmail] = useState("support@websachat.com");

  const save = () => {
    void saveRecord("settings", "main", {
      siteName, supportEmail: email, signup, verify, ageCheck, autoFilter, retentionDays: Number(retention),
    });
    setSaved(true);
    window.setTimeout(() => setSaved(false), 2200);
  };

  return (
    <div className="grid gap-6">
      <SectionHead
        title="Ayarlar"
        sub="Platform genelindeki davranış ve entegrasyon durumu."
        action={
          <button
            type="button"
            onClick={save}
            className="rounded-xl bg-gradient-to-r from-cyan to-sky px-4 py-2 text-[12px] font-bold text-[#03101c]"
          >
            {saved ? "Kaydedildi" : "Değişiklikleri kaydet"}
          </button>
        }
      />

      <div className="grid gap-4 lg:grid-cols-2">
        <Panel title="Genel">
          <div className="grid gap-3">
            <label className="grid gap-1.5">
              <span className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">Platform adı</span>
              <input
                value={siteName}
                onChange={(e) => setSiteName(e.target.value)}
                className="rounded-xl border border-white/10 bg-white/[0.03] px-3 py-2.5 text-[13px] outline-none focus:border-cyan/40"
              />
            </label>
            <label className="grid gap-1.5">
              <span className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">Destek e-postası</span>
              <input
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                className="rounded-xl border border-white/10 bg-white/[0.03] px-3 py-2.5 text-[13px] outline-none focus:border-cyan/40"
              />
            </label>
            <label className="grid gap-1.5">
              <span className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">Saat dilimi</span>
              <select
                defaultValue="Europe/Istanbul"
                aria-label="Saat dilimi"
                className="rounded-xl border border-white/10 bg-[#0a1524] px-3 py-2.5 text-[13px] outline-none focus:border-cyan/40"
              >
                <option>Europe/Istanbul</option>
                <option>Europe/Berlin</option>
                <option>UTC</option>
              </select>
            </label>
          </div>
        </Panel>

        <Panel title="Kayıt ve güvenlik">
          <ul className="grid gap-3">
            {[
              { label: "Yeni kayıtlar açık", hint: "Kapalıyken yalnızca davetle kayıt", value: signup, set: setSignup, locked: false },
              { label: "E-posta doğrulama zorunlu", hint: "Doğrulanmamış hesaplar kısıtlı", value: verify, set: setVerify, locked: false },
              { label: "18+ yaş kontrolü", hint: "Belirli odalar için yaş doğrulaması", value: ageCheck, set: setAgeCheck, locked: false },
              {
                label: "Yönetici iki adımlı giriş",
                hint: "Panel erişiminde 6 haneli kod · tüm roller için zorunlu",
                value: twoFactor,
                set: () => {},
                locked: true,
              },
            ].map((row) => (
              <li key={row.label} className="flex items-start gap-3">
                <div className="min-w-0">
                  <p className="text-[12.5px] font-medium">{row.label}</p>
                  <p className="text-[11px] text-mist">{row.hint}</p>
                </div>
                <div className="ml-auto">
                  {row.locked ? (
                    <Badge tone="green" dot>
                      zorunlu
                    </Badge>
                  ) : (
                    <Toggle checked={row.value} onChange={row.set} label={row.label} />
                  )}
                </div>
              </li>
            ))}
          </ul>
        </Panel>
      </div>

      <div className="grid gap-4 lg:grid-cols-2">
        <Panel title="Moderasyon">
          <div className="grid gap-3">
            <div className="flex items-start gap-3">
              <div>
                <p className="text-[12.5px] font-medium">Otomatik içerik filtresi</p>
                <p className="text-[11px] text-mist">Mesaj ve yayınlarda otomatik tarama</p>
              </div>
              <div className="ml-auto">
                <Toggle checked={autoFilter} onChange={setAutoFilter} label="Otomatik içerik filtresi" />
              </div>
            </div>
            <label className="grid gap-1.5">
              <span className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">Otomatik gizleme eşiği</span>
              <select
                defaultValue="Yüksek"
                aria-label="Otomatik gizleme eşiği"
                className="rounded-xl border border-white/10 bg-[#0a1524] px-3 py-2.5 text-[13px] outline-none focus:border-cyan/40"
              >
                <option>Düşük</option>
                <option>Orta</option>
                <option>Yüksek</option>
              </select>
            </label>
            <p className="rounded-xl border border-white/8 bg-white/[0.02] p-3 text-[11px] leading-relaxed text-mist">
              Eşik yükseldikçe daha az içerik otomatik gizlenir; kuyruk yöneticiye
              daha fazla rapor bırakır.
            </p>
          </div>
        </Panel>

        <Panel title="Entegrasyonlar">
          <ul className="grid gap-2.5">
            {[
              { icon: <Server size={14} />, name: "Cloudflare Workers API", value: "yapılandırılmadı", ok: false },
              { icon: <Globe size={14} />, name: "Neon veritabanı", value: "yapılandırılmadı", ok: false },
              { icon: <Smartphone size={14} />, name: "FCM / APNs", value: "yapılandırılmadı", ok: false },
              { icon: <ShieldAlert size={14} />, name: "Agora / RealtimeKit", value: "/v1/admin/agora-usage bekliyor", ok: false },
              { icon: <Wallet size={14} />, name: "Ödeme sağlayıcı", value: "yapılandırılmadı", ok: false },
            ].map((i) => (
              <li key={i.name} className="flex items-center gap-2.5 border-b border-white/6 pb-2.5 text-[12px]">
                <span className="text-mist">{i.icon}</span>
                <span className="text-paper/80">{i.name}</span>
                <Badge tone={i.ok ? "green" : "amber"} dot>
                  {i.value}
                </Badge>
              </li>
            ))}
          </ul>
        </Panel>
      </div>

      <Panel title="Veri ve yasal" sub="Hesap silme ve veri talepleri">
        <div className="grid gap-3 sm:grid-cols-3">
          {[
            ["Silme talebi", "—"],
            ["Veri dışa aktarma", "—"],
          ].map(([k, v]) => (
            <div key={k} className="rounded-xl border border-white/8 bg-white/[0.02] p-3">
              <p className="font-mono text-[9.5px] tracking-[0.1em] text-mist uppercase">{k}</p>
              <p className="mt-1 text-[13px] font-semibold">{v}</p>
            </div>
          ))}
          <label className="rounded-xl border border-white/8 bg-white/[0.02] p-3">
            <span className="font-mono text-[9.5px] tracking-[0.1em] text-mist uppercase">
              Denetim kaydı saklama
            </span>
            <select
              value={retention}
              onChange={(event) => {
                setRetention(event.target.value);
                void saveRecord("settings", "main", { retentionDays: Number(event.target.value) });
              }}
              aria-label="Denetim kaydı saklama süresi"
              className="mt-1.5 w-full rounded-lg border border-white/10 bg-[#0a1524] px-2 py-1.5 text-[12.5px] outline-none focus:border-cyan/40"
            >
              <option value="30">30 gün</option>
              <option value="90">90 gün</option>
              <option value="180">180 gün</option>
              <option value="365">365 gün</option>
            </select>
          </label>
        </div>
        <p className="mt-3 text-[11px] leading-relaxed text-mist">
          Denetim kaydı seçilen süre sonunda silinir; CSV dışa aktarma bu süreden bağımsızdır.
          Silme talepleri 30 gün içinde tamamlanır, yedekler 90 gün içinde temizlenir. Bu süreler
          Gizlilik Politikası ile aynıdır.
        </p>
      </Panel>
    </div>
  );
}
