"use client";
import { useState } from "react";
import { motion } from "framer-motion";
import { ArrowUpRight, Gift } from "lucide-react";
import { Img, Modal, StatusChip } from "@/components/ui/kit";
import { useI18n } from "@/components/ui/i18n";
import { pick } from "@/lib/i18n";
import { AVAILABILITY_LABELS, lbl } from "@/lib/labels";
import { arr, C, DynIcon, Reveal, RichText, s, SectionHead, Site } from "./shared";

type Article = Site["news"][number];

export function Promotions({ c, site }: { c: C; site: Site }) {
  const { t, locale, date } = useI18n();
  const [terms, setTerms] = useState<Site["promotions"][number] | null>(null);
  if (site.promotions.length === 0) return null; // only authorised, active, in-date offers are ever shown
  return (
    <section className="bg-gradient-to-b from-[#e9f8f6] to-white py-16 sm:py-20">
      <div className="container-x">
        <SectionHead c={c} />
        <div className="grid gap-6 md:grid-cols-2">
          {site.promotions.map((p, i) => (
            <Reveal key={p.id} delay={i * 0.08}>
              <article className="card grid h-full overflow-hidden sm:grid-cols-[1fr_200px]">
                <div className="p-6 sm:p-8">
                  <span className="chip bg-copper/15 text-copper-ink"><Gift size={14} />{p.bonusPercent ? `${t("landing.bonus")} ${Number(p.bonusPercent)}%` : t("landing.bonus")}</span>
                  <h3 className="mt-3 text-2xl font-extrabold">{pick(p, "title", locale)}</h3>
                  <p className="mt-2 text-muted">{pick(p, "desc", locale)}</p>
                  {p.endsAt && <p className="mt-3 text-xs text-muted">{t("landing.validUntil")}: {date(p.endsAt, false)}</p>}
                  <div className="mt-5 flex flex-wrap gap-3">
                    <a href={p.ctaUrl || "/register"} className="btn-primary btn-sm">{t("nav.open")}</a>
                    <button type="button" className="btn-outline btn-sm" onClick={() => setTerms(p)}>{t("landing.terms")}</button>
                  </div>
                </div>
                <div className="hidden items-center justify-center bg-night p-4 sm:flex">
                  <Img src={p.imageUrl || s(c, "image")} alt="" width={400} height={320} className="h-auto w-full" />
                </div>
              </article>
            </Reveal>
          ))}
        </div>
      </div>
      <Modal open={!!terms} onClose={() => setTerms(null)} title={t("landing.terms")} labelClose={t("common.close")}>
        {terms && <RichText text={pick(terms, "terms", locale)} className="text-sm text-muted" />}
      </Modal>
    </section>
  );
}

export function Why({ c }: { c: C }) {
  const cards = arr<{ icon: string; title: string; body: string; href?: string; linkLabel?: string }>(c, "cards");
  return (
    <section className="bg-white py-16 sm:py-24">
      <div className="container-x">
        <SectionHead c={c} />
        <div className="grid gap-6 md:grid-cols-3">
          {cards.map((card, i) => (
            <Reveal key={i} delay={i * 0.1}>
              <motion.article whileHover={{ y: -6 }} className="card group flex h-full flex-col p-7 transition-shadow hover:shadow-[0_24px_50px_-28px_rgba(0,107,103,.55)]">
                <DynIcon name={card.icon} size={28} className="size-14" />
                <h3 className="mt-5 text-xl font-extrabold">{card.title}</h3>
                <p className="mt-2 flex-1 leading-relaxed text-muted">{card.body}</p>
                {card.href && <a href={card.href} className="link mt-5 inline-flex items-center gap-1 text-sm">{card.linkLabel}<ArrowUpRight size={16} className="rtl:-scale-x-100" /></a>}
              </motion.article>
            </Reveal>
          ))}
        </div>
      </div>
    </section>
  );
}

export function ArticleModal({ a, onClose }: { a: Article | null; onClose: () => void }) {
  const { t, locale, date } = useI18n();
  return (
    <Modal open={!!a} onClose={onClose} title={a ? pick(a, "title", locale) : ""} wide labelClose={t("common.close")}>
      {a && (
        <div>
          {a.videoUrl && /^https:\/\/www\.youtube-nocookie\.com\/embed\/[\w-]+$/.test(a.videoUrl) ? (
            <iframe className="mb-5 aspect-video w-full rounded-xl" src={a.videoUrl} title={pick(a, "title", locale)} allowFullScreen loading="lazy" />
          ) : a.imageUrl ? (
            <Img src={a.imageUrl} alt="" width={1280} height={720} className="mb-5 aspect-video w-full rounded-xl bg-night object-cover" />
          ) : null}
          <p className="mb-4 text-xs font-bold uppercase tracking-wide text-muted">{date(a.publishedAt, false)}</p>
          <RichText text={pick(a, "body", locale)} className="text-[15px] text-ink/85" />
          {a.sourceUrl && <a className="link mt-5 inline-block text-sm" href={a.sourceUrl} target="_blank" rel="noopener noreferrer nofollow">{t("landing.source")} ↗</a>}
        </div>
      )}
    </Modal>
  );
}

