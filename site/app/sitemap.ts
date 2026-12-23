import type { MetadataRoute } from "next";
import { POSTS } from "./blog/posts";

export const dynamic = "force-static";

const BASE = "https://websachat.com";
const UPDATED = new Date("2026-12-23");

export default function sitemap(): MetadataRoute.Sitemap {
  const posts: MetadataRoute.Sitemap = POSTS.map((post) => ({
    url: `${BASE}/blog/${post.slug}/`,
    lastModified: new Date(`${post.updated ?? post.date}T12:00:00Z`),
    changeFrequency: "monthly",
    priority: 0.6,
  }));

  return [
    {
      url: `${BASE}/`,
      lastModified: UPDATED,
      changeFrequency: "weekly",
      priority: 1,
      alternates: {
        languages: {
          tr: `${BASE}/`,
          en: `${BASE}/en/`,
        },
      },
    },
    {
      url: `${BASE}/en/`,
      lastModified: UPDATED,
      changeFrequency: "monthly",
      priority: 0.8,
      alternates: {
        languages: {
          tr: `${BASE}/`,
          en: `${BASE}/en/`,
        },
      },
    },
    {
      url: `${BASE}/nasil-calisir/`,
      lastModified: UPDATED,
      changeFrequency: "monthly",
      priority: 0.8,
    },
    {
      url: `${BASE}/sss/`,
      lastModified: UPDATED,
      changeFrequency: "monthly",
      priority: 0.8,
    },
    {
      url: `${BASE}/indir/`,
      lastModified: UPDATED,
      changeFrequency: "monthly",
      priority: 0.9,
    },
    {
      url: `${BASE}/blog/`,
      lastModified: UPDATED,
      changeFrequency: "weekly",
      priority: 0.7,
    },
    ...posts,
    {
      url: `${BASE}/gizlilik/`,
      lastModified: UPDATED,
      changeFrequency: "yearly",
      priority: 0.3,
      alternates: {
        languages: {
          tr: `${BASE}/gizlilik/`,
          en: `${BASE}/en/privacy/`,
        },
      },
    },
    {
      url: `${BASE}/en/privacy/`,
      lastModified: UPDATED,
      changeFrequency: "yearly",
      priority: 0.3,
      alternates: {
        languages: {
          tr: `${BASE}/gizlilik/`,
          en: `${BASE}/en/privacy/`,
        },
      },
    },
    {
      url: `${BASE}/kosullar/`,
      lastModified: UPDATED,
      changeFrequency: "yearly",
      priority: 0.3,
      alternates: {
        languages: {
          tr: `${BASE}/kosullar/`,
          en: `${BASE}/en/terms/`,
        },
      },
    },
    {
      url: `${BASE}/en/terms/`,
      lastModified: UPDATED,
      changeFrequency: "yearly",
      priority: 0.3,
      alternates: {
        languages: {
          tr: `${BASE}/kosullar/`,
          en: `${BASE}/en/terms/`,
        },
      },
    },
    {
      url: `${BASE}/email-policy/`,
      lastModified: UPDATED,
      changeFrequency: "yearly",
      priority: 0.3,
    },
    {
      url: `${BASE}/iletisim/`,
      lastModified: UPDATED,
      changeFrequency: "yearly",
      priority: 0.5,
      alternates: {
        languages: {
          tr: `${BASE}/iletisim/`,
          en: `${BASE}/en/contact/`,
        },
      },
    },
    {
      url: `${BASE}/en/contact/`,
      lastModified: UPDATED,
      changeFrequency: "yearly",
      priority: 0.5,
      alternates: {
        languages: {
          tr: `${BASE}/iletisim/`,
          en: `${BASE}/en/contact/`,
        },
      },
    },
  ];
}
