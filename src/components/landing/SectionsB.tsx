"use client";
import { useState } from "react";
import { motion } from "framer-motion";
import { Check, ExternalLink, Info } from "lucide-react";
import { Img } from "@/components/ui/kit";
import { useI18n } from "@/components/ui/i18n";
import { pick } from "@/lib/i18n";
import { ArticleCard, ArticleModal } from "./SectionsA";
import { arr, C, link, Reveal, s, SectionHead, Site } from "./shared";

export function Steps({ c }: { c: C }) {
  const steps = arr<{ title: string; body: string; image?: string }>(c, "steps");
  const cta = link(c, "cta");
  return (
    <section id="accounts" className="bg-white py-16 sm:py-24">
      <div className="container-x">
        <SectionHead c={c} />
        <ol className="relative grid gap-6 md:grid-cols-3">
          <div aria-hidden className="absolute inset-x-[16%] top-[76px] hidden h-0.5 bg-[repeating-linear-gradient(90deg,var(--c-primary)_0_10px,transparent_10px_20px)] md:block" />
          {steps.map((st, i) => (
            <Reveal key={i} delay={i * 0.12}>
              <li className="card relative h-full p-7 text-center">
                <div className="relative mx-auto w-40">
                  {st.image && <Img src={st.image} alt="" width={240} height={200} className="h-auto w-full" />}
                  <span className="absolute -top-1 end-0 grid size-9 place-items-center rounded-full bg-night text-sm font-extrabold text-brand">{i + 1}</span>
                </div>
                <h3 className="mt-4 text-lg font-extrabold">{st.title}</h3>
                <p className="mt-2 text-sm leading-relaxed text-muted">{st.body}</p>
              </li>
            </Reveal>
          ))}
        </ol>
        {cta && <div className="mt-10 text-center"><a href={cta.href} className="btn-primary">{cta.label}</a></div>}
      </div>
    </section>
  );
}

export function Funding({ c, site }: { c: C; site: Site }) {
  const { t, locale } = useI18n();
  return (
    <section id="funding" className="relative overflow-hidden bg-night py-16 text-white sm:py-24">
      <div className="container-x grid items-center gap-12 lg:grid-cols-2">
        <Reveal className="order-2 lg:order-1"><Img src={s(c, "image")} alt="" width={1100} height={820} className="h-auto w-full" /></Reveal>
        <div className="order-1 lg:order-2">
          <SectionHead c={c} dark center={false} />
          <p className="-mt-4 mb-6 leading-relaxed text-white/75">{s(c, "body")}</p>
          <ul className="grid gap-3 sm:grid-cols-2">
            {site.payments.map((m) => (
              <li key={m.id} className="card-dark flex items-center gap-3 p-3">
                <span className="grid h-10 w-[72px] shrink-0 place-items-center overflow-hidden rounded-lg bg-white p-1">
                  {m.logoUrl && <Img src={m.logoUrl} alt="" width={160} height={64} className="h-full w-auto" />}
                </span>
                <span className="min-w-0">
                  <span className="block text-sm font-extrabold">{pick(m, "name", locale)}</span>
                  <span className="block text-xs text-white/55">
                    {m.isIntegrated && (m.depositEnabled || m.withdrawalEnabled)
                      ? [m.depositEnabled && t("landing.depositOk"), m.withdrawalEnabled && t("landing.withdrawOk")].filter(Boolean).join(" · ")
                      : t("common.notIntegrated")}
                    {pick(m, "processingTime", locale) && ` · ${pick(m, "processingTime", locale)}`}
                  </span>
                </span>
              </li>
            ))}
          </ul>
          {s(c, "note") && <p className="mt-5 flex gap-2 text-xs leading-relaxed text-white/55"><Info size={14} className="mt-0.5 shrink-0" />{s(c, "note")}</p>}
        </div>
      </div>
    </section>
  );
}

export function Platforms({ c, site }: { c: C; site: Site }) {
  const { t, locale } = useI18n();
  const [active, setActive] = useState(0);
  const p = site.platforms[active];
  return (
    <section id="platforms" className="bg-white py-16 sm:py-24">
      <div className="container-x">
        <SectionHead c={c} />
        {site.platforms.length > 0 && (
          <div className="grid items-center gap-10 lg:grid-cols-[1.1fr_1fr]">
            <Reveal><Img src={s(c, "image")} alt="" width={1100} height={760} className="h-auto w-full" /></Reveal>
            <div>
              <div role="tablist" className="mb-6 flex flex-wrap gap-2">
                {site.platforms.map((pl, i) => (
                  <button key={pl.id} role="tab" type="button" aria-selected={i === active} onClick={() => setActive(i)}
                    className={i === active ? "btn-dark btn-sm" : "btn-outline btn-sm text-ink"}>{pick(pl, "name", locale)}</button>
                ))}
              </div>
              {p && (
                <motion.div key={p.id} initial={{ opacity: 0, y: 12 }} animate={{ opacity: 1, y: 0 }} className="card overflow-hidden">
                  {p.imageUrl && <Img src={p.imageUrl} alt="" width={640} height={400} className="h-40 w-full bg-night object-cover" />}
                  <div className="p-6">
                    <div className="flex flex-wrap items-center gap-2">
                      <h3 className="text-2xl font-extrabold">{pick(p, "name", locale)}</h3>
                      <span className={p.isIntegrated ? "chip bg-profit/12 text-profit" : "chip bg-black/5 text-muted"}>{p.isIntegrated ? t("common.integrated") : t("common.notIntegrated")}</span>
                    </div>
                    <p className="mt-2 text-muted">{pick(p, "desc", locale)}</p>
                    <ul className="mt-4 grid gap-2 sm:grid-cols-2">
                      {(locale === "ar" ? p.featuresAr : p.featuresEn).map((f) => (
                        <li key={f} className="flex items-center gap-2 text-sm"><Check size={16} className="text-brand-deep" />{f}</li>
                      ))}
                    </ul>
                    {p.url && <a href={p.url} target="_blank" rel="noopener noreferrer" className="btn-dark btn-sm mt-6">{s(c, "openLabel")}<ExternalLink size={14} /></a>}
                  </div>
                </motion.div>
              )}
            </div>
          </div>
        )}
      </div>
    </section>
  );
}

export function Education({ c, site }: { c: C; site: Site }) {
  const [open, setOpen] = useState<Site["education"][number] | null>(null);
  const { t } = useI18n();
  return (
    <section id="guide" className="bg-gradient-to-b from-[#e9f8f6] to-white py-16 sm:py-24">
      <div className="container-x">
        <div className="grid items-center gap-10 lg:grid-cols-[1.2fr_1fr]">
          <div>
            <SectionHead c={c} center={false} />
            <ul className="-mt-2 flex flex-wrap gap-2">
              {arr<string>(c, "topics").map((x) => <li key={x} className="chip bg-white px-3 py-1.5 text-sm text-ink shadow-sm">{x}</li>)}
            </ul>
          </div>
          <Reveal><Img src={s(c, "image")} alt="" width={900} height={700} className="mx-auto h-auto w-full max-w-md" /></Reveal>
        </div>
        <div className="mt-12 grid gap-6 sm:grid-cols-2 lg:grid-cols-4">
          {site.education.map((a, i) => (
            <Reveal key={a.id} delay={(i % 4) * 0.07}><ArticleCard a={a} more={t("common.details")} onOpen={() => setOpen(a)} /></Reveal>
          ))}
        </div>
      </div>
      <ArticleModal a={open} onClose={() => setOpen(null)} />
    </section>
  );
}
