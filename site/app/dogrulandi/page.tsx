import type { Metadata } from 'next';
import VerifyClient from '../components/VerifyClient';

export const metadata: Metadata = {
  title: 'E-posta doğrulama · Websachat',
  description: 'Websachat e-posta doğrulama sayfası.',
  robots: { index: false, follow: false },
};

export default function DogrulandiPage() {
  return <VerifyClient />;
}
