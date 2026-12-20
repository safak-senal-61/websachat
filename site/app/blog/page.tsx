import type { Metadata } from "next";
import Link from "next/link";
import { ArrowUpRight } from "lucide-react";
import PageShell, { PageHero } from "../../components/PageShell";
import { breadcrumbSchema, pageMeta, SITE } from "../../lib/seo";
import { POSTS } from "./posts";

export const metadata: Metadata = pageMeta({
  title: "Blog · Websachat",
  description:
    "Sesli sohbet, güvenli tanışma, parti oyunları ve görüntülü sohbet gizliliği üzerine pratik rehberler. Websachat blogu.",
  path: "/blog/",
});

const fmt = (iso: string) =>
  new Date(`${iso}T12:00:00Z`).toLocaleDateString("tr-TR", {
    day: "2-digit",
    month: "long",
    year: "numeric",
  });

export default function BlogPage() {
  const [featured, ...rest] = POSTS;

  return (
    <PageShell
      active="/blog/"
      schema={[
        {
          "@context": "https://schema.org",
          "@type": "Blog",
          name: "Websachat Blog",
          url: `${SITE}/blog/`,
          inLanguage: "tr-TR",
          publisher: {
            "@type": "Organization",
            name: "Websachat",
            url: SITE,
          },
          blogPost: POSTS.map((p) => ({
            "@type": "BlogPosting",
            headline: p.title,
            description: p.description,
            datePublished: p.date,
            url: `${SITE}/blog/${p.slug}/`,
            author: { "@type": "Organization", name: "Websachat" },
          })),
        },
        breadcrumbSchema([
          { name: "Ana sayfa", path: "/" },
          { name: "Blog", path: "/blog/" },
        ]),
      ]}
    >
      <PageHero
        kicker="Blog"
        title="Sohbetin nasıl daha iyi olduğu üzerine."
        lead="Sesli odalar, güvenli tanışma, parti oyunları ve gizlilik. Uygulamanın arkasındaki kararları ve günlük kullanımda işe yarayan pratikleri yazıyoruz."
      />

      <section className="bg-paper py-16 text-ink lg:py-24">
        <div className="wrap-x">
          <article className="grid gap-6 rounded-3xl border border-ink/12 bg-white/60 p-6 lg:grid-cols-[1.15fr_0.85fr] lg:items-center lg:p-9">
            <div>
              <div className="flex flex-wrap items-center gap-3">
                <span className="rounded-full bg-ink px-3 py-1 font-mono text-[9.5px] tracking-[0.14em] text-paper uppercase">
                  {featured.tag}
                </span>
                <span className="font-mono text-[10.5px] text-slate-ink">
                  {fmt(featured.date)} · {featured.readMins} dk okuma
                </span>
              </div>
              <h2 className="mt-4 max-w-[24ch] font-display text-[28px] leading-[1.05] font-bold tracking-[-0.03em] sm:text-[38px]">
                <Link
                  href={`/blog/${featured.slug}/`}
                  className="transition-colors hover:text-deep"
                >
                  {featured.title}
                </Link>
              </h2>
              <p className="mt-4 max-w-[46rem] text-[15px] leading-relaxed text-slate-ink">
                {featured.description}
              </p>
              <Link
                href={`/blog/${featured.slug}/`}
                className="mt-6 inline-flex items-center gap-1.5 text-[13.5px] font-bold text-deep"
              >
                Yazıyı oku
                <ArrowUpRight size={15} />
              </Link>
            </div>
            <div className="rounded-2xl border border-ink/10 bg-ink p-6 text-paper">
              <p className="font-mono text-[9.5px] tracking-[0.16em] text-cyan uppercase">
                Bu sayıda
              </p>
              <p className="mt-3 font-display text-[20px] leading-snug font-semibold">
                Ses seçimi, güvenlik ve topluluk kültürü üzerine dört rehber.
              </p>
              <ul className="mt-4 grid gap-2 text-[13px] text-mist">
                {POSTS.map((p) => (
                  <li key={p.slug} className="border-t border-white/10 pt-2">
                    <Link
                      href={`/blog/${p.slug}/`}
                      className="transition-colors hover:text-paper"
                    >
                      {p.title}
                    </Link>
                  </li>
                ))}
              </ul>
            </div>
          </article>

          <div className="mt-10 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
            {rest.map((post) => (
              <article
                key={post.slug}
                className="flex flex-col rounded-2xl border border-ink/12 bg-white/60 p-5"
              >
                <div className="flex items-center justify-between gap-3">
                  <span className="rounded-full border border-ink/15 px-2.5 py-1 font-mono text-[9px] tracking-[0.14em] text-deep uppercase">
                    {post.tag}
                  </span>
                  <span className="font-mono text-[10px] text-slate-ink">
                    {post.readMins} dk
                  </span>
                </div>
                <h3 className="mt-4 font-display text-[20px] leading-snug font-semibold tracking-[-0.02em]">
                  <Link
                    href={`/blog/${post.slug}/`}
                    className="transition-colors hover:text-deep"
                  >
                    {post.title}
                  </Link>
                </h3>
                <p className="mt-2 flex-1 text-[13.5px] leading-relaxed text-slate-ink">
                  {post.description}
                </p>
                <div className="mt-5 flex items-center justify-between border-t border-ink/10 pt-3">
                  <time dateTime={post.date} className="font-mono text-[10px] text-slate-ink">
                    {fmt(post.date)}
                  </time>
                  <Link
                    href={`/blog/${post.slug}/`}
                    aria-label={`${post.title} yazısını oku`}
                    className="grid h-8 w-8 place-items-center rounded-full border border-ink/15 text-ink transition-colors hover:border-ink hover:bg-ink hover:text-paper"
                  >
                    <ArrowUpRight size={14} />
                  </Link>
                </div>
              </article>
            ))}
          </div>
        </div>
      </section>
    </PageShell>
  );
}
