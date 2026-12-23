import LegalPage from '../../../components/LegalPage';
import { pageMeta } from '../../../lib/seo';

export const metadata = pageMeta({
  title: 'Websachat Terms of Service',
  description:
    'The rules for using Websachat: accounts, acceptable use, spam and abuse prevention, email communications, content, suspension and contact.',
  path: '/en/terms/',
  english: true,
  trPath: '/kosullar/',
  enPath: '/en/terms/',
});

const sections = [
  {
    title: '1. Acceptance and scope',
    body: (
      <>
        <p>
          By using the Websachat website or Android application, you accept these
          Terms of Service. If you do not accept them, do not use the service.
        </p>
        <p>
          These terms apply to all parts of the service, including account
          creation, messaging, voice rooms, video chat, live streaming and party
          games. The Privacy Policy is an inseparable part of these terms.
        </p>
      </>
    ),
  },
  {
    title: '2. Accounts and security',
    body: (
      <>
        <p>
          Provide accurate and current information when you create your account.
          You are responsible for the security of your account and password; do
          not share your password and change it if you notice suspicious
          activity.
        </p>
        <p>
          Unless proven otherwise, you are responsible for activity carried out
          under your account. If you believe your account has been used without
          permission, notify support@websachat.com immediately.
        </p>
      </>
    ),
  },
  {
    title: '3. Age requirement',
    body: (
      <p>
        Websachat may not be used by children under 13. Users between 13 and 18
        must use the service with the consent of a parent or guardian. Accounts
        found not to meet the age requirement are closed.
      </p>
    ),
  },
  {
    title: '4. Acceptable use',
    body: (
      <>
        <p>When using Websachat, you must not:</p>
        <ul className="ml-5 list-disc space-y-1">
          <li>Harass, threaten, intimidate or stalk other people.</li>
          <li>Share content containing hate speech, discrimination, violence or sexual abuse.</li>
          <li>Share another person&apos;s personal information or private images without permission.</li>
          <li>Send spam, create fake accounts or use automated bots.</li>
          <li>Break the application, reverse engineer it or attempt unauthorised access.</li>
          <li>Use the service in a way that slows it down or damages the infrastructure.</li>
          <li>Carry out illegal activity or share illegal content.</li>
          <li>
            Use automated or fraudulent methods to create accounts, manipulate
            engagement, bypass restrictions or send unsolicited messages.
          </li>
        </ul>
        <p>
          We may investigate suspected spam, abuse and fraud and may restrict or
          remove accounts or content while we do so. You must not attempt to
          evade a suspension, block or account restriction.
        </p>
      </>
    ),
  },
  {
    title: '5. User content and licence',
    body: (
      <>
        <p>
          You are responsible for the posts, messages, photos, voice recordings
          and other content you share. You confirm that you have the rights
          necessary to share that content.
        </p>
        <p>
          You give Websachat permission to use your content only to provide and
          improve the service, such as hosting, transmitting, resizing and
          previewing it. This permission is worldwide, royalty-free and
          sublicensable; it ends within a reasonable period after you delete the
          content or close your account. Legal retention obligations and copies
          of messages already delivered to others may remain outside this
          scope.
        </p>
      </>
    ),
  },
  {
    title: '6. Voice rooms, video chat and live streaming',
    body: (
      <>
        <p>
          You may not record voice rooms or video chats without the consent of
          the other participants. Room owners and moderators may mute or remove
          participants who do not follow the rules.
        </p>
        <p>
          In live streams, streaming music, films or other copyrighted content
          without permission is prohibited. Remember that images and information
          shared during a stream may be visible to the public.
        </p>
      </>
    ),
  },
  {
    title: '7. Party games',
    body: (
      <p>
        Party games are provided for entertainment within a room. Humiliating,
        threatening or discriminatory behaviour during a game also violates
        these terms. Cheating, bots or interference with the game flow are
        prohibited; accounts may be temporarily suspended from games for such
        conduct.
      </p>
    ),
  },
  {
    title: '8. Paid features and refunds',
    body: (
      <p>
        If paid features, virtual gifts or subscriptions are offered in the
        future, prices and conditions will be shown clearly before purchase.
        After digital content is delivered, the right of withdrawal may be
        limited to the extent permitted by consumer law. If you contact
        support@websachat.com about an incorrect or duplicate charge, we review
        the matter and provide an appropriate refund where applicable.
      </p>
    ),
  },
  {
    title: '9. Email communications',
    body: (
      <>
        <p>
          You must provide an email address that you are authorised to use and
          keep it accurate. You are responsible for messages sent to the address
          registered to your account.
        </p>
        <p>
          Websachat sends transactional emails that are necessary to create and
          secure your account, such as email address verification and password
          reset messages. These messages are described in the Email Policy and
          are not promotional email.
        </p>
        <p>
          You must not use the service or its communication channels to send
          spam, phishing messages, unsolicited bulk messages or fraudulent
          requests. You must not impersonate another person or falsify message
          headers or sender information.
        </p>
        <p>
          If you receive email from Websachat that you did not expect, contact
          support@websachat.com so that we can investigate. Do not use another
          person&apos;s email address to create an account or to evade a
          restriction.
        </p>
      </>
    ),
  },
  {
    title: '10. Intellectual property',
    body: (
      <p>
        The Websachat name, logo, interface, software and content belong to
        Websachat or its licensors. Under these terms, you receive only a
        personal and non-transferable right to use the service. Unauthorised
        copying, distribution or commercial use is prohibited.
      </p>
    ),
  },
  {
    title: '11. Suspension and termination',
    body: (
      <>
        <p>
          We may warn, temporarily restrict or permanently close accounts that
          violate these terms or the community rules. In serious violations,
          content may be removed without notice.
        </p>
        <p>
          You may close your account at any time from the application. After
          closure, retention of your data follows the periods in the Privacy
          Policy.
        </p>
      </>
    ),
  },
  {
    title: '12. Disclaimer and limitation of liability',
    body: (
      <p>
        Websachat is provided &quot;as is&quot;. We do not guarantee that it will
        operate uninterrupted or error-free. Users are responsible for the
        content of communications between users. To the extent permitted by law,
        we are not liable for indirect or consequential damages. This limitation
        does not affect rights arising from consumer legislation that cannot be
        waived by contract.
      </p>
    ),
  },
  {
    title: '13. Governing law and disputes',
    body: (
      <p>
        These terms are governed by the laws of the Republic of Türkiye. Turkish
        courts and competent consumer arbitration committees have jurisdiction
        over disputes. Your mandatory rights as a consumer are reserved.
      </p>
    ),
  },
  {
    title: '14. Changes to these terms',
    body: (
      <p>
        We may update these terms to reflect changes in the service or
        applicable law. The current version is published on this page, and the
        last updated date is shown at the top. For material changes, we will
        also notify you in the application or by email. Continuing to use the
        service after a change means that you accept the current terms.
      </p>
    ),
  },
  {
    title: '15. Contact and support',
    body: (
      <p>
        For questions about these terms, write to support@websachat.com. We
        respond to requests within 30 days at the latest. For privacy and data
        requests, please use the contact procedure in the Privacy Policy.
      </p>
    ),
  },
];

export default function EnglishTermsPage() {
  return (
    <LegalPage
      english
      title="Terms of Service"
      subtitle="The rules and conditions that apply when you use Websachat."
      updated="23 December 2026"
      sections={sections}
      alternateHref="/kosullar/"
      alternateLabel="Türkçe"
    />
  );
}
