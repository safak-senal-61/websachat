import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import { ArrowLeft, ArrowUpRight, Clock } from "lucide-react";
import PageShell from "../../../components/PageShell";
import { breadcrumbSchema, pageMeta, SITE } from "../../../lib/seo";
import { getPost, POSTS, type Block } from "../posts";

export function generateStaticParams() {
  return POSTS.map((post) => ({ slug: post.slug }));
}

export const dynamicParams = false;

export async function generateMetadata({
  params,
}: {
  params: Promise<{ slug: string }>;
}): Promise<Metadata> {
  const { slug } = await params;
  const post = getPost(slug);
  if (!post) return {};
  return pageMeta({
    title: `${post.title} · Websachat Blog`,
    description: post.description,
    path: `/blog/${post.slug}/`,
    type: "article",
  });
}

const fmt = (iso: string) =>
  new Date(`${iso}T12:00:00Z`).toLocaleDateString("tr-TR", {
    day: "2-digit",
    month: "long",
    year: "numeric",
  });

function BlockView({ block }: { block: Block }) {
  if (block.type === "h2") {
    return (
      <h2 className="mt-10 font-display text-[24px] leading-tight font-semibold tracking-[-0.02em] sm:text-[28px]">
        {block.text}
      </h2>
    );
  }
  if (block.type === "quote") {
    return (
      <blockquote className="mt-8 border-l-2 border-deep pl-5 font-display text-[19px] leading-snug font-medium text-ink italic sm:text-[22px]">
        {block.text}
      </blockquote>
    );
  }
  if (block.type === "ul") {
    return (
      <ul className="mt-5 grid gap-2.5">
        {block.items.map((item) => (
          <li key={item} className="flex items-start gap-3 text-[15.5px] leading-relaxed text-slate-ink">
            <span aria-hidden="true" className="mt-2 h-1.5 w-1.5 shrink-0 rounded-full bg-deep" />
            {item}
          </li>
        ))}
      </ul>
    );
  }
  return (
    <p
      className={
        block.lead
          ? "mt-6 text-[18px] leading-relaxed text-ink sm:text-[20px]"
          : "mt-5 text-[15.5px] leading-[1.75] text-slate-ink"
      }
    >
      {block.text}
    </p>
  );
}

