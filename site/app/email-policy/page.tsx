import type { Metadata } from 'next';
import LegalPage from '../../components/LegalPage';

export const metadata: Metadata = {
  title: 'Websachat Email Policy',
  description:
    'What email Websachat sends, why transactional messages are sent, how addresses are collected, how promotional consent and unsubscribing work, and how to contact support.',
  alternates: {
    canonical: '/email-policy/',
  },
  openGraph: {
    title: 'Websachat Email Policy',
    description:
      'What email Websachat sends, why transactional messages are sent, how addresses are collected, how promotional consent and unsubscribing work, and how to contact support.',
    url: 'https://websachat.com/email-policy/',
    siteName: 'Websachat',
    locale: 'en_US',
    type: 'website',
    images: [
      {
        url: '/og.png',
        width: 1200,
        height: 630,
        alt: 'Websachat',
      },
    ],
  },
};

const sections = [
  {
    title: '1. Scope',
    body: (
      <p>
        This email policy explains how Websachat uses email, what messages it
        sends and how recipients can contact us. It applies to email sent in
        connection with the websachat.com website and the Websachat Android
        application.
      </p>
    ),
  },
  {
    title: '2. What emails Websachat sends',
    body: (
      <>
        <p>
          Websachat currently sends transactional email that is necessary to
          create and secure an account. These messages are:
        </p>
        <ul className="ml-5 list-disc space-y-1">
          <li>Email address verification and signup codes.</li>
          <li>Password reset messages.</li>
        </ul>
        <p>
          Websachat does not currently send promotional or marketing email,
          newsletters or advertising messages.
        </p>
      </>
    ),
  },
  {
    title: '3. Why you receive transactional email',
    body: (
      <p>
        You receive transactional email because you started an account
        registration or requested a password reset. These messages are part of
        the account security process and are not marketing. For example, a
        verification code confirms that the email address belongs to you, and a
        password reset message lets you regain access to your account.
      </p>
    ),
  },
  {
    title: '4. How email addresses are collected',
    body: (
      <>
        <p>Websachat collects email addresses in the following ways:</p>
        <ul className="ml-5 list-disc space-y-1">
          <li>When you enter an address during account registration.</li>
          <li>When you request a password reset for an existing account.</li>
          <li>When you contact support@websachat.com.</li>
        </ul>
        <p>
          We use the address to deliver the message you requested and to secure
          your account. We do not sell email addresses.
        </p>
      </>
    ),
  },
  {
    title: '5. Promotional email and consent',
    body: (
      <>
        <p>
          Websachat does not currently send promotional email. Creating an
          account, accepting the Terms of Service or receiving transactional
          email is not consent to marketing.
        </p>
        <p>
          If Websachat introduces promotional email in the future, it will
          obtain and record any consent required by applicable law before
          sending. Promotional email will be kept separate from transactional
          email, and the consent process will be described in this policy and
          the Privacy Policy.
        </p>
      </>
    ),
  },
  {
    title: '6. Unsubscribing',
    body: (
      <>
        <p>
          Because the emails Websachat currently sends are transactional and
          necessary to create or secure an account, they do not include an
          unsubscribe link. If you do not want to receive a verification or
          password reset message, do not request it. Closing your account stops
          account-related email.
        </p>
        <p>
          If promotional email is introduced in the future, it will include an
          unsubscribe method, and you will be able to opt out without losing
          access to essential account emails. Websachat does not promise an
          unsubscribe mechanism for essential security email while the account
          remains active.
        </p>
      </>
    ),
  },
  {
    title: '7. Delivery and security',
    body: (
      <>
        <p>
          Websachat uses OneSignal as its email service provider to deliver
          transactional email. OneSignal processes the recipient address and
          message content on our behalf so that the message can be delivered.
          OneSignal&apos;s privacy policy is available at{' '}
          <a
            href="https://onesignal.com/privacy_policy"
            className="text-cyan hover:underline"
            rel="noopener noreferrer"
            target="_blank"
          >
            onesignal.com/privacy_policy
          </a>
          .
        </p>
        <p>
          Email is encrypted in transit with TLS. Access to sending credentials
          and account systems is restricted to authorised people. We do not
          include passwords or other secret account credentials in email.
        </p>
      </>
    ),
  },
  {
    title: '8. Contact about unwanted email',
    body: (
      <p>
        If you receive email from Websachat that you did not expect, or if you
        believe someone used your address to create an account, contact{' '}
        support@websachat.com. Include the sender address, the time you received
        the message and any relevant details so that we can investigate. You can
        also use the{' '}
        <a href="/en/contact/" className="text-cyan hover:underline">
          contact page
        </a>{' '}
        for other support questions.
      </p>
    ),
  },
];

export default function EmailPolicyPage() {
  return (
    <LegalPage
      english
      title="Email Policy"
      subtitle="How Websachat uses email and how recipients can contact us."
      updated="23 December 2026"
      sections={sections}
    />
  );
}
