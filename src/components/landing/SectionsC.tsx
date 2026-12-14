"use client";
import { useState } from "react";
import { Clock, Mail, MessageCircle, Phone, Plus } from "lucide-react";
import { Img, Spinner } from "@/components/ui/kit";
import { useI18n } from "@/components/ui/i18n";
import { api, ApiFailure } from "@/components/ui/api";
import { pick } from "@/lib/i18n";
import { arr, C, DynIcon, link, Reveal, RichText, s, SectionHead, Site } from "./shared";

type Item = { icon: string; title: string; body: string };

export function Security({ c }: { c: C }) {
  return (
    <section id="security" className="relative overflow-hidden bg-night py-16 text-white sm:py-24">
      <div className="container-x grid items-center gap-12 lg:grid-cols-[1fr_1.3fr]">
        <div>
          <SectionHead c={c} dark center={false} />
          <Reveal><Img src={s(c, "image")} alt="" width={900} height={720} className="mx-auto h-auto w-full max-w-md" /></Reveal>
        </div>
        <ul className="grid gap-4 sm:grid-cols-2">
          {arr<Item>(c, "items").map((it, i) => (
            <Reveal key={i} delay={(i % 2) * 0.08}>
              <li className="card-dark h-full p-5">
                <span className="grid size-11 place-items-center rounded-xl bg-brand/15 text-brand"><DynIcon name={it.icon} /></span>
                <h3 className="mt-4 font-extrabold">{it.title}</h3>
                <p className="mt-1.5 text-sm leading-relaxed text-white/65">{it.body}</p>
              </li>
            </Reveal>
          ))}
        </ul>
      </div>
    </section>
  );
}

export function About({ c, site }: { c: C; site: Site }) {
  const { t, locale } = useI18n();
  const ct = site.settings.contact;
  const team = arr<{ name: string; role: string; image?: string }>(c, "team");
  const company = locale === "ar" ? ct.companyNameAr : ct.companyNameEn;
  const legal = locale === "ar" ? ct.legalInfoAr : ct.legalInfoEn;
  const address = locale === "ar" ? ct.addressAr : ct.addressEn;
  return (
    <section id="about" className="bg-white py-16 sm:py-24">
      <div className="container-x">
        <div className="grid items-center gap-12 lg:grid-cols-2">
          <div>
            <SectionHead c={c} center={false} />
            <p className="-mt-4 text-lg leading-relaxed text-muted">{s(c, "body")}</p>
            <div className="mt-8 grid gap-4 sm:grid-cols-2">
              <div className="card p-5"><p className="eyebrow">{t("landing.vision")}</p><p className="mt-2 text-sm leading-relaxed">{s(c, "vision")}</p></div>
              <div className="card p-5"><p className="eyebrow">{t("landing.mission")}</p><p className="mt-2 text-sm leading-relaxed">{s(c, "mission")}</p></div>
            </div>
          </div>
          <Reveal><Img src={s(c, "image")} alt="" width={900} height={720} className="mx-auto h-auto w-full max-w-lg rounded-[var(--radius)] bg-night p-4" /></Reveal>
        </div>
        <div className="mt-12 grid gap-6 lg:grid-cols-3">
          <div className="card p-6">
            <h3 className="font-extrabold">{t("landing.services")}</h3>
            <ul className="mt-3 space-y-2 text-sm text-muted">{arr<string>(c, "services").map((x) => <li key={x}>• {x}</li>)}</ul>
          </div>
          <div className="card p-6">
            <h3 className="font-extrabold">{t("landing.companyInfo")}</h3>
            <div className="mt-3 space-y-1 text-sm text-muted">
              {company && <p className="font-semibold text-ink">{company}</p>}
              {legal && <RichText text={legal} />}
              {address && <p>{address}</p>}
            </div>
          </div>
          <div className="card p-6">
            <h3 className="font-extrabold">{t("landing.contactInfo")}</h3>
            <ul className="mt-3 space-y-2 text-sm">
              {ct.email && <li><a className="link" href={`mailto:${ct.email}`}>{ct.email}</a></li>}
              {ct.phone && <li dir="ltr" className="text-start"><a className="link" href={`tel:${ct.phone}`}>{ct.phone}</a></li>}
            </ul>
          </div>
        </div>
        {team.length > 0 && (
          <div className="mt-12">
            <h3 className="mb-6 text-center text-2xl font-extrabold">{t("landing.team")}</h3>
            <ul className="grid grid-cols-2 gap-5 sm:grid-cols-3 lg:grid-cols-4">
              {team.map((m, i) => (
                <li key={i} className="card overflow-hidden text-center">
                  <div className="aspect-square bg-surface">{m.image && <Img src={m.image} alt={m.name} width={400} height={400} className="size-full object-cover" />}</div>
                  <div className="p-4"><p className="font-extrabold">{m.name}</p><p className="text-sm text-muted">{m.role}</p></div>
                </li>
              ))}
            </ul>
          </div>
        )}
      </div>
    </section>
  );
}