export default async function BlogPost({
  params,
}: {
  params: Promise<{ slug: string }>;
}) {
  const { slug } = await params;
  const post = getPost(slug);
  if (!post) notFound();

  const related = POSTS.filter((p) => p.slug !== post.slug).slice(0, 2);

  return (
    <PageShell
      active="/blog/"
      schema={[
        {
          "@context": "https://schema.org",
          "@type": "BlogPosting",
          headline: post.title,
          description: post.description,
          datePublished: post.date,
          dateModified: post.updated ?? post.date,
          inLanguage: "tr-TR",
          mainEntityOfPage: {
            "@type": "WebPage",
            "@id": `${SITE}/blog/${post.slug}/`,
          },
          image: `${SITE}/og.png`,
          author: {
            "@type": "Organization",
            name: "Websachat",
            url: SITE,
          },
          publisher: {
            "@type": "Organization",
            name: "Websachat",
            logo: {
              "@type": "ImageObject",
              url: `${SITE}/brand/logo.png`,
            },
          },
        },
        breadcrumbSchema([
          { name: "Ana sayfa", path: "/" },
          { name: "Blog", path: "/blog/" },
          { name: post.title, path: `/blog/${post.slug}/` },
        ]),
      ]}
    >
      <article className="bg-paper pt-12 pb-16 text-ink lg:pt-16 lg:pb-24">
        <div className="wrap-x">
          <Link
            href="/blog/"
            className="inline-flex items-center gap-2 font-mono text-[10.5px] tracking-[0.14em] text-deep uppercase transition-colors hover:text-ink"
          >
            <ArrowLeft size={13} />
            Blog
          </Link>

          <div className="mt-6 flex flex-wrap items-center gap-3">
            <span className="rounded-full bg-ink px-3 py-1 font-mono text-[9.5px] tracking-[0.14em] text-paper uppercase">
              {post.tag}
            </span>
            <time dateTime={post.date} className="font-mono text-[10.5px] text-slate-ink">
              {fmt(post.date)}
            </time>
            <span className="inline-flex items-center gap-1.5 font-mono text-[10.5px] text-slate-ink">
              <Clock size={12} />
              {post.readMins} dk okuma
            </span>
          </div>

          <h1 className="mt-5 max-w-[26ch] font-display text-[34px] leading-[1.02] font-bold tracking-[-0.035em] text-balance sm:text-[46px] lg:text-[54px]">
            {post.title}
          </h1>

          <div className="mt-10 grid gap-10 lg:grid-cols-[0.24fr_0.76fr] lg:gap-16">
            <aside className="lg:sticky lg:top-24 lg:self-start">
              <p className="font-mono text-[9.5px] tracking-[0.16em] text-slate-ink uppercase">
                Yazar
              </p>
              <p className="mt-2 text-[14px] font-semibold">Websachat ekibi</p>
              <p className="mt-1 text-[12.5px] leading-relaxed text-slate-ink">
                Ürün ve topluluk ekibinden notlar.
              </p>
              <div className="mt-6 grid gap-2 border-t border-ink/12 pt-4">
                {POSTS.filter((p) => p.slug !== post.slug)
                  .slice(0, 3)
                  .map((p) => (
                    <Link
                      key={p.slug}
                      href={`/blog/${p.slug}/`}
                      className="text-[12.5px] leading-snug text-slate-ink transition-colors hover:text-deep"
                    >
                      {p.title}
                    </Link>
                  ))}
              </div>
            </aside>

            <div className="max-w-[44rem]">
              {post.blocks.map((block, i) => (
                <BlockView key={i} block={block} />
              ))}

              <div className="mt-12 rounded-2xl border border-ink/12 bg-white/70 p-6">
                <h2 className="font-display text-[22px] font-semibold tracking-[-0.02em]">
                  Websachat’i dene.
                </h2>
                <p className="mt-2 max-w-[34rem] text-[14px] leading-relaxed text-slate-ink">
                  Sesli odalar, görüntülü sohbet ve parti oyunları tek
                  uygulamada. Android’de ücretsiz.
                </p>
                <div className="mt-4 flex flex-wrap gap-2.5">
                  <a href="websachat://app/register" className="btn btn-ink">
                    Katıl
                    <ArrowUpRight size={16} />
                  </a>
                  <Link href="/indir/" className="btn btn-line-ink">
                    İndir
                  </Link>
                </div>
              </div>
            </div>
          </div>

          <section className="mt-16 border-t border-ink/12 pt-10">
            <h2 className="font-display text-[22px] font-semibold tracking-[-0.02em]">
              Devamı
            </h2>
            <div className="mt-5 grid gap-4 sm:grid-cols-2">
              {related.map((p) => (
                <Link
                  key={p.slug}
                  href={`/blog/${p.slug}/`}
                  className="group rounded-2xl border border-ink/12 bg-white/60 p-5 transition-colors hover:border-ink/30"
                >
                  <span className="font-mono text-[9.5px] tracking-[0.14em] text-deep uppercase">
                    {p.tag}
                  </span>
                  <h3 className="mt-2 font-display text-[19px] leading-snug font-semibold tracking-[-0.02em]">
                    {p.title}
                  </h3>
                  <span className="mt-3 inline-flex items-center gap-1.5 text-[12.5px] font-bold text-deep">
                    Oku
                    <ArrowUpRight size={13} />
                  </span>
                </Link>
              ))}
            </div>
          </section>
        </div>
      </article>
    </PageShell>
  );
}
