import type { ReactNode } from "react";

export function cx(...parts: Array<string | false | null | undefined>) {
  return parts.filter(Boolean).join(" ");
}

/* ------------------------------- Layout -------------------------------- */

export function Panel({
  title,
  action,
  children,
  className,
  sub,
  flush,
}: {
  title?: string;
  action?: ReactNode;
  children: ReactNode;
  className?: string;
  sub?: string;
  flush?: boolean;
}) {
  return (
    <section
      className={cx(
        "min-w-0 rounded-2xl border border-white/8 bg-[#0a1524]/80",
        flush ? "overflow-hidden" : "p-4 sm:p-5",
        className,
      )}
    >
      {(title || action) && (
        <header className="mb-4 flex items-start justify-between gap-3">
          <div>
            {title && (
              <h2 className="font-display text-[15px] font-semibold tracking-[-0.01em] text-paper">
                {title}
              </h2>
            )}
            {sub && <p className="mt-0.5 text-[12px] text-mist">{sub}</p>}
          </div>
          {action}
        </header>
      )}
      {children}
    </section>
  );
}

export function SectionHead({
  title,
  sub,
  action,
}: {
  title: string;
  sub?: string;
  action?: ReactNode;
}) {
  return (
    <div className="mb-6 flex flex-wrap items-end justify-between gap-3">
      <div>
        <h1 className="font-display text-[24px] font-semibold tracking-[-0.03em] text-paper sm:text-[28px]">
          {title}
        </h1>
        {sub && <p className="mt-1 max-w-2xl text-[13px] text-mist">{sub}</p>}
      </div>
      {action}
    </div>
  );
}

/* ------------------------------- Badges -------------------------------- */

const TONES = {
  cyan: "border-cyan/25 bg-cyan/10 text-cyan",
  green: "border-lime/25 bg-lime/10 text-lime",
  amber: "border-amber-300/25 bg-amber-300/10 text-amber-200",
  red: "border-[#ff6b6b]/30 bg-[#ff6b6b]/10 text-[#ff9a9a]",
  neutral: "border-white/12 bg-white/5 text-paper/70",
  violet: "border-[#b79cff]/25 bg-[#b79cff]/10 text-[#cbb8ff]",
} as const;

export function Badge({
  children,
  tone = "neutral",
  dot,
}: {
  children: ReactNode;
  tone?: keyof typeof TONES;
  dot?: boolean;
}) {
  return (
    <span
      className={cx(
        "inline-flex items-center gap-1.5 rounded-full border px-2.5 py-1 font-mono text-[10px] tracking-[0.08em] uppercase",
        TONES[tone],
      )}
    >
      {dot && <i className="h-1.5 w-1.5 rounded-full bg-current" />}
      {children}
    </span>
  );
}

/* -------------------------------- KPIs --------------------------------- */

export function Kpi({
  label,
  value,
  delta,
  hint,
  icon,
}: {
  label: string;
  value: string;
  delta?: number;
  hint?: string;
  icon?: ReactNode;
}) {
  const up = (delta ?? 0) >= 0;
  return (
    <div className="min-w-0 rounded-2xl border border-white/8 bg-[#0a1524]/80 p-3.5 sm:p-4">
      <div className="flex items-center justify-between gap-2">
        <span className="font-mono text-[9px] tracking-[0.12em] text-mist uppercase sm:text-[10px] sm:tracking-[0.14em]">
          {label}
        </span>
        {icon && <span className="text-cyan/80">{icon}</span>}
      </div>
      <div className="mt-3 flex items-end gap-2">
        <b className="truncate font-display text-[20px] leading-none font-semibold tracking-[-0.03em] text-paper sm:text-[26px]">
          {value}
        </b>
        {delta !== undefined && (
          <span
            className={cx(
              "mb-0.5 font-mono text-[11px] font-semibold",
              up ? "text-lime" : "text-[#ff9a9a]",
            )}
          >
            {up ? "+" : ""}
            {delta}%
          </span>
        )}
      </div>
      {hint && <p className="mt-2 text-[11.5px] text-mist/80">{hint}</p>}
    </div>
  );
}

