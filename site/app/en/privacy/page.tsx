import LegalPage from '../../../components/LegalPage';
import { pageMeta } from '../../../lib/seo';

export const metadata = pageMeta({
  title: 'Websachat Privacy Policy',
  description:
    'How Websachat collects, uses, shares, retains and deletes personal data, including account emails, push notifications, service providers and privacy rights.',
  path: '/en/privacy/',
  english: true,
  trPath: '/gizlilik/',
  enPath: '/en/privacy/',
});

const sections = [
  {
    title: '1. Scope and data controller',
    body: (
      <>
        <p>
          This privacy policy applies to the websachat.com website, the
          Websachat Android application and the server endpoints used by these
          services. In this policy, &quot;we&quot;, &quot;us&quot; and
          &quot;Websachat&quot; refer to the team that operates the service.
        </p>
        <p>
          Websachat is the data controller for the personal data described in
          this policy. You can send questions about the processing of your
          personal data, as well as access and deletion requests, to
          support@websachat.com. After we verify your identity, we respond to
          requests within 30 days at the latest.
        </p>
      </>
    ),
  },
  {
    title: '2. Information we collect',
    body: (
      <>
        <p>We collect the following groups of information to provide the service:</p>
        <ul className="ml-5 list-disc space-y-1">
          <li>
            <b>Account information:</b> email address, username, an
            irreversible hash of your password, email verification status and
            account creation date.
          </li>
          <li>
            <b>Profile information:</b> display name, profile photo, short
            biography, interests and profile visibility settings.
          </li>
          <li>
            <b>Content:</b> messages, voice messages, photos, posts, room
            participation, likes and comments, and your party game results.
          </li>
          <li>
            <b>Technical information:</b> IP address, device model, operating
            system and application version, sign-in records, and crash and
            error reports.
          </li>
          <li>
            <b>Usage information:</b> screens you open, search queries, how you
            interact with notifications, and session duration.
          </li>
          <li>
            <b>Voice and video communication information:</b> technical
            measurements such as call duration, participant count and
            connection quality. Rooms and calls are not recorded by default;
            recording can only start with the explicit knowledge of all
            participants and a notice shown in the interface.
          </li>
        </ul>
        <p>
          If paid features are offered, your card details are not stored
          directly by us. We retain the transaction identifier and receipt
          information returned by the payment provider.
        </p>
      </>
    ),
  },
  {
    title: '3. How we use information',
    body: (
      <>
        <p>We use the information we collect for the following purposes:</p>
        <ul className="ml-5 list-disc space-y-1">
          <li>To create your account, authenticate your session and provide the service.</li>
          <li>To deliver messages, rooms and calls, and to match participants.</li>
          <li>To prepare room, broadcast and people recommendations based on your interests.</li>
          <li>To send notifications and apply your notification preferences.</li>
          <li>To detect and prevent spam, fraud, harassment and rule violations.</li>
          <li>To debug errors, measure performance and improve the service.</li>
          <li>To respond to support requests and meet legal obligations.</li>
        </ul>
        <p>
          We do not sell your data for advertising and we do not transfer it to
          third parties for marketing purposes.
        </p>
      </>
    ),
  },
  {
    title: '4. Legal bases for processing',
    body: (
      <>
        <p>
          We process personal data under the following bases in Article 5 of
          Turkish Personal Data Protection Law No. 6698 (KVKK): the
          establishment and performance of a contract, compliance with a legal
          obligation, the establishment or protection of a right, and legitimate
          interests.
        </p>
        <p>
          For processing that relies on consent, such as marketing
          notifications, optional profile fields and analytics cookies, we ask
          for your explicit consent separately. You may withdraw your consent at
          any time; withdrawal does not affect processing carried out before
          withdrawal.
        </p>
      </>
    ),
  },
  {
    title: '5. Cookies and similar technologies',
    body: (
      <>
        <p>
          The website uses strictly necessary cookies for session continuity
          and security. Sign-in and verification flows do not work without
          these cookies.
        </p>
        <p>
          Analytics cookies for visit counts and page performance only run when
          you consent. You can delete or block cookies in your browser settings;
          some features may not work as expected if you do.
        </p>
      </>
    ),
  },
  {
    title: '6. How we share information',
    body: (
      <>
        <p>
          We work with a limited number of service providers to operate the
          service. Providers process data only on our instructions and only to
          the extent required for the service:
        </p>
        <ul className="ml-5 list-disc space-y-1">
          <li>Supabase: authentication and session management.</li>
          <li>Neon: application database.</li>
          <li>Cloudflare R2 and Workers: media storage and API hosting.</li>
          <li>Agora and RealtimeKit: voice and video communication infrastructure.</li>
          <li>
            OneSignal: push notifications and transactional email delivery
            (email address verification and password reset messages).
          </li>
        </ul>
        <p>
          Apart from these providers, we may share your data with competent
          authorities only in response to a valid legal request, or with a
          buyer in the event of a merger or transfer and after notifying you.
          In every case, sharing is subject to the limits required by applicable
          law.
        </p>
      </>
    ),
  },
  {
    title: '7. Email Communications and Service Providers',
    body: (
      <>
        <p>
          Websachat uses OneSignal as its email service provider for
          transactional email. OneSignal processes the recipient email address
          and the content of the message on our behalf so that the message can
          be delivered. OneSignal&apos;s privacy policy is available at{' '}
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
          Transactional emails are necessary to create and secure your account.
          At the time of this policy, Websachat sends the following
          transactional emails through OneSignal:
        </p>
        <ul className="ml-5 list-disc space-y-1">
          <li>Email address verification and signup codes.</li>
          <li>Password reset messages.</li>
        </ul>
        <p>
          If we enable account security notifications or other essential
          service communications, they will be treated as transactional emails
          and described in this policy.
        </p>
        <p>
          Transactional emails are different from promotional or marketing
          emails. Websachat does not currently send promotional or marketing
          email. Creating an account or accepting the Terms of Service is not
          consent to marketing, and we do not claim consent that the application
          has not implemented and recorded.
        </p>
        <p>
          If we introduce promotional email in the future, we will obtain and
          record any consent required by applicable law and provide an
          unsubscribe method. Promotional email will remain separate from
          transactional email.
        </p>
        <p>
          We collect email addresses when you register an account, request a
          password reset or contact support. We use these addresses to deliver
          the messages you request and to secure your account. We do not sell
          email addresses.
        </p>
      </>
    ),
  },
  {
    title: '8. International transfers',
    body: (
      <p>
        The servers of the infrastructure providers we use may be located
        outside Türkiye. Your data may therefore be transferred abroad. Transfers
        are made with appropriate safeguards under Article 9 of the KVKK,
        through standard contracts and the data processing commitments of our
        providers.
      </p>
    ),
  },
  {
    title: '9. Retention periods',
    body: (
      <>
        <p>
          We retain your account and profile data for as long as your account
          remains open. When you delete your account, your data is removed from
          accessible systems within 30 days and deleted from backups within 90
          days at the latest.
        </p>
        <p>
          Data that must be retained by law, such as security records and
          transaction history, is kept for the period required by applicable
          legislation. Aggregated statistics that cannot be linked to an
          individual may be retained for longer.
        </p>
      </>
    ),
  },
  {
    title: '10. Data security',
    body: (
      <>
        <p>
          Data is encrypted with TLS in transit, passwords are stored in an
          irreversible form, and database access is restricted with row-level
          security rules. Access to the administration panel and server keys is
          limited to authorised people and recorded operations.
        </p>
        <p>
          If we detect a data breach, we notify affected users and the competent
          authorities within the period required by applicable law.
        </p>
      </>
    ),
  },
  {
    title: '11. Your rights',
    body: (
      <>
        <p>You have the following rights regarding your personal data:</p>
        <ul className="ml-5 list-disc space-y-1">
          <li>To learn whether your data is processed and to request information if it has been processed.</li>
          <li>To learn the purpose of processing and whether the data is used in accordance with that purpose.</li>
          <li>To request correction of incomplete or inaccurate data.</li>
          <li>To request deletion or destruction of your data.</li>
          <li>To learn the third parties to whom your data has been transferred.</li>
          <li>To object to a result that is against you arising from automated analysis.</li>
          <li>To request compensation if you suffer damage due to unlawful processing.</li>
        </ul>
        <p>
          Send your request from the email address registered to your account to
          support@websachat.com. If you are not satisfied with the result, you
          may complain to the Turkish Personal Data Protection Board.
        </p>
      </>
    ),
  },
  {
    title: "12. Children's privacy",
    body: (
      <p>
        Websachat is not directed at children under 13, and we do not knowingly
        collect data from this age group. Users between 13 and 18 must use the
        service with the consent of a parent or guardian. If we become aware
        that a child&apos;s data has been collected without permission, we close
        the account and delete the data. Parents may contact
        support@websachat.com about this.
      </p>
    ),
  },
  {
    title: '13. Changes to this policy',
    body: (
      <p>
        We may update this policy to reflect changes in the service or
        applicable law. The current version is always published on this page,
        and the last updated date is shown at the top. If a change materially
        affects your rights, we will also notify you in the application or by
        email.
      </p>
    ),
  },
  {
    title: '14. Contact',
    body: (
      <p>
        You can write to support@websachat.com about this privacy policy, your
        personal data or deletion requests. After verifying your identity, we
        respond to requests within 30 days at the latest.
      </p>
    ),
  },
];

export default function EnglishPrivacyPage() {
  return (
    <LegalPage
      english
      title="Privacy Policy"
      subtitle="How Websachat collects, uses and protects your data."
      updated="23 December 2026"
      sections={sections}
      alternateHref="/gizlilik/"
      alternateLabel="Türkçe"
    />
  );
}
