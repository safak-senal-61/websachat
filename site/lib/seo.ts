import type { Metadata } from "next";

export const SITE = "https://websachat.com";

/** Shared metadata builder so every page keeps canonical, OG and hreflang in sync. */
export function pageMeta({
  title,
  description,
  path,
  english,
  type = "website",
  trPath: trPathOverride,
  enPath: enPathOverride,
}: {
  title: string;
  description: string;
  path: string;
  english?: boolean;
  type?: "website" | "article";
  trPath?: string;
  enPath?: string;
}): Metadata {
  const url = `${SITE}${path}`;
  const trPath =
    trPathOverride ?? (english ? path.replace(/^\/en/, "") || "/" : path);
  const enPath =
    enPathOverride ??
    (english ? path : path === "/" ? "/en/" : undefined);
  const languages: Record<string, string> = {
    "tr-TR": trPath,
    "x-default": trPath,
  };
  if (enPath) languages.en = enPath;

  return {
    title,
    description,
    alternates: {
      canonical: path,
      languages,
    },
    openGraph: {
      title,
      description,
      url,
      siteName: "Websachat",
      locale: english ? "en_US" : "tr_TR",
      type,
      images: [
        {
          url: "/og.png",
          width: 1200,
          height: 630,
          alt: "Websachat",
        },
      ],
    },
    twitter: {
      card: "summary_large_image",
      title,
      description,
      images: ["/og.png"],
    },
  };
}

type Crumb = { name: string; path: string };

export function breadcrumbSchema(items: Crumb[]) {
  return {
    "@context": "https://schema.org",
    "@type": "BreadcrumbList",
    itemListElement: items.map((item, i) => ({
      "@type": "ListItem",
      position: i + 1,
      name: item.name,
      item: `${SITE}${item.path}`,
    })),
  };
}

export function faqSchema(qas: ReadonlyArray<{ q: string; a: string }>) {
  return {
    "@context": "https://schema.org",
    "@type": "FAQPage",
    mainEntity: qas.map((item) => ({
      "@type": "Question",
      name: item.q,
      acceptedAnswer: { "@type": "Answer", text: item.a },
    })),
  };
}

export function jsonLdScript(data: unknown) {
  return { __html: JSON.stringify(data) };
}
