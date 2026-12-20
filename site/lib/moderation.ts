/**
 * Otomatik içerik sınıflandırma.
 *
 * Panel demo modunda rapor metinlerini puanlayıp öneri üretir. Canlıda aynı
 * fonksiyon /v1/moderation/classify ucunun çekirdeği olarak çalışacak şekilde
 * saf tutuldu: girdi rapor metni, çıktı puan + etiket + önerilen aksiyon.
 */

export type RiskBand = "critical" | "high" | "review" | "low";

export type ModerationAction = "auto_suspend" | "auto_hide" | "queue";

export type ModerationSignal = {
  label: string;
  /** Puan katkısı, 0-100 aralığına kırpılır. */
  weight: number;
  detail: string;
};

export type Classification = {
  score: number;
  band: RiskBand;
  action: ModerationAction;
  category: string;
  signals: ModerationSignal[];
};

type Rule = {
  category: string;
  pattern: RegExp;
  weight: number;
  detail: string;
};

/** Kategori kuralları. Sıra önemli: en ağır kategori önce eşleşir. */
const RULES: Rule[] = [
  {
    category: "Kendine zarar",
    pattern: /intihar|kendine zarar|kendini öldür/i,
    weight: 70,
    detail: "Kendine zarar sinyali taşıyan ifade",
  },
  {
    category: "Şiddet tehdidi",
    pattern: /tehdit|öldür|vururum|seni bulurum|şiddet|bıçak|silah/i,
    weight: 62,
    detail: "Doğrudan şiddet veya tehdit dili",
  },
  {
    category: "Nefret söylemi",
    pattern: /nefret|ırkçı|ayrımcı|defolun|istenmiyor|aşağı ırk|düşman/i,
    weight: 56,
    detail: "Bir grubu hedef alan aşağılayıcı dil",
  },
  {
    category: "Yaş sınırı ihlali",
    pattern: /18 yaş altı|yaş sınırı|çocuk|reşit değil|küçük kullanıcı/i,
    weight: 52,
    detail: "Reşit olmayan kullanıcı riski",
  },
  {
    category: "Taciz",
    pattern: /taciz|rahatsız edici|takip|aşağılayıcı|hakaret|küfür|sindirme/i,
    weight: 46,
    detail: "Tekrarlanan rahatsız edici davranış",
  },
  {
    category: "Sahte hesap",
    pattern: /sahte|kopya|dolandırıcı|kimlik|iban|ödeme talebi|hesabı ele/i,
    weight: 34,
    detail: "Kimlik taklidi veya dolandırıcılık işareti",
  },
  {
    category: "Spam",
    pattern: /spam|bağlantı|link|reklam|takipçi|kazan|kripto|whatsapp|telegram|davet kodu/i,
    weight: 26,
    detail: "Ticari yönlendirme veya tekrarlayan paylaşım",
  },
  {
    category: "Telif",
    pattern: /telif|korsan|lisans|izinsiz yayın/i,
    weight: 22,
    detail: "Telifli içerik işareti",
  },
];

const SEVERITY_WEIGHT: Record<"low" | "medium" | "high", number> = {
  low: 6,
  medium: 14,
  high: 24,
};

function textSignals(text: string): ModerationSignal[] {
  const out: ModerationSignal[] = [];

  const links = text.match(/https?:\/\/|www\.|\b[a-z0-9-]+\.(com|net|link|xyz)\b/gi);
  if (links && links.length > 0) {
    out.push({
      label: "Bağlantı yoğunluğu",
      weight: Math.min(18, links.length * 9),
      detail: `${links.length} bağlantı tespit edildi`,
    });
  }

  const letters = text.replace(/[^a-zçğıöşü]/gi, "");
  const upper = text.replace(/[^A-ZÇĞİÖŞÜ]/g, "");
  if (letters.length >= 12 && upper.length / letters.length > 0.6) {
    out.push({
      label: "Büyük harf baskısı",
      weight: 8,
      detail: "Metnin yarısından fazlası büyük harf",
    });
  }

  if (/[!?]{3,}/.test(text)) {
    out.push({
      label: "Aşırı noktalama",
      weight: 6,
      detail: "Tekrarlanan ünlem veya soru işareti",
    });
  }

  if (/(.)\1{6,}/.test(text)) {
    out.push({
      label: "Karakter tekrarı",
      weight: 5,
      detail: "Aynı karakterin uzun tekrarı",
    });
  }

  return out;
}

