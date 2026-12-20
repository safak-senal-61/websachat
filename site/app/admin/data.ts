/**
 * Demo veri katmanı.
 * Yönetim paneli gerçek API'ye bağlanana kadar bu dosyadaki örnek kayıtları
 * kullanır. Canlıya alırken her dizi yerine /v1/admin/* uçlarından gelen
 * yanıtlar bağlanmalı; tipler aynı kalsın diye sözleşme burada tanımlı.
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

export const MEMBERS: Member[] = [
  { id: "u_1042", name: "Duru Yılmaz", handle: "duru", email: "duru@ornek.com", status: "active", role: "member", joined: "12 Eki 2026", lastSeen: "2 dk önce", country: "TR", device: "Android", reports: 0, posts: 84, rooms: 12 },
  { id: "u_1043", name: "Emre Kaya", handle: "emre", email: "emre@ornek.com", status: "active", role: "member", joined: "14 Eki 2026", lastSeen: "8 dk önce", country: "TR", device: "Android", reports: 1, posts: 41, rooms: 7 },
  { id: "u_1044", name: "Selin Aksoy", handle: "selin", email: "selin@ornek.com", status: "active", role: "moderator", joined: "02 Eyl 2026", lastSeen: "şimdi", country: "TR", device: "iOS", reports: 0, posts: 132, rooms: 26 },
  { id: "u_1045", name: "Mert Demir", handle: "mertd", email: "mert@ornek.com", status: "suspended", role: "member", joined: "21 Ağu 2026", lastSeen: "3 gün önce", country: "DE", device: "Android", reports: 7, posts: 19, rooms: 3, note: "Tekrarlanan spam şikâyeti. 7 günlük askı 18 Aralık'ta başladı." },
  { id: "u_1046", name: "Deniz Şahin", handle: "deniz", email: "deniz@ornek.com", status: "active", role: "member", joined: "30 Kas 2026", lastSeen: "1 sa önce", country: "TR", device: "Android", reports: 0, posts: 12, rooms: 5 },
  { id: "u_1047", name: "Ece Koç", handle: "ecek", email: "ece@ornek.com", status: "pending", role: "member", joined: "19 Ara 2026", lastSeen: "hiç", country: "TR", device: "iOS", reports: 0, posts: 0, rooms: 0, note: "E-posta doğrulaması bekleniyor." },
  { id: "u_1048", name: "Can Aydın", handle: "canay", email: "can@ornek.com", status: "active", role: "support", joined: "05 Tem 2026", lastSeen: "14 dk önce", country: "TR", device: "Web", reports: 0, posts: 6, rooms: 1 },
  { id: "u_1049", name: "Buse Yıldız", handle: "busey", email: "buse@ornek.com", status: "active", role: "member", joined: "08 Ara 2026", lastSeen: "22 dk önce", country: "NL", device: "Android", reports: 2, posts: 27, rooms: 9 },
  { id: "u_1050", name: "Kerem Öztürk", handle: "kerem", email: "kerem@ornek.com", status: "suspended", role: "member", joined: "17 Kas 2026", lastSeen: "6 gün önce", country: "TR", device: "Android", reports: 4, posts: 33, rooms: 4, note: "Nefret söylemi nedeniyle kalıcı kapatma incelemesinde." },
  { id: "u_1051", name: "Ada Polat", handle: "adap", email: "ada@ornek.com", status: "active", role: "member", joined: "01 Ara 2026", lastSeen: "43 dk önce", country: "TR", device: "iOS", reports: 0, posts: 15, rooms: 6 },
  { id: "u_1052", name: "Tuna Erdem", handle: "tuna", email: "tuna@ornek.com", status: "active", role: "member", joined: "11 Kas 2026", lastSeen: "2 sa önce", country: "AZ", device: "Android", reports: 1, posts: 22, rooms: 8 },
  { id: "u_1053", name: "Zeynep Arslan", handle: "zeynep", email: "zeynep@ornek.com", status: "pending", role: "member", joined: "20 Ara 2026", lastSeen: "hiç", country: "TR", device: "Android", reports: 0, posts: 0, rooms: 0, note: "Kayıt akışı yarım kaldı." },
];

export const REPORTS: Report[] = [
  { id: "r_881", type: "Mesaj", target: "@kerem", reason: "Nefret söylemi", severity: "high", reporter: "@busey", time: "4 dk önce", excerpt: "…bu gruptaki insanlar burada istenmiyor, defolun…", status: "open" },
  { id: "r_880", type: "Oda", target: "Gece Sohbeti #4", reason: "Yaş sınırı ihlali", severity: "high", reporter: "@adap", time: "11 dk önce", excerpt: "Odada 18 yaş altı kullanıcıların bulunduğu bildirildi.", status: "reviewing" },
  { id: "r_879", type: "Gönderi", target: "@mertd", reason: "Spam / yönlendirme", severity: "medium", reporter: "@tuna", time: "26 dk önce", excerpt: "Aynı bağlantı 9 farklı gönderide paylaşıldı.", status: "open" },
  { id: "r_878", type: "Profil", target: "@busey", reason: "Sahte hesap", severity: "low", reporter: "@ecek", time: "48 dk önce", excerpt: "Profil fotoğrafı ve biyografi başka bir hesabı kopyalıyor.", status: "open" },
  { id: "r_877", type: "Yayın", target: "Yayın: Sokak Müziği", reason: "Telif hakkı", severity: "medium", reporter: "otomatik", time: "1 sa önce", excerpt: "Yayında telifli müzik tespit edildi (otomatik tarama).", status: "reviewing" },
  { id: "r_876", type: "Mesaj", target: "@emre", reason: "Taciz", severity: "high", reporter: "@deniz", time: "2 sa önce", excerpt: "Tekrarlanan rahatsız edici mesajlar.", status: "open" },
];

export const ROOMS: Room[] = [
  { id: "rm_31", name: "Gece Frekansı", host: "@duru", category: "Müzik", listeners: 248, speakers: 6, duration: "1s 42dk", status: "live", reports: 0 },
  { id: "rm_32", name: "Şehrin Sesi", host: "@deniz", category: "Sohbet", listeners: 137, speakers: 4, duration: "58dk", status: "live", reports: 1 },
  { id: "rm_33", name: "Kim Casus? · Akşam Turu", host: "@selin", category: "Oyun", listeners: 96, speakers: 8, duration: "24dk", status: "live", reports: 0 },
  { id: "rm_34", name: "Yeni Arkadaşlar", host: "@ada", category: "Sohbet", listeners: 71, speakers: 5, duration: "12dk", status: "live", reports: 0 },
  { id: "rm_35", name: "Akustik Köşe", host: "@tuna", category: "Müzik", listeners: 54, speakers: 3, duration: "2s 05dk", status: "live", reports: 0 },
  { id: "rm_36", name: "Sokak Müziği", host: "@kerem", category: "Yayın", listeners: 39, speakers: 1, duration: "47dk", status: "locked", reports: 3 },
  { id: "rm_37", name: "Sabah Kahvesi", host: "@ece", category: "Sohbet", listeners: 0, speakers: 0, duration: "—", status: "idle", reports: 0 },
  { id: "rm_38", name: "Hızlı Bilgi · Final", host: "@emre", category: "Oyun", listeners: 0, speakers: 0, duration: "—", status: "idle", reports: 0 },
];

export const TRANSACTIONS: Transaction[] = [
  { id: "tx_9021", user: "@busey", type: "Hediye", amount: 120, status: "completed", date: "20 Ara 19:24" },
  { id: "tx_9020", user: "@duru", type: "Abonelik", amount: 79, status: "completed", date: "20 Ara 18:51" },
  { id: "tx_9019", user: "@tuna", type: "Hediye", amount: 45, status: "completed", date: "20 Ara 18:12" },
  { id: "tx_9018", user: "@kerem", type: "İade", amount: 45, status: "refunded", date: "20 Ara 17:40" },
  { id: "tx_9017", user: "@ada", type: "Abonelik", amount: 79, status: "pending", date: "20 Ara 17:02" },
  { id: "tx_9016", user: "@selin", type: "Ödeme", amount: 640, status: "completed", date: "20 Ara 15:30" },
  { id: "tx_9015", user: "@mertd", type: "Hediye", amount: 20, status: "failed", date: "20 Ara 14:48" },
  { id: "tx_9014", user: "@deniz", type: "Hediye", amount: 200, status: "completed", date: "20 Ara 13:19" },
  { id: "tx_9013", user: "@ece", type: "Abonelik", amount: 79, status: "completed", date: "20 Ara 11:05" },
  { id: "tx_9012", user: "@canay", type: "Ödeme", amount: 310, status: "completed", date: "20 Ara 09:44" },
];

export const AUDIT: AuditEntry[] = [
  { id: "a1", actor: "selin@websachat.com", action: "Mesaj kaldırıldı", target: "msg_7781", ip: "88.243.12.4", time: "20 Ara 19:38", severity: "info" },
  { id: "a2", actor: "system", action: "Oda otomatik kilitlendi", target: "rm_36", ip: "—", time: "20 Ara 19:31", severity: "warning" },
  { id: "a3", actor: "can@websachat.com", action: "Hesap askıya alındı", target: "u_1045", ip: "78.180.44.9", time: "20 Ara 18:57", severity: "critical" },
  { id: "a4", actor: "selin@websachat.com", action: "Rapor kapatıldı", target: "r_874", ip: "88.243.12.4", time: "20 Ara 18:20", severity: "info" },
  { id: "a5", actor: "system", action: "Başarısız giriş denemesi (5)", target: "u_1050", ip: "185.92.7.221", time: "20 Ara 17:59", severity: "warning" },
  { id: "a6", actor: "admin@websachat.com", action: "Feature flag açıldı", target: "voice_rooms_v2", ip: "88.243.12.4", time: "20 Ara 17:11", severity: "info" },
  { id: "a7", actor: "system", action: "Ödeme başarısız", target: "tx_9015", ip: "—", time: "20 Ara 14:48", severity: "warning" },
  { id: "a8", actor: "can@websachat.com", action: "Kullanıcı rolü değişti", target: "u_1048", ip: "78.180.44.9", time: "20 Ara 13:02", severity: "critical" },
  { id: "a9", actor: "selin@websachat.com", action: "Rapor incelenmeye alındı", target: "r_880", ip: "88.243.12.4", time: "20 Ara 12:45", severity: "info" },
  { id: "a10", actor: "system", action: "Yedekleme tamamlandı", target: "neon-pg", ip: "—", time: "20 Ara 04:00", severity: "info" },
  { id: "a11", actor: "admin@websachat.com", action: "Bakım modu kapatıldı", target: "system", ip: "88.243.12.4", time: "19 Ara 23:14", severity: "info" },
  { id: "a12", actor: "system", action: "Rate limit tetiklendi", target: "api/v1/posts", ip: "45.71.8.130", time: "19 Ara 22:37", severity: "warning" },
];

export const FLAGS: FeatureFlag[] = [
  { key: "voice_rooms_v2", name: "Sesli odalar v2", description: "Yeni sahne düzeni ve katılımcı rolleri.", enabled: true, rollout: 100 },
  { key: "video_match", name: "Görüntülü eşleşme", description: "Rastgele görüntülü eşleşme akışı.", enabled: true, rollout: 60 },
  { key: "party_games_beta", name: "Parti oyunları beta", description: "Yeni oyun modu ve puan tablosu.", enabled: false, rollout: 25 },
  { key: "wallet_gifts", name: "Cüzdan ve hediyeler", description: "Sanal hediye gönderimi ve bakiye.", enabled: false, rollout: 0 },
  { key: "ai_moderation", name: "Otomatik moderasyon", description: "Mesaj ve yayınlarda otomatik içerik taraması.", enabled: true, rollout: 80 },
  { key: "ios_signup", name: "iOS kayıt", description: "iOS uygulamasında yeni hesap oluşturma.", enabled: false, rollout: 0 },
];

export const TEAM: TeamMember[] = [
  { id: "t1", name: "Şafak Şenal", email: "admin@websachat.com", role: "owner", lastActive: "şimdi", status: "active" },
  { id: "t2", name: "Selin Aksoy", email: "selin@websachat.com", role: "moderator", lastActive: "3 dk önce", status: "active" },
  { id: "t3", name: "Can Aydın", email: "can@websachat.com", role: "support", lastActive: "14 dk önce", status: "active" },
  { id: "t4", name: "Duru Yılmaz", email: "duru@websachat.com", role: "admin", lastActive: "2 sa önce", status: "active" },
  { id: "t5", name: "Emre Kaya", email: "emre@websachat.com", role: "moderator", lastActive: "—", status: "invited" },
];

export const NOTIFICATIONS: NotificationRecord[] = [
  { id: "n1", title: "Bu akşam Gece Frekansı'nda buluşuyoruz", audience: "Tüm kullanıcılar", sent: "19 Ara 21:00", opened: 41 },
  { id: "n2", title: "Parti oyunları güncellendi", audience: "Aktif kullanıcılar", sent: "17 Ara 18:30", opened: 63 },
  { id: "n3", title: "Hesabını doğrulamayı unutma", audience: "Doğrulanmamış", sent: "15 Ara 10:00", opened: 28 },
];

export const SERIES = {
  dau: [6120, 6480, 6310, 6890, 7210, 7040, 7480, 7920, 7680, 8110, 8460, 8290, 8720, 9010, 8840, 9180, 9420, 9260, 9610, 9880, 9640, 10020, 10240, 10110, 10480, 10720, 10540, 10890, 11020, 11240],
  signups: [210, 240, 198, 265, 288, 251, 302, 318, 276, 341, 356, 299, 372, 388, 351, 402, 419, 386, 441, 458, 402, 471, 489, 452, 508, 521, 487, 542, 559, 574],
  revenue: [4200, 4650, 4410, 5020, 5380, 5190, 5710, 6040, 5820, 6380, 6710, 6490, 7020, 7380, 7110, 7690, 8020, 7790, 8310, 8640, 8390, 8910, 9240, 9010, 9520, 9810, 9590, 10020, 10380, 10640],
  messages: [18200, 19400, 18800, 20600, 21500, 20900, 22400, 23200, 22600, 24100, 25000, 24300, 25800, 26700, 26000, 27500, 28400, 27700, 29200, 30100, 29300, 30800, 31700, 30900, 32400, 33300, 32500, 34000, 34900, 35700],
};

export const RETENTION = [
  { cohort: "13 Ara", values: [100, 62, 48, 41, 36, 33, 31] },
  { cohort: "14 Ara", values: [100, 64, 51, 43, 38, 34, 0] },
  { cohort: "15 Ara", values: [100, 61, 47, 42, 37, 0, 0] },
  { cohort: "16 Ara", values: [100, 66, 53, 45, 0, 0, 0] },
  { cohort: "17 Ara", values: [100, 63, 49, 0, 0, 0, 0] },
  { cohort: "18 Ara", values: [100, 67, 0, 0, 0, 0, 0] },
  { cohort: "19 Ara", values: [100, 0, 0, 0, 0, 0, 0] },
];

export const COUNTRIES = [
  { name: "Türkiye", value: 61, users: 29460 },
  { name: "Almanya", value: 14, users: 6760 },
  { name: "Hollanda", value: 9, users: 4340 },
  { name: "Azerbaycan", value: 7, users: 3380 },
  { name: "Diğer", value: 9, users: 4340 },
];

export const DEVICES = [
  { name: "Android", value: 72 },
  { name: "iOS", value: 19 },
  { name: "Web", value: 9 },
];

export const FUNNEL = [
  { step: "Kayıt ekranı", value: 100 },
  { step: "E-posta doğrulama", value: 78 },
  { step: "İlgi alanları", value: 61 },
  { step: "İlk mesaj", value: 44 },
  { step: "İlk oda katılımı", value: 29 },
];

export const GAMES = [
  { name: "Kim Casus?", sessions: 1240, avg: "6 dk 12 sn", completion: 82 },
  { name: "Doğruluk mu Cesaret mi", sessions: 980, avg: "5 dk 04 sn", completion: 74 },
  { name: "Hızlı Bilgi Yarışması", sessions: 1620, avg: "3 dk 48 sn", completion: 91 },
];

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
  | "settings";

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

export const AGORA_USAGE: AgoraUsage[] = [
  { memberId: "u_1044", seconds: 12480, sessions: 21, longest: 1860, lastAt: "bugün 18:20", quality: "iyi" },
  { memberId: "u_1042", seconds: 9845, sessions: 17, longest: 1425, lastAt: "bugün 17:05", quality: "iyi" },
  { memberId: "u_1049", seconds: 7620, sessions: 14, longest: 980, lastAt: "bugün 16:44", quality: "orta" },
  { memberId: "u_1043", seconds: 5410, sessions: 11, longest: 720, lastAt: "bugün 15:12", quality: "iyi" },
  { memberId: "u_1051", seconds: 4320, sessions: 9, longest: 610, lastAt: "dün 21:38", quality: "orta" },
  { memberId: "u_1046", seconds: 3195, sessions: 8, longest: 480, lastAt: "dün 20:11", quality: "iyi" },
  { memberId: "u_1052", seconds: 2480, sessions: 6, longest: 395, lastAt: "dün 19:02", quality: "zayıf" },
  { memberId: "u_1048", seconds: 1620, sessions: 4, longest: 280, lastAt: "2 gün önce", quality: "iyi" },
  { memberId: "u_1045", seconds: 900, sessions: 3, longest: 240, lastAt: "5 gün önce", quality: "orta" },
  { memberId: "u_1050", seconds: 640, sessions: 2, longest: 180, lastAt: "6 gün önce", quality: "zayıf" },
  { memberId: "u_1047", seconds: 0, sessions: 0, longest: 0, lastAt: "hiç", quality: "iyi" },
  { memberId: "u_1053", seconds: 0, sessions: 0, longest: 0, lastAt: "hiç", quality: "iyi" },
];
