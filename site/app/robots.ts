import type { MetadataRoute } from 'next';

export const dynamic = 'force-static';

export default function robots(): MetadataRoute.Robots {
  return {
    rules: [{ userAgent: '*', allow: '/', disallow: ['/dogrulandi/', '/admin', '/admin/'] }],
    sitemap: 'https://websachat.com/sitemap.xml',
  };
}