/* ------------------------------- Controls ------------------------------ */

export function Toggle({
  checked,
  onChange,
  label,
}: {
  checked: boolean;
  onChange: (next: boolean) => void;
  label: string;
}) {
  return (
    <button
      type="button"
      role="switch"
      aria-checked={checked}
      aria-label={label}
      onClick={() => onChange(!checked)}
      className={cx(
        "relative h-6 w-11 shrink-0 rounded-full border transition-colors duration-200",
        checked
          ? "border-cyan/40 bg-cyan/25"
          : "border-white/15 bg-white/8",
      )}
    >
      <span
        className={cx(
          "absolute top-1/2 h-4 w-4 -translate-y-1/2 rounded-full transition-[left,background-color] duration-200",
          checked ? "left-[25px] bg-cyan" : "left-[3px] bg-paper/70",
        )}
      />
    </button>
  );
}

export function Chip({
  active,
  children,
  onClick,
}: {
  active?: boolean;
  children: ReactNode;
  onClick?: () => void;
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      className={cx(
        "rounded-full border px-3 py-1.5 font-mono text-[10.5px] tracking-[0.08em] uppercase transition-colors",
        active
          ? "border-cyan/40 bg-cyan/15 text-cyan"
          : "border-white/10 bg-white/[0.03] text-mist hover:border-white/25 hover:text-paper",
      )}
    >
      {children}
    </button>
  );
}

export function MiniAction({
  children,
  onClick,
  tone = "neutral",
}: {
  children: ReactNode;
  onClick?: () => void;
  tone?: "neutral" | "danger" | "good";
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      className={cx(
        "rounded-lg border px-2.5 py-1.5 text-[11.5px] font-semibold transition-colors",
        tone === "danger" &&
          "border-[#ff6b6b]/30 text-[#ff9a9a] hover:bg-[#ff6b6b]/10",
        tone === "good" && "border-lime/25 text-lime hover:bg-lime/10",
        tone === "neutral" &&
          "border-white/12 text-paper/75 hover:border-white/30 hover:text-paper",
      )}
    >
      {children}
    </button>
  );
}

/* -------------------------------- Charts ------------------------------- */

function toPoints(data: number[], w: number, h: number, pad = 4) {
  const min = Math.min(...data);
  const max = Math.max(...data);
  const span = max - min || 1;
  return data.map((v, i) => {
    const x = pad + (i / Math.max(1, data.length - 1)) * (w - pad * 2);
    const y = h - pad - ((v - min) / span) * (h - pad * 2);
    return [x, y] as const;
  });
}

function smoothPath(points: ReadonlyArray<readonly [number, number]>) {
  if (points.length < 2) return "";
  let d = `M ${points[0][0]} ${points[0][1]}`;
  for (let i = 0; i < points.length - 1; i++) {
    const p0 = points[Math.max(0, i - 1)];
    const p1 = points[i];
    const p2 = points[i + 1];
    const p3 = points[Math.min(points.length - 1, i + 2)];
    const c1x = p1[0] + (p2[0] - p0[0]) / 6;
    const c1y = p1[1] + (p2[1] - p0[1]) / 6;
    const c2x = p2[0] - (p3[0] - p1[0]) / 6;
    const c2y = p2[1] - (p3[1] - p1[1]) / 6;
    d += ` C ${c1x} ${c1y}, ${c2x} ${c2y}, ${p2[0]} ${p2[1]}`;
  }
  return d;
}

