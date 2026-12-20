import type { ReactNode } from "react";

export default function PhoneFrame({
  children,
  className = "",
}: {
  children: ReactNode;
  className?: string;
}) {
  return (
    <div className={`phone ${className}`} aria-hidden="true">
      <span className="phone-notch" aria-hidden="true" />
      <div className="phone-screen">{children}</div>
    </div>
  );
}

const AVATAR_BG: Record<string, string> = {
  cyan: "#1a2a3a",
  amber: "#2a1e14",
  green: "#14261c",
  pink: "#261420",
  violet: "#1a1a33",
  teal: "#142624",
  lime: "#1e2614",
};

const AVATAR_FG: Record<string, string> = {
  cyan: "#67e8f9",
  amber: "#ffc97a",
  green: "#c8f57a",
  pink: "#ffa3cd",
  violet: "#a9b8ff",
  teal: "#86ede0",
  lime: "#e4ff9e",
};

export function Avatar({
  name,
  tone = "cyan",
  size = 36,
  ring = false,
  className = "",
}: {
  name: string;
  tone?: keyof typeof AVATAR_BG;
  size?: number;
  ring?: boolean;
  className?: string;
}) {
  const initial = name.trim().charAt(0).toLocaleUpperCase("tr-TR");
  return (
    <span
      className={`inline-grid shrink-0 place-items-center rounded-lg font-bold ${className}`}
      style={{
        width: size,
        height: size,
        fontSize: Math.max(10, Math.round(size * 0.4)),
        background: AVATAR_BG[tone] ?? AVATAR_BG.cyan,
        color: AVATAR_FG[tone] ?? "#67e8f9",
        boxShadow: ring
          ? "0 0 0 2px #0b1422, 0 0 0 4px rgba(31,211,242,.45)"
          : undefined,
      }}
      aria-hidden="true"
    >
      {initial}
    </span>
  );
}