export function ArticleCard({ a, more, onOpen, dark }: { a: Article; more: string; onOpen: () => void; dark?: boolean }) {
  const { locale, t } = useI18n();
  return (
    <motion.article whileHover={{ y: -5 }} className={dark ? "card-dark flex h-full flex-col overflow-hidden" : "card flex h-full flex-col overflow-hidden"}>
      <div className="relative aspect-[16/10] overflow-hidden bg-night">
        {a.imageUrl && <Img src={a.imageUrl} alt="" width={640} height={400} className="size-full object-cover transition duration-500 hover:scale-105" sizes="(max-width:768px) 100vw, 33vw" />}
        <span className="chip absolute start-3 top-3 bg-white/90 text-ink">{a.videoUrl ? t("landing.video") : a.category}</span>
      </div>
      <div className="flex flex-1 flex-col p-5">
        <h3 className={dark ? "text-lg font-extrabold text-white" : "text-lg font-extrabold"}>{pick(a, "title", locale)}</h3>
        <p className={dark ? "mt-2 flex-1 text-sm text-white/65" : "mt-2 flex-1 text-sm text-muted"}>{pick(a, "excerpt", locale)}</p>
        <button type="button" onClick={onOpen} className={dark ? "mt-4 self-start text-sm font-bold text-brand hover:underline" : "link mt-4 self-start text-sm"}>{more} →</button>
      </div>
    </motion.article>
  );
}

export function News({ c, site }: { c: C; site: Site }) {
  const { t } = useI18n();
  const [open, setOpen] = useState<Article | null>(null);
  return (
    <section id="news" className="bg-surface py-16 sm:py-24">
      <div className="container-x">
        <SectionHead c={c} />
        {site.news.length === 0 ? (
          <p className="mx-auto max-w-md rounded-[var(--radius)] border border-dashed border-black/15 bg-white p-6 text-center text-sm text-muted">{t("landing.noNews")}</p>
        ) : (
          <div className="grid gap-6 sm:grid-cols-2 lg:grid-cols-3">
            {site.news.map((a, i) => (
              <Reveal key={a.id} delay={(i % 3) * 0.08}><ArticleCard a={a} more={s(c, "moreLabel")} onOpen={() => setOpen(a)} /></Reveal>
            ))}
          </div>
        )}
      </div>
      <ArticleModal a={open} onClose={() => setOpen(null)} />
    </section>
  );
}

export function Products({ c, site }: { c: C; site: Site }) {
  const { t, locale } = useI18n();
  const [open, setOpen] = useState<Site["products"][number] | null>(null);
  return (
    <section id="products" className="relative overflow-hidden bg-night py-16 text-white sm:py-24">
      <div aria-hidden className="absolute -end-40 top-10 size-[480px] rounded-full bg-brand/15 blur-[110px]" />
      <div className="container-x relative grid items-center gap-12 lg:grid-cols-[1fr_1.25fr]">
        <div>
          <SectionHead c={c} dark center={false} />
          <Reveal><Img src={s(c, "image")} alt="" width={900} height={760} className="mx-auto h-auto w-full max-w-md" /></Reveal>
        </div>
        <div className="grid gap-3 sm:grid-cols-2">
          {site.products.map((p, i) => (
            <Reveal key={p.id} delay={(i % 2) * 0.06}>
              <button type="button" onClick={() => setOpen(p)} className="card-dark group flex w-full items-center gap-4 p-4 text-start transition hover:border-brand/60 hover:bg-white/[0.08]">
                <span className="grid size-14 shrink-0 place-items-center rounded-2xl bg-white"><Img src={p.imageUrl || p.icon} alt="" width={64} height={64} className="size-11" /></span>
                <span className="min-w-0 flex-1">
                  <span className="block font-extrabold">{pick(p, "name", locale)}</span>
                  <span className="mt-0.5 block truncate text-sm text-white/60">{pick(p, "short", locale)}</span>
                </span>
                <ArrowUpRight size={18} className="shrink-0 text-brand opacity-60 transition group-hover:opacity-100 rtl:-scale-x-100" />
              </button>
            </Reveal>
          ))}
        </div>
      </div>
      <Modal open={!!open} onClose={() => setOpen(null)} title={open ? pick(open, "name", locale) : ""} labelClose={t("common.close")}>
        {open && (
          <div className="space-y-4">
            <div className="flex items-center gap-4">
              <span className="grid size-16 place-items-center rounded-2xl bg-surface"><Img src={open.imageUrl || open.icon} alt="" width={64} height={64} className="size-12" /></span>
              <StatusChip status={open.availability} label={lbl(AVAILABILITY_LABELS, open.availability, locale)} />
            </div>
            <p className="font-semibold">{pick(open, "short", locale)}</p>
            <RichText text={pick(open, "detail", locale)} className="text-sm text-muted" />
            <a href="/register" className="btn-primary btn-sm">{t("nav.open")}</a>
          </div>
        )}
      </Modal>
    </section>
  );
}