export function ContactForm({ kind, title }: { kind: "SUPPORT" | "PARTNER"; title: string }) {
  const { t, err } = useI18n();
  const [busy, setBusy] = useState(false);
  const [done, setDone] = useState(false);
  const [error, setError] = useState("");
  async function submit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    setBusy(true);
    setError("");
    const f = Object.fromEntries(new FormData(e.currentTarget)) as Record<string, string>;
    try {
      await api("/api/v1/contact", { body: { ...f, kind } });
      setDone(true);
    } catch (x) {
      setError(err(x instanceof ApiFailure ? x.code : ""));
    } finally {
      setBusy(false);
    }
  }
  if (done) return <p className="card p-6 text-center font-semibold text-profit">{t("landing.formThanks")}</p>;
  return (
    <form onSubmit={submit} className="card space-y-3 p-6">
      <h3 className="text-lg font-extrabold">{title}</h3>
      <div className="grid gap-3 sm:grid-cols-2">
        <input name="name" required maxLength={120} placeholder={t("common.name")} aria-label={t("common.name")} className="input" />
        <input name="email" type="email" required maxLength={200} placeholder={t("common.email")} aria-label={t("common.email")} className="input" />
        <input name="phone" maxLength={40} placeholder={t("common.phone")} aria-label={t("common.phone")} className="input" dir="ltr" />
        {kind === "PARTNER" ? <input name="company" maxLength={160} placeholder={t("common.company")} aria-label={t("common.company")} className="input" />
          : <input name="subject" required maxLength={160} placeholder={t("common.subject")} aria-label={t("common.subject")} className="input" />}
      </div>
      <textarea name="message" required minLength={5} maxLength={4000} rows={4} placeholder={t("common.message")} aria-label={t("common.message")} className="input" />
      <input name="website" tabIndex={-1} autoComplete="off" className="hidden" aria-hidden />
      {error && <p className="text-sm font-semibold text-loss">{error}</p>}
      <button disabled={busy} className="btn-primary w-full sm:w-auto">{busy && <Spinner />}{t("common.submit")}</button>
    </form>
  );
}

export function Partners({ c }: { c: C }) {
  return (
    <section id="partners" className="bg-surface py-16 sm:py-24">
      <div className="container-x">
        <SectionHead c={c} />
        <div className="grid items-start gap-8 lg:grid-cols-[1fr_1.1fr]">
          <div className="space-y-4">
            <Img src={s(c, "image")} alt="" width={900} height={700} className="mx-auto h-auto w-full max-w-sm rounded-[var(--radius)] bg-night p-4" />
            {arr<Item>(c, "items").map((it, i) => (
              <Reveal key={i} delay={i * 0.06}>
                <div className="card flex gap-4 p-5">
                  <span className="grid size-11 shrink-0 place-items-center rounded-xl bg-brand/20 text-brand-deep"><DynIcon name={it.icon} /></span>
                  <div><h3 className="font-extrabold">{it.title}</h3><p className="mt-1 text-sm text-muted">{it.body}</p></div>
                </div>
              </Reveal>
            ))}
          </div>
          <ContactForm kind="PARTNER" title={s(c, "formTitle")} />
        </div>
      </div>
    </section>
  );
}

