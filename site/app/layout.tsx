import type { Metadata, Viewport } from 'next';
import { Bricolage_Grotesque, Manrope } from 'next/font/google';
import SmoothScroll from '../components/SmoothScroll';
import './globals.css';

const bricolage = Bricolage_Grotesque({
  subsets: ['latin', 'latin-ext'],
  weight: ['500', '600', '700', '800'],
  variable: '--font-bricolage',
  display: 'optional',
});

const manrope = Manrope({
  subsets: ['latin', 'latin-ext'],
  weight: ['400', '500', '600', '700', '800'],
  variable: '--font-manrope',
  display: 'optional',
});

const SITE = 'https://websachat.com';

export const metadata: Metadata = {
  metadataBase: new URL(SITE),
  title: 'Websachat · Connect. Chat. Have Fun.',
  description:
    'Websachat; sosyal keşif, mesajlaşma, sesli odalar, görüntülü sohbet ve parti oyunlarını bir arada sunan sosyal platform. Yeni insanlarla tanış, arkadaşlarınla bağ kur.',
  keywords: [
    'Websachat',
    'sesli odalar',
    'görüntülü sohbet',
    'parti oyunları',
    'mesajlaşma',
    'sosyal platform',
    'canlı yayın',
  ],
  alternates: { canonical: '/' },
  openGraph: {
    title: 'Websachat · Connect. Chat. Have Fun.',
    description:
      'Sosyal keşif, mesajlaşma, sesli odalar, görüntülü sohbet ve parti oyunları tek uygulamada.',
    url: SITE,
    siteName: 'Websachat',
    locale: 'tr_TR',
    type: 'website',
    images: [
      {
        url: '/og.png',
        width: 1200,
        height: 630,
        alt: 'Websachat · Connect. Chat. Have Fun.',
      },
    ],
  },
  twitter: {
    card: 'summary_large_image',
    title: 'Websachat · Connect. Chat. Have Fun.',
    description:
      'Sosyal keşif, mesajlaşma, sesli odalar, görüntülü sohbet ve parti oyunları tek uygulamada.',
    images: ['/og.png'],
  },
  icons: {
    icon: [
      { url: '/favicon.ico', sizes: '32x32' },
      { url: '/favicon-32x32.png', type: 'image/png', sizes: '32x32' },
    ],
    apple: [{ url: '/apple-touch-icon.png', sizes: '180x180', type: 'image/png' }],
  },
};

export const viewport: Viewport = {
  themeColor: '#060e18',
  width: 'device-width',
  initialScale: 1,
};

const jsonLd = {
  '@context': 'https://schema.org',
  '@graph': [
    {
      '@type': 'Organization',
      '@id': `${SITE}/#organization`,
      name: 'Websachat',
      url: SITE,
      logo: `${SITE}/brand/logo.png`,
      email: 'destek@websachat.com',
    },
    {
      '@type': 'WebSite',
      '@id': `${SITE}/#website`,
      name: 'Websachat',
      url: SITE,
      inLanguage: 'tr-TR',
      publisher: { '@id': `${SITE}/#organization` },
    },
  ],
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="tr" className={`${bricolage.variable} ${manrope.variable}`}>
      <body>
        <a
          href="#kesfet"
          className="sr-only focus:not-sr-only focus:fixed focus:top-3 focus:left-3 focus:z-[100] focus:rounded-full focus:bg-paper focus:px-5 focus:py-3 focus:text-sm focus:font-bold focus:text-ink"
        >
          İçeriğe geç
        </a>
        <SmoothScroll />
        {children}
        <script
          type="application/ld+json"
          dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLd) }}
        />
      </body>
    </html>
  );
}
