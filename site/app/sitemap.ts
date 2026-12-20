import type { MetadataRoute } from 'next';

export const dynamic = 'force-static';

export default function sitemap(): MetadataRoute.Sitemap {
  return [
    {
      url: 'https://websachat.com/',
      lastModified: new Date('2026-12-20'),
      changeFrequency: 'monthly',
      priority: 1,
    },
    {
      url: 'https://websachat.com/gizlilik/',
      lastModified: new Date('2026-12-20'),
      changeFrequency: 'yearly',
      priority: 0.3,
    },
    {
      url: 'https://websachat.com/kosullar/',
      lastModified: new Date('2026-12-20'),
      changeFrequency: 'yearly',
      priority: 0.3,
    },
  ];
}
