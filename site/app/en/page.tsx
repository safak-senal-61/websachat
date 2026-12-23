import type { Metadata } from "next";
import Link from "next/link";
import { ArrowUpRight, Gamepad2, MessageSquare, Mic, ShieldCheck, Smartphone, Video } from "lucide-react";
import PageShell, { PageHero } from "../../components/PageShell";
import { breadcrumbSchema, pageMeta, SITE } from "../../lib/seo";

export const metadata: Metadata = pageMeta({
  title: "Websachat · Connect. Chat. Have Fun.",
  description:
    "Websachat is a social app for meeting new people: voice rooms, video chat, messaging and party games in one place. Free on Android.",
  path: "/en/",
  english: true,
});

const FEATURES = [
  { icon: MessageSquare, title: "Messaging", body: "One-to-one and group chats with read state, reactions and media sharing." },
  { icon: Mic, title: "Voice rooms", body: "Open a room, take the stage or listen in. Host controls keep the conversation moving." },
  { icon: Video, title: "Video", body: "Start a call, go live or meet someone new through video matching." },
  { icon: Gamepad2, title: "Party games", body: "Who's the Spy?, Truth or Dare and Quick Quiz, played together inside the room." },
];

export default function EnglishHome() {
  return (
    <PageShell
      active="/en/"
      english
      schema={[
        {
          "@context": "https://schema.org",
          "@type": "WebPage",
          name: "Websachat",
          url: `${SITE}/en/`,
          inLanguage: "en",
          description:
            "Websachat is a social app for meeting new people: voice rooms, video chat, messaging and party games in one place.",
        },
        breadcrumbSchema([
          { name: "Home", path: "/" },
          { name: "English", path: "/en/" },
        ]),
      ]}
    >
      <div lang="en">
        <PageHero
          kicker="Social discovery"
          title={<>Connect. Chat. Have fun.</>}
          lead="Meet new people, message friends, join voice rooms and play party games. One account, one app, free on Android."
        >
          <div className="flex flex-wrap gap-2.5">
            <a href="websachat://app/register" className="btn btn-primary">
              Get started
              <ArrowUpRight size={16} />
            </a>
            <Link href="/en/#features" className="btn btn-ghost">
              See features
            </Link>
          </div>
        </PageHero>

        <section className="bg-paper py-16 text-ink lg:py-24">
          <div className="wrap-x">
            <div className="max-w-2xl">
              <span className="kicker text-deep">What it is</span>
              <h2 className="h2 mt-4">A social app built around talking.</h2>
              <p className="lead mt-5 text-slate-ink">
                Websachat brings discovery, messaging, voice rooms, video and
                games into a single app. Instead of switching between five
                products, you keep one profile and one conversation thread.
              </p>
            </div>

            <div id="features" className="mt-12 grid gap-4 sm:grid-cols-2">
              {FEATURES.map((f) => {
                const Icon = f.icon;
                return (
                  <article
                    key={f.title}
                    className="rounded-2xl border border-ink/12 bg-white/60 p-6"
                  >
                    <span className="grid h-11 w-11 place-items-center rounded-xl bg-ink text-paper">
                      <Icon size={19} />
                    </span>
                    <h3 className="mt-4 font-display text-[21px] font-semibold tracking-[-0.02em]">
                      {f.title}
                    </h3>
                    <p className="mt-2 text-[14.5px] leading-relaxed text-slate-ink">
                      {f.body}
                    </p>
                  </article>
                );
              })}
            </div>

            <div className="mt-12 grid gap-6 rounded-3xl border border-ink/12 bg-white/60 p-6 sm:p-9 lg:grid-cols-2">
              <div>
                <h2 className="font-display text-[26px] font-semibold tracking-[-0.02em]">
                  How it works
                </h2>
                <ol className="mt-5 grid gap-3">
                  {[
                    "Create an account with your email and confirm the link we send.",
                    "Pick interests so discovery reflects what you actually like.",
                    "Join a voice room as a listener or take the stage.",
                    "Start a party game when the room needs a nudge.",
                  ].map((step, i) => (
                    <li key={step} className="flex gap-3 text-[14.5px] leading-relaxed text-slate-ink">
                      <span className="grid h-6 w-6 shrink-0 place-items-center rounded-full bg-ink font-mono text-[10px] text-paper">
                        {i + 1}
                      </span>
                      {step}
                    </li>
                  ))}
                </ol>
              </div>
              <div className="rounded-2xl border border-ink/10 bg-ink p-6 text-paper">
                <span className="grid h-10 w-10 place-items-center rounded-xl border border-cyan/25 bg-cyan/10 text-cyan">
                  <ShieldCheck size={18} />
                </span>
                <h2 className="mt-4 font-display text-[20px] font-semibold">
                  Safety by default
                </h2>
                <p className="mt-2 text-[13.5px] leading-relaxed text-mist">
                  Reports go into a prioritised moderation queue, blocking
                  removes visibility both ways, and camera or microphone access
                  only starts with your permission. Data handling is documented
                  with retention periods in the privacy policy.
                </p>
                <div className="mt-4 flex flex-wrap gap-x-4 gap-y-2 text-[13px] font-bold text-cyan">
                  <Link href="/en/privacy/" className="inline-flex items-center gap-1.5">
                    Privacy policy
                    <ArrowUpRight size={14} />
                  </Link>
                  <Link href="/en/terms/" className="inline-flex items-center gap-1.5">
                    Terms
                    <ArrowUpRight size={14} />
                  </Link>
                  <Link href="/email-policy/" className="inline-flex items-center gap-1.5">
                    Email policy
                    <ArrowUpRight size={14} />
                  </Link>
                  <Link href="/en/contact/" className="inline-flex items-center gap-1.5">
                    Contact
                    <ArrowUpRight size={14} />
                  </Link>
                </div>
              </div>
            </div>
          </div>
        </section>

        <section className="bg-ink py-16 text-paper lg:py-20">
          <div className="wrap-x flex flex-col items-start justify-between gap-6 sm:flex-row sm:items-center">
            <div>
              <h2 className="font-display text-[28px] font-semibold tracking-[-0.02em] sm:text-[34px]">
                Free on Android.
              </h2>
              <p className="mt-2 max-w-xl text-[14.5px] text-mist">
                The iOS build is in progress. Turkish is the primary language
                today, with English support rolling out.
              </p>
            </div>
            <div className="flex flex-wrap gap-2.5">
              <a
                href="websachat://app/register"
                className="btn btn-primary inline-flex items-center gap-2"
              >
                <Smartphone size={16} />
                Open in app
              </a>
              <Link href="/indir/" className="btn btn-ghost">
                Download
              </Link>
            </div>
          </div>
        </section>
      </div>
    </PageShell>
  );
}