export function Support({ c, site }: { c: C; site: Site }) {
  const { t, locale } = useI18n();
  const ct = site.settings.contact;
  const wa = ct.whatsapp.replace(/[^\d]/g, "");
  const hours = locale === "ar" ? ct.hoursAr : ct.hoursEn;
  const channels = [
    ct.email && { icon: Mail, label: t("common.email"), value: ct.email, href: `mailto:${ct.email}` },
    wa && { icon: MessageCircle, label: t("landing.whatsapp"), value: ct.whatsapp, href: `https://wa.me/${wa}` },
    ct.phone && { icon: Phone, label: t("common.phone"), value: ct.phone, href: `tel:${ct.phone}` },
    hours && { icon: Clock, label: t("landing.hours"), value: hours, href: "" },
  ].filter(Boolean) as { icon: typeof Mail; label: string; value: string; href: string }[];
  return (
    <section id="support" className="bg-white py-16 sm:py-24">
      <div className="container-x">
        <SectionHead c={c} />
        {channels.length > 0 && (
          <ul className="mb-10 grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
            {channels.map((ch) => (
              <li key={ch.label} className="card flex items-center gap-3 p-4">
                <span className="grid size-11 place-items-center rounded-xl bg-night text-brand"><ch.icon size={20} /></span>
                <span className="min-w-0"><span className="block text-xs font-bold uppercase text-muted">{ch.label}</span>
                  {ch.href ? <a href={ch.href} className="block truncate font-bold hover:text-brand-deep" dir="auto" target={ch.href.startsWith("http") ? "_blank" : undefined} rel="noopener noreferrer">{ch.value}</a> : <span className="block font-bold">{ch.value}</span>}
                </span>
              </li>
            ))}
          </ul>
        )}
        <div className="grid items-start gap-8 lg:grid-cols-2">
          <div>
            <h3 className="mb-4 text-xl font-extrabold">{s(c, "faqTitle")}</h3>
            <div className="space-y-3">
              {site.faqs.map((f) => (
                <details key={f.id} className="card group p-0 [&_summary::-webkit-details-marker]:hidden">
                  <summary className="flex cursor-pointer items-center justify-between gap-4 p-4 font-bold">
                    {pick(f, "question", locale)}<Plus size={18} className="shrink-0 transition group-open:rotate-45" />
                  </summary>
                  <p className="px-4 pb-4 text-sm leading-relaxed text-muted">{pick(f, "answer", locale)}</p>
                </details>
              ))}
            </div>
          </div>
          <ContactForm kind="SUPPORT" title={s(c, "formTitle")} />
        </div>
      </div>
    </section>
  );
}

export function Custom({ c }: { c: C }) {
  const cta = link(c, "cta");
  return (
    <section className="bg-white py-16 sm:py-20">
      <div className="container-x grid items-center gap-10 lg:grid-cols-2">
        <div>
          {s(c, "eyebrow") && <p className="eyebrow">{s(c, "eyebrow")}</p>}
          <h2 className="h-section mt-3">{s(c, "title")}</h2>
          <RichText text={s(c, "body")} className="mt-4 text-muted" />
          {cta?.href && <a href={cta.href} className="btn-primary mt-6">{cta.label}</a>}
        </div>
        {s(c, "image") && <Img src={s(c, "image")} alt="" width={900} height={700} className="h-auto w-full rounded-[var(--radius)]" />}
      </div>
    </section>
  );
}
