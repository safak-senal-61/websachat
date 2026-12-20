"use client";

import { useEffect, useState } from "react";
import type { FormEvent, ReactNode } from "react";
import {
  EMPTY_CF,
  cfCall,
  cfReady,
  clearCf,
  loadCf,
  saveCf,
  type CfConfig,
  type CfMode,
} from "./cloudflare";
import { Badge, Chip, EmptyState, Kpi, MiniAction, Panel, SectionHead, cx } from "./ui";

const input =
  "w-full min-w-0 rounded-xl border border-white/10 bg-white/[0.03] px-3 py-2.5 text-[13px] text-paper outline-none placeholder:text-mist/50 focus:border-cyan/40";

function Field({ label, hint, children }: { label: string; hint?: string; children: ReactNode }) {
  return (
    <label className="grid min-w-0 gap-1.5">
      <span className="font-mono text-[9.5px] tracking-[0.14em] text-mist uppercase">{label}</span>
      {children}
      {hint && <span className="text-[11px] leading-snug text-mist/80">{hint}</span>}
    </label>
  );
}

type Row = Record<string, unknown>;
type Status = "idle" | "loading" | "ok" | "error";

export function CloudflarePanel({ onStatus }: { onStatus?: (ok: boolean) => void }) {
  const [cfg, setCfg] = useState<CfConfig>(EMPTY_CF);
  const [status, setStatus] = useState<Status>("idle");
  const [message, setMessage] = useState("");
  const [zone, setZone] = useState<Row | null>(null);
  const [projects, setProjects] = useState<Row[]>([]);
  const [deployments, setDeployments] = useState<Row[]>([]);
  const [workers, setWorkers] = useState<Row[]>([]);
  const [dns, setDns] = useState<Row[]>([]);
  const [traffic, setTraffic] = useState<Row[]>([]);
  const [notes, setNotes] = useState<string[]>([]);
  const [busy, setBusy] = useState("");

  const set = <K extends keyof CfConfig>(k: K, v: CfConfig[K]) => setCfg((c) => ({ ...c, [k]: v }));

  useEffect(() => {
    const stored = loadCf();
    setCfg(stored);
    if (cfReady(stored)) void connect(stored, true);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  async function connect(c: CfConfig, silent = false) {
    setStatus("loading");
    setMessage("");
    const problems: string[] = [];
    try {
      await cfCall(c, "verify");
    } catch (e) {
      setStatus("error");
      setMessage(e instanceof Error ? e.message : "Doğrulama başarısız");
      onStatus?.(false);
      return;
    }
    saveCf(c);

    const tryOp = async <T,>(label: string, enabled: boolean, fn: () => Promise<T>, on: (v: T) => void) => {
      if (!enabled) return;
      try {
        on(await fn());
      } catch (e) {
        problems.push(`${label}: ${e instanceof Error ? e.message : "başarısız"}`);
      }
    };

    await Promise.all([
      tryOp("Alan adı", !!c.zoneId, () => cfCall<Row>(c, "zone"), (r) => setZone(r.result ?? null)),
      tryOp("DNS", !!c.zoneId, () => cfCall<Row[]>(c, "dns"), (r) => setDns(r.result ?? [])),
      tryOp("Pages", !!c.accountId, () => cfCall<Row[]>(c, "pagesProjects"), (r) => setProjects(r.result ?? [])),
      tryOp("Workers", !!c.accountId, () => cfCall<Row[]>(c, "workers"), (r) => setWorkers(r.result ?? [])),
      tryOp(
        "Dağıtımlar",
        !!c.accountId && !!c.project,
        () => cfCall<Row[]>(c, "pagesDeployments"),
        (r) => setDeployments(r.result ?? []),
      ),
      tryOp("Trafik", !!c.zoneId, () => cfCall(c, "analytics"), (r) => {
        const data = r.data as { viewer?: { zones?: { httpRequests1dGroups?: Row[] }[] } } | undefined;
        setTraffic(data?.viewer?.zones?.[0]?.httpRequests1dGroups ?? []);
      }),
    ]);

    setNotes(problems);
    setStatus("ok");
    onStatus?.(true);
    if (!silent) setMessage("Bağlantı doğrulandı.");
  }

  const submit = (e: FormEvent) => {
    e.preventDefault();
    if (!cfReady(cfg)) {
      setStatus("error");
      setMessage(
        cfg.mode === "token" ? "API token girin." : "Cloudflare e-postasını ve Global API Key değerini girin.",
      );
      return;
    }
    void connect(cfg);
  };

  const disconnect = () => {
    clearCf();
    setCfg(EMPTY_CF);
    setStatus("idle");
    setZone(null);
    setProjects([]);
    setDeployments([]);
    setWorkers([]);
    setDns([]);
    setTraffic([]);
    setNotes([]);
    setMessage("Bağlantı kaldırıldı; kayıtlı bilgiler silindi.");
    onStatus?.(false);
  };

  const action = async (op: "purge" | "pagesRedeploy", label: string) => {
    if (op === "purge" && !window.confirm("Tüm önbellek temizlensin mi?")) return;
    setBusy(op);
    try {
      await cfCall(cfg, op);
      setMessage(`${label} başarılı.`);
      if (op === "pagesRedeploy") {
        const r = await cfCall<Row[]>(cfg, "pagesDeployments");
        setDeployments(r.result ?? []);
      }
    } catch (e) {
      setStatus("error");
      setMessage(`${label}: ${e instanceof Error ? e.message : "başarısız"}`);
    } finally {
      setBusy("");
    }
  };

  const connected = status === "ok";
  const sumReq = traffic.reduce((s, d) => s + Number((d.sum as Row)?.requests ?? 0), 0);
  const sumViews = traffic.reduce((s, d) => s + Number((d.sum as Row)?.pageViews ?? 0), 0);
  const sumThreat = traffic.reduce((s, d) => s + Number((d.sum as Row)?.threats ?? 0), 0);
  const sumUniq = traffic.reduce((s, d) => s + Number((d.uniq as Row)?.uniques ?? 0), 0);
  const nf = (n: number) => n.toLocaleString("tr-TR");
  const str = (v: unknown) => (typeof v === "string" || typeof v === "number" ? String(v) : "—");

  return (
    <div className="grid gap-6">
      <SectionHead
        title="Cloudflare"
        sub="websachat.com alan adı, Pages projesi ve Workers için API bağlantısı."
        action={
          <Badge tone={connected ? "green" : status === "error" ? "red" : "neutral"} dot>
            {connected ? "Bağlı" : status === "loading" ? "Bağlanıyor" : status === "error" ? "Hata" : "Bağlı değil"}
          </Badge>
        }
      />

      <div className="grid gap-4 lg:grid-cols-[minmax(0,1.1fr)_minmax(0,0.9fr)]">
        <Panel title="Bağlantı formu" sub="Kimlik doğrulama yöntemini seçin.">
          <form onSubmit={submit} className="grid gap-4" noValidate>
            <div className="flex flex-wrap gap-2" role="radiogroup" aria-label="Kimlik doğrulama yöntemi">
              {(
                [
                  ["token", "API Token (önerilen)"],
                  ["global", "Global API Key"],
                ] as [CfMode, string][]
              ).map(([m, label]) => (
                <Chip key={m} active={cfg.mode === m} onClick={() => set("mode", m)}>
                  {label}
                </Chip>
              ))}
            </div>

            {cfg.mode === "token" ? (
              <Field
                label="API Token"
                hint="Yetkiler: Zone Read, DNS Read, Cache Purge, Analytics Read, Pages Edit, Workers Scripts Read."
              >
                <input
                  type="password"
                  autoComplete="off"
                  className={input}
                  value={cfg.token}
                  onChange={(e) => set("token", e.target.value)}
                  placeholder="Cloudflare API token"
                />
              </Field>
            ) : (
              <div className="grid gap-4 sm:grid-cols-2">
                <Field label="Cloudflare e-postası">
                  <input
                    type="email"
                    autoComplete="off"
                    className={input}
                    value={cfg.email}
                    onChange={(e) => set("email", e.target.value)}
                    placeholder="hesap@ornek.com"
                  />
                </Field>
                <Field label="Global API Key">
                  <input
                    type="password"
                    autoComplete="off"
                    className={input}
                    value={cfg.key}
                    onChange={(e) => set("key", e.target.value)}
                    placeholder="Global API Key"
                  />
                </Field>
                <p className="text-[11.5px] leading-snug text-[#ffcf8a] sm:col-span-2">
                  Global API Key hesabın tamamına erişir. Mümkünse kapsamı sınırlı bir API token kullanın.
                </p>
              </div>
            )}

            <div className="grid gap-4 sm:grid-cols-2">
              <Field label="Account ID" hint="Pages ve Workers için gerekli.">
                <input
                  className={input}
                  value={cfg.accountId}
                  onChange={(e) => set("accountId", e.target.value.trim())}
                  placeholder="32 karakterlik hesap kimliği"
                />
              </Field>
              <Field label="Zone ID (websachat.com)" hint="Alan adı genel bakış sayfasının sağ sütununda.">
                <input
                  className={input}
                  value={cfg.zoneId}
                  onChange={(e) => set("zoneId", e.target.value.trim())}
                  placeholder="32 karakterlik bölge kimliği"
                />
              </Field>
              <Field label="Pages proje adı">
                <input
                  className={input}
                  value={cfg.project}
                  onChange={(e) => set("project", e.target.value.trim())}
                  placeholder="websachat"
                />
              </Field>
            </div>

            <div className="flex flex-wrap items-center gap-2">
              <button
                type="submit"
                disabled={status === "loading"}
                className="rounded-xl bg-gradient-to-r from-cyan to-sky px-4 py-2.5 text-[12.5px] font-bold text-[#03101c] disabled:opacity-60"
              >
                {status === "loading" ? "Doğrulanıyor…" : "Bağlan ve doğrula"}
              </button>
              <MiniAction tone="danger" onClick={disconnect}>
                Bağlantıyı kaldır
              </MiniAction>
            </div>

            {message && (
              <p
                role="status"
                className={cx(
                  "text-[12px] leading-snug break-words",
                  status === "error" ? "text-[#ff9a9a]" : "text-lime",
                )}
              >
                {message}
              </p>
            )}
            {notes.length > 0 && (
              <ul className="grid gap-1 text-[11.5px] text-[#ffcf8a]">
                {notes.map((n) => (
                  <li key={n} className="break-words">
                    {n}
                  </li>
                ))}
              </ul>
            )}
          </form>
        </Panel>

        <Panel title="Gizlilik" sub="Bilgileriniz nasıl işlenir.">
          <ul className="grid gap-2.5 text-[12px] leading-relaxed text-mist">
            <li>Token ve Global API Key yalnızca bu sekmede tutulur; sekme kapanınca silinir.</li>
            <li>Account ID, Zone ID ve proje adı bu cihazda saklanır, gizli değildir.</li>
            <li>İstekler yalnızca izinli işlemlerle (doğrulama, DNS, Pages, Workers, trafik, önbellek temizleme) Cloudflare'a iletilir; vekil uç hiçbir bilgiyi saklamaz.</li>
            <li>Yönetici girişi şu an tarayıcı tarafında olduğundan, vekil ucu Cloudflare Access ile korumak önerilir.</li>
          </ul>
        </Panel>
      </div>

      {connected && (
        <>
          <div className="grid grid-cols-2 gap-3 lg:grid-cols-4">
            <Kpi label="İstek (7 gün)" value={traffic.length ? nf(sumReq) : "—"} />
            <Kpi label="Sayfa görüntüleme" value={traffic.length ? nf(sumViews) : "—"} />
            <Kpi label="Tekil ziyaretçi" value={traffic.length ? nf(sumUniq) : "—"} />
            <Kpi label="Engellenen tehdit" value={traffic.length ? nf(sumThreat) : "—"} />
          </div>

          <div className="grid gap-4 lg:grid-cols-2">
            <Panel
              title="Alan adı"
              action={
                <MiniAction onClick={() => void action("purge", "Önbellek temizleme")}>
                  {busy === "purge" ? "Temizleniyor…" : "Önbelleği temizle"}
                </MiniAction>
              }
            >
              {zone ? (
                <dl className="grid gap-2 text-[12.5px]">
                  {[
                    ["Ad", str(zone.name)],
                    ["Durum", str(zone.status)],
                    ["Plan", str((zone.plan as Row)?.name)],
                    ["Name server", Array.isArray(zone.name_servers) ? (zone.name_servers as string[]).join(", ") : "—"],
                  ].map(([k, v]) => (
                    <div key={k} className="flex min-w-0 flex-wrap justify-between gap-x-3 gap-y-0.5">
                      <dt className="text-mist">{k}</dt>
                      <dd className="min-w-0 break-words text-paper/90">{v}</dd>
                    </div>
                  ))}
                </dl>
              ) : (
                <EmptyState compact title="Zone ID girilmedi" body="Alan adı bilgisi için Zone ID ekleyip yeniden bağlanın." />
              )}
            </Panel>

            <Panel
              title="Pages dağıtımları"
              action={
                <MiniAction onClick={() => void action("pagesRedeploy", "Yeni dağıtım")}>
                  {busy === "pagesRedeploy" ? "Başlatılıyor…" : "Yeniden dağıt"}
                </MiniAction>
              }
            >
              {deployments.length ? (
                <ul className="grid gap-2">
                  {deployments.map((d) => (
                    <li key={str(d.id)} className="flex min-w-0 items-center justify-between gap-2 text-[12px]">
                      <span className="min-w-0 truncate font-mono text-paper/80">
                        {str(d.short_id)} · {str(d.environment)}
                      </span>
                      <Badge tone={str((d.latest_stage as Row)?.status) === "success" ? "green" : "amber"}>
                        {str((d.latest_stage as Row)?.status)}
                      </Badge>
                    </li>
                  ))}
                </ul>
              ) : (
                <EmptyState compact title="Dağıtım yok" body="Account ID ve proje adını kontrol edin." />
              )}
            </Panel>

            <Panel title="Pages projeleri">
              {projects.length ? (
                <ul className="grid gap-2 text-[12.5px]">
                  {projects.map((p) => (
                    <li key={str(p.name)} className="min-w-0">
                      <b className="text-paper">{str(p.name)}</b>
                      <span className="block truncate text-[11.5px] text-mist">
                        {Array.isArray(p.domains) ? (p.domains as string[]).join(", ") : str(p.subdomain)}
                      </span>
                    </li>
                  ))}
                </ul>
              ) : (
                <EmptyState compact title="Proje yok" body="Account ID girildiğinde projeler listelenir." />
              )}
            </Panel>

            <Panel title="Workers">
              {workers.length ? (
                <ul className="grid gap-2 text-[12.5px]">
                  {workers.map((w) => (
                    <li key={str(w.id)} className="flex min-w-0 justify-between gap-2">
                      <b className="min-w-0 truncate text-paper">{str(w.id)}</b>
                      <span className="shrink-0 font-mono text-[11px] text-mist">
                        {str(w.modified_on).slice(0, 10)}
                      </span>
                    </li>
                  ))}
                </ul>
              ) : (
                <EmptyState compact title="Worker yok" body="Account ID girildiğinde Workers listelenir." />
              )}
            </Panel>
          </div>

          <Panel title="DNS kayıtları" flush>
            {dns.length ? (
              <div className="overflow-x-auto">
                <table className="w-full min-w-[480px] border-collapse text-left text-[12px]">
                  <thead>
                    <tr className="font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase">
                      <th className="border-b border-white/8 px-3 py-2.5">Tür</th>
                      <th className="border-b border-white/8 px-3 py-2.5">Ad</th>
                      <th className="border-b border-white/8 px-3 py-2.5">İçerik</th>
                      <th className="border-b border-white/8 px-3 py-2.5">Proxy</th>
                    </tr>
                  </thead>
                  <tbody>
                    {dns.map((r) => (
                      <tr key={str(r.id)}>
                        <td className="border-b border-white/6 px-3 py-2.5 font-mono">{str(r.type)}</td>
                        <td className="border-b border-white/6 px-3 py-2.5 break-all">{str(r.name)}</td>
                        <td className="border-b border-white/6 px-3 py-2.5 break-all text-mist">{str(r.content)}</td>
                        <td className="border-b border-white/6 px-3 py-2.5">{r.proxied ? "Evet" : "Hayır"}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            ) : (
              <div className="p-4">
                <EmptyState compact title="DNS kaydı yok" body="Zone ID girildiğinde kayıtlar listelenir." />
              </div>
            )}
          </Panel>
        </>
      )}
    </div>
  );
}