export function AreaChart({
  data,
  id,
  height = 180,
  format = (n: number) => n.toLocaleString("tr-TR"),
}: {
  data: number[];
  id: string;
  height?: number;
  format?: (n: number) => string;
}) {
  if (data.length < 2) {
    return <EmptyState compact title="Seri verisi yok" body="Grafik, /v1/admin/analytics bağlandığında dolar." />;
  }
  const w = 640;
  const h = height;
  const pts = toPoints(data, w, h, 6);
  const line = smoothPath(pts);
  const area = `${line} L ${pts[pts.length - 1][0]} ${h} L ${pts[0][0]} ${h} Z`;
  const last = data[data.length - 1];
  const first = data[0];
  const change = ((last - first) / first) * 100;

  return (
    <div>
      <svg
        viewBox={`0 0 ${w} ${h}`}
        className="w-full"
        role="img"
        aria-label={`Son 30 gün, ${format(first)} ile ${format(last)} arası`}
      >
        <defs>
          <linearGradient id={id} x1="0" x2="0" y1="0" y2="1">
            <stop offset="0%" stopColor="#1fd3f2" stopOpacity="0.28" />
            <stop offset="100%" stopColor="#1fd3f2" stopOpacity="0" />
          </linearGradient>
        </defs>
        {[0.25, 0.5, 0.75].map((r) => (
          <line
            key={r}
            x1="0"
            x2={w}
            y1={h * r}
            y2={h * r}
            stroke="rgba(243,241,234,0.07)"
            strokeDasharray="3 5"
          />
        ))}
        <path d={area} fill={`url(#${id})`} />
        <path
          d={line}
          fill="none"
          stroke="#1fd3f2"
          strokeWidth="2.2"
          strokeLinecap="round"
        />
        <circle
          cx={pts[pts.length - 1][0]}
          cy={pts[pts.length - 1][1]}
          r="4"
          fill="#060e18"
          stroke="#1fd3f2"
          strokeWidth="2.5"
        />
      </svg>
      <div className="mt-2 flex items-center justify-between font-mono text-[10px] tracking-[0.1em] text-mist uppercase">
        <span>30 gün önce</span>
        <span className={change >= 0 ? "text-lime" : "text-[#ff9a9a]"}>
          {change >= 0 ? "+" : ""}
          {change.toFixed(1)}%
        </span>
        <span>bugün</span>
      </div>
    </div>
  );
}

export function Sparkline({
  data,
  className,
  stroke = "#1fd3f2",
}: {
  data: number[];
  className?: string;
  stroke?: string;
}) {
  if (data.length < 2) return null;
  const pts = toPoints(data, 120, 34, 3);
  return (
    <svg viewBox="0 0 120 34" className={cx("w-full", className)} aria-hidden="true">
      <path
        d={smoothPath(pts)}
        fill="none"
        stroke={stroke}
        strokeWidth="1.8"
        strokeLinecap="round"
      />
    </svg>
  );
}

export function Bars({
  items,
  suffix = "",
}: {
  items: { label: string; value: number; color?: string }[];
  suffix?: string;
}) {
  if (items.length === 0) {
    return <EmptyState compact title="Dağılım verisi yok" body="Veri kaynağı bağlandığında dağılım burada görünür." />;
  }
  const max = Math.max(...items.map((i) => i.value)) || 1;
  return (
    <ul className="grid gap-3">
      {items.map((item) => (
        <li key={item.label}>
          <div className="mb-1.5 flex items-center justify-between text-[12px]">
            <span className="text-paper/80">{item.label}</span>
            <span className="font-mono text-[11px] text-mist">
              {item.value.toLocaleString("tr-TR")}
              {suffix}
            </span>
          </div>
          <div className="h-1.5 overflow-hidden rounded-full bg-white/6">
            <span
              className="block h-full rounded-full"
              style={{
                width: `${(item.value / max) * 100}%`,
                background: item.color ?? "linear-gradient(90deg,#1fd3f2,#2a8cff)",
              }}
            />
          </div>
        </li>
      ))}
    </ul>
  );
}

