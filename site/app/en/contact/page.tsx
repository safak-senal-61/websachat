import Link from 'next/link';
import { Clock, Mail, ShieldCheck } from 'lucide-react';
import PageShell, { PageHero } from '../../../components/PageShell';
import { breadcrumbSchema, pageMeta, SITE } from '../../../lib/seo';

export const metadata = pageMeta({
  title: 'Websachat Contact and Support',
  description:
    'Contact Websachat support about accounts, privacy, email communications and abuse reports. The official support address is support@websachat.com.',
  path: '/en/contact/',
  english: true,
  trPath: '/iletisim/',
  enPath: '/en/contact/',
});

export default function EnglishContactPage() {
  return (
    <PageShell
      active="/en/contact/"
      english
      schema={[
        {
          '@context': 'https://schema.org',
          '@type': 'ContactPage',
          name: 'Websachat Contact and Support',
          url: `${SITE}/en/contact/`,
          inLanguage: 'en',
          description:
            'Websachat support and contact information for accounts, privacy, email and abuse reports.',
        },
        breadcrumbSchema([
          { name: 'Home', path: '/en/' },
          { name: 'Contact', path: '/en/contact/' },
        ]),
      ]}
    >
      <PageHero
        kicker="Contact"
        title="Get in touch."
        lead="Contact support about your account, privacy, email communications or abuse reports. You do not need to sign in or create an account to contact us."
      >
        <a
          href="mailto:support@websachat.com"
          className="btn btn-primary inline-flex items-center gap-2"
        >
          <Mail size={17} />
          support@websachat.com
        </a>
      </PageHero>

      <section className="bg-paper py-16 text-ink lg:py-24">
        <div className="wrap-x grid gap-8 lg:grid-cols-[1.05fr_0.95fr] lg:gap-14">
          <div>
            <span className="kicker text-deep">Support</span>
            <h2 className="h2 mt-4">What can you contact us about?</h2>
            <p className="lead mt-5 text-slate-ink">
              Include the email address registered to your account and a short
              description of the issue. Do not send your password or other
              secret account information by email.
            </p>

            <ul className="mt-8 grid gap-3">
              {[
                'Account access, email verification and password reset problems.',
                'Privacy, personal data, access and deletion requests.',
                'Unexpected or unwanted email from Websachat.',
                'Spam, harassment, fake accounts and abuse reports.',
                'Feedback about the website, application and policy pages.',
              ].map((item) => (
                <li
                  key={item}
                  className="flex items-start gap-3 rounded-2xl border border-ink/12 bg-white/60 p-4 text-[14.5px] leading-relaxed text-slate-ink"
                >
                  <span className="mt-1 grid h-5 w-5 shrink-0 place-items-center rounded-full bg-ink text-paper">
                    <Mail size={11} />
                  </span>
                  {item}
                </li>
              ))}
            </ul>
          </div>

          <div className="grid gap-4 self-start">
            <article className="rounded-3xl border border-ink/12 bg-white/60 p-6 sm:p-8">
              <span className="grid h-11 w-11 place-items-center rounded-xl bg-ink text-paper">
                <ShieldCheck size={19} />
              </span>
              <h2 className="mt-4 font-display text-[23px] font-semibold tracking-[-0.02em]">
                Service operator
              </h2>
              <p className="mt-2 text-[14.5px] leading-relaxed text-slate-ink">
                Websachat is a social application operated by the Websachat
                team. The official support address published on this site is
                support@websachat.com.
              </p>
              <a
                href="mailto:support@websachat.com"
                className="mt-4 inline-flex items-center gap-2 text-[14px] font-bold text-deep hover:underline"
              >
                <Mail size={15} />
                support@websachat.com
              </a>
            </article>

            <article className="rounded-3xl border border-ink/12 bg-white/60 p-6 sm:p-8">
              <span className="grid h-11 w-11 place-items-center rounded-xl bg-ink text-paper">
                <Clock size={19} />
              </span>
              <h2 className="mt-4 font-display text-[23px] font-semibold tracking-[-0.02em]">
                Response time
              </h2>
              <p className="mt-2 text-[14.5px] leading-relaxed text-slate-ink">
                After verifying your identity, we respond to privacy and data
                requests within 30 days at the latest. We aim to review other
                support messages as soon as possible.
              </p>
              <Link
                href="/en/privacy/"
                className="mt-4 inline-flex text-[14px] font-bold text-deep hover:underline"
              >
                Privacy Policy
              </Link>
            </article>

            <article className="rounded-3xl border border-ink/12 bg-ink p-6 text-paper sm:p-8">
              <h2 className="font-display text-[21px] font-semibold">
                Policies
              </h2>
              <p className="mt-2 text-[13.5px] leading-relaxed text-mist">
                English versions of our privacy, terms and email policies are
                published on this site.
              </p>
              <div className="mt-4 flex flex-wrap gap-x-4 gap-y-2 text-[13px] font-semibold">
                <Link href="/en/privacy/" className="text-cyan hover:underline">
                  Privacy Policy
                </Link>
                <Link href="/en/terms/" className="text-cyan hover:underline">
                  Terms of Service
                </Link>
                <Link href="/email-policy/" className="text-cyan hover:underline">
                  Email Policy
                </Link>
              </div>
            </article>
          </div>
        </div>
      </section>
    </PageShell>
  );
}
