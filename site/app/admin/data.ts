/**
 * Yönetim paneli veri sözleşmesi.
 *
 * Panelde örnek kayıt tutulmaz: her dizi /v1/admin/* uçlarından gelen
 * yanıtlarla doldurulur. Uç bağlı değilken listeler boş kalır ve arayüz
 * "veri yok" durumunu gösterir.
 */

export type MemberStatus = "active" | "suspended" | "pending";
export type Role = "owner" | "admin" | "moderator" | "support" | "member";

export type Member = {
  id: string;
  name: string;
  handle: string;
  email: string;
  status: MemberStatus;
  role: Role;
  joined: string;
  lastSeen: string;
  country: string;
  device: "Android" | "iOS" | "Web";
  reports: number;
  posts: number;
  rooms: number;
  note?: string;
};

export type Severity = "high" | "medium" | "low";

export type Report = {
  id: string;
  type: "Mesaj" | "Oda" | "Gönderi" | "Profil" | "Yayın";
  target: string;
  reason: string;
  severity: Severity;
  reporter: string;
  time: string;
  excerpt: string;
  status: "open" | "reviewing" | "resolved";
};

export type Room = {
  id: string;
  name: string;
  host: string;
  category: "Müzik" | "Sohbet" | "Oyun" | "Yayın";
  listeners: number;
  speakers: number;
  duration: string;
  status: "live" | "idle" | "locked";
  reports: number;
};

export type Transaction = {
  id: string;
  user: string;
  type: "Hediye" | "Abonelik" | "Ödeme" | "İade";
  amount: number;
  status: "completed" | "pending" | "failed" | "refunded";
  date: string;
};

export type AuditEntry = {
  id: string;
  actor: string;
  action: string;
  target: string;
  ip: string;
  time: string;
  severity: "info" | "warning" | "critical";
};

export type FeatureFlag = {
  key: string;
  name: string;
  description: string;
  enabled: boolean;
  rollout: number;
};

export type TeamMember = {
  id: string;
  name: string;
  email: string;
  role: Role;
  lastActive: string;
  status: "active" | "invited";
};

export type NotificationRecord = {
  id: string;
  title: string;
  audience: string;
  sent: string;
  opened: number;
};

export type ModuleKey =
  | "overview"
  | "analytics"
  | "agora"
  | "users"
  | "moderation"
  | "rooms"
  | "messages"
  | "games"
  | "wallet"
  | "notifications"
  | "flags"
  | "audit"
  | "team"
  | "settings"
  | "cloudflare";

/**
 * Agora sesli oda kullanımı.
 * `seconds` bu haftanın toplam konuşma süresidir (saniye). Canlıda her oturum
 * Agora webhook'undan gelen süreyle toplanıp bu tabloya yazılmalı.
 */
export type AgoraUsage = {
  memberId: string;
  seconds: number;
  sessions: number;
  longest: number;
  lastAt: string;
  quality: "iyi" | "orta" | "zayıf";
};

export const MEMBERS: Member[] = [];
export const REPORTS: Report[] = [];
export const ROOMS: Room[] = [];
export const TRANSACTIONS: Transaction[] = [];
export const AUDIT: AuditEntry[] = [];
export const FLAGS: FeatureFlag[] = [];
export const TEAM: TeamMember[] = [];
export const NOTIFICATIONS: NotificationRecord[] = [];

/** Günlük seriler; /v1/admin/analytics üzerinden dolar. */
export const SERIES: { dau: number[]; signups: number[]; revenue: number[]; messages: number[] } = {
  dau: [],
  signups: [],
  revenue: [],
  messages: [],
};

export const RETENTION: { cohort: string; values: number[] }[] = [];
export const COUNTRIES: { name: string; value: number; users: number }[] = [];
export const DEVICES: { name: string; value: number }[] = [];
export const FUNNEL: { step: string; value: number }[] = [];
export const GAMES: { name: string; sessions: number; avg: string; completion: number }[] = [];

export const AGORA_USAGE: AgoraUsage[] = [];