export function Donut({
  items,
  centerLabel,
  centerValue,
}: {
  items: { name: string; value: number; color: string }[];
  centerLabel: string;
  centerValue: string;
}) {
  if (items.length === 0) {
    return <EmptyState compact title="Dağılım verisi yok" body="Veri kaynağı bağlandığında dağılım burada görünür." />;
  }
  const total = items.reduce((sum, i) => sum + i.value, 0) || 1;
  let offset = 0;
  const r = 42;
  const c = 2 * Math.PI * r;

  return (
    <div className="flex items-center gap-5">
      <svg viewBox="0 0 110 110" className="h-[110px] w-[110px] shrink-0">
        <g transform="rotate(-90 55 55)">
          {items.map((item) => {
            const len = (item.value / total) * c;
            const dash = `${len} ${c - len}`;
            const circle = (
              <circle
                key={item.name}
                cx="55"
                cy="55"
                r={r}
                fill="none"
                stroke={item.color}
                strokeWidth="13"
                strokeDasharray={dash}
                strokeDashoffset={-offset}
              />
            );
            offset += len;
            return circle;
          })}
        </g>
        <text
          x="55"
          y="51"
          textAnchor="middle"
          className="fill-paper font-display"
          fontSize="15"
          fontWeight="700"
        >
          {centerValue}
        </text>
        <text
          x="55"
          y="66"
          textAnchor="middle"
          className="fill-[#93a7bd] font-mono"
          fontSize="7"
          letterSpacing="1"
        >
          {centerLabel}
        </text>
      </svg>
      <ul className="grid gap-2.5">
        {items.map((item) => (
          <li key={item.name} className="flex items-center gap-2 text-[12px]">
            <i
              className="h-2 w-2 rounded-full"
              style={{ background: item.color }}
            />
            <span className="text-paper/80">{item.name}</span>
            <span className="ml-auto font-mono text-[11px] text-mist">
              {item.value}%
            </span>
          </li>
        ))}
      </ul>
    </div>
  );
}

/* -------------------------------- Tables ------------------------------- */

export const tableCx = "w-full border-collapse text-left";
export const thCx =
  "border-b border-white/8 px-3 py-2.5 font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase whitespace-nowrap";
export const tdCx = "border-b border-white/6 px-3 py-3 text-[12.5px] text-paper/85 align-middle";

/* ------------------------------- Export -------------------------------- */

/** CSV indirme: panel tablolarını dışa aktarmak için ortak yardımcı. */
export function downloadCsv(
  filename: string,
  rows: Array<Record<string, string | number>>,
) {
  if (!rows.length) return;
  const headers = Object.keys(rows[0]);
  const escape = (value: string | number) =>
    `"${String(value).replace(/"/g, '""')}"`;
  const body = [
    headers.join(","),
    ...rows.map((row) => headers.map((h) => escape(row[h])).join(",")),
  ].join("\r\n");

  const blob = new Blob(["\uFEFF" + body], {
    type: "text/csv;charset=utf-8;",
  });
  const url = URL.createObjectURL(blob);
  const a = document.createElement("a");
  a.href = url;
  a.download = filename;
  a.click();
  URL.revokeObjectURL(url);
}

/** Veri kaynağı bağlı değilken listelerin gösterdiği boş durum. */
export function EmptyState({
  title = "Kayıt yok",
  body = "Veri kaynağı bağlı değil. /v1/admin uçları bağlandığında kayıtlar burada listelenir.",
  compact,
}: {
  title?: string;
  body?: string;
  compact?: boolean;
}) {
  return (
    <div
      className={cx(
        "rounded-xl border border-dashed border-white/12 bg-white/[0.02] text-center",
        compact ? "px-3 py-4" : "px-4 py-8",
      )}
    >
      <p className="font-display text-[13px] font-semibold text-paper/80">{title}</p>
      <p className="mx-auto mt-1 max-w-[42ch] text-[11.5px] leading-relaxed text-mist">{body}</p>
    </div>
  );
}