const BAND_ORDER: RiskBand[] = ["critical", "high", "review", "low"];

export function bandLabel(band: RiskBand): string {
  switch (band) {
    case "critical":
      return "kritik";
    case "high":
      return "yüksek";
    case "review":
      return "inceleme";
    default:
      return "düşük";
  }
}

export function actionLabel(action: ModerationAction): string {
  switch (action) {
    case "auto_suspend":
      return "otomatik askıya alma";
    case "auto_hide":
      return "otomatik gizleme";
    default:
      return "insan incelemesi";
  }
}

/**
 * Rapor metnini puanlar. `text` alanına raporun gerekçesi ve içerik alıntısı
 * birlikte verilmelidir; ayrıca rapor önem derecesi taban puanı yükseltir.
 */
export function classify(
  text: string,
  severity: "low" | "medium" | "high" = "low",
): Classification {
  const signals: ModerationSignal[] = [];
  let category = "Diğer";
  let score = 8 + SEVERITY_WEIGHT[severity];

  for (const rule of RULES) {
    if (rule.pattern.test(text)) {
      if (category === "Diğer") category = rule.category;
      signals.push({ label: rule.category, weight: rule.weight, detail: rule.detail });
      score += rule.weight;
    }
  }

  for (const signal of textSignals(text)) {
    signals.push(signal);
    score += signal.weight;
  }

  score = Math.max(0, Math.min(100, Math.round(score)));

  const band: RiskBand =
    score >= 80 ? "critical" : score >= 58 ? "high" : score >= 34 ? "review" : "low";

  const action: ModerationAction =
    band === "critical" ? "auto_suspend" : band === "high" ? "auto_hide" : "queue";

  signals.sort((a, b) => b.weight - a.weight);

  return { score, band, action, category, signals };
}

/** Panelde skor dağılımını göstermek için sıralama yardımcısı. */
export function bandIndex(band: RiskBand): number {
  return BAND_ORDER.indexOf(band);
}

/**
 * Tekrarlayan ihlal politikası.
 *
 * - 7 gün içinde 3 kritik ihlal: 24 saat otomatik askı.
 * - 30 gün içinde 5 yüksek/kritik ihlal: 7 gün otomatik askı.
 * - Aksi halde yalnızca içerik gizlenir, hesap açık kalır.
 */
export type RepeatDecision = {
  suspend: boolean;
  hours: number;
  reason: string;
};

export function repeatDecision(criticalCount: number, highCount: number): RepeatDecision {
  if (criticalCount >= 3) {
    return {
      suspend: true,
      hours: 24,
      reason: "7 gün içinde 3 kritik ihlal",
    };
  }
  if (criticalCount + highCount >= 5) {
    return {
      suspend: true,
      hours: 168,
      reason: "30 gün içinde 5 yüksek riskli ihlal",
    };
  }
  return {
    suspend: false,
    hours: 0,
    reason:
      criticalCount + highCount > 0
        ? "Eşik altında: içerik gizlenir, hesap açık kalır"
        : "Tekrarlayan ihlal yok",
  };
}

/** Saniyeyi "12 dk 08 sn" biçimine çevirir. */
export function formatDuration(seconds: number): string {
  const total = Math.max(0, Math.round(seconds));
  const minutes = Math.floor(total / 60);
  const rest = total % 60;
  if (minutes === 0) return `${rest} sn`;
  return `${minutes} dk ${String(rest).padStart(2, "0")} sn`;
}
