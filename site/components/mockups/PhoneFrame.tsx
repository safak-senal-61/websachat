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

const AVATAR_GRADIENTS: Record<string, string> = {
  cyan: "linear-gradient(135deg,#67e8f9,#1f8fff)",
  amber: "linear-gradient(135deg,#ffc97a,#ff7a59)",
  green: "linear-gradient(135deg,#c8f57a,#3dbb8a)",
  pink: "linear-gradient(135deg,#ffa3cd,#f0508f)",
  violet: "linear-gradient(135deg,#a9b8ff,#5b6cff)",
  teal: "linear-gradient(135deg,#86ede0,#1e9e8f)",
  lime: "linear-gradient(135deg,#e4ff9e,#a8e94a)",
};

const AVATAR_INK: Record<string, string> = {
  cyan: "#04101c",
  amber: "#2a1206",
  green: "#0b2216",
  pink: "#2b0a18",
  violet: "#0b1033",
  teal: "#052322",
  lime: "#141f06",
};

export function Avatar({
  name,
  tone = "cyan",
  size = 36,
  ring = false,
  className = "",
}: {
  name: string;
  tone?: keyof typeof AVATAR_GRADIENTS;
  size?: number;
  ring?: boolean;
  className?: string;
}) {
  const initial = name.trim().charAt(0).toLocaleUpperCase("tr-TR");
  return (
    <span
      className={`inline-grid shrink-0 place-items-center rounded-full font-bold ${className}`}
      style={{
        width: size,
        height: size,
        fontSize: Math.max(10, Math.round(size * 0.4)),
        background: AVATAR_GRADIENTS[tone] ?? AVATAR_GRADIENTS.cyan,
        color: AVATAR_INK[tone] ?? "#04101c",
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
