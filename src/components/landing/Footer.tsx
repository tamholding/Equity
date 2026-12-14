"use client";
import { useEffect, useState } from "react";
import { AlertTriangle, Facebook, Globe, Instagram, LineChart, Linkedin, Twitter, Youtube } from "lucide-react";
import { Modal, Spinner } from "@/components/ui/kit";
import { switchLanguage, useI18n } from "@/components/ui/i18n";
import { pick } from "@/lib/i18n";
import { RichText, Site } from "./shared";
import { Logo } from "./Header";

const SOCIAL: Record<string, typeof Facebook> = {
  facebook: Facebook, instagram: Instagram, x: Twitter, twitter: Twitter, youtube: Youtube, linkedin: Linkedin, tradingview: LineChart,
};

function LegalModal({ slug, onClose }: { slug: string | null; onClose: () => void }) {
  const { locale, t } = useI18n();
  const [doc, setDoc] = useState<{ titleAr: string; titleEn: string; bodyAr: string; bodyEn: string; version: string } | null>(null);
  useEffect(() => {
    if (!slug) return;
    setDoc(null);
    fetch(`/api/v1/legal/${encodeURIComponent(slug)}`).then((r) => (r.ok ? r.json() : null)).then(setDoc).catch(() => setDoc(null));
  }, [slug]);
  return (
    <Modal open={!!slug} onClose={onClose} title={doc ? pick(doc, "title", locale) : "…"} wide labelClose={t("common.close")}>
      {doc ? <RichText text={pick(doc, "body", locale)} className="text-sm text-ink/80" /> : <Spinner />}
    </Modal>
  );
}

export function Footer({ site }: { site: Site }) {
  const { t, locale } = useI18n();
  const [legal, setLegal] = useState<string | null>(null);
  const ct = site.settings.contact;
  const [country, setCountry] = useState("");
  useEffect(() => setCountry(document.cookie.match(/fcp_country=([A-Z]{2})/)?.[1] ?? ""), []);
  const year = new Date().getFullYear();
  const company = locale === "ar" ? ct.companyNameAr : ct.companyNameEn;
  const sections: [string, Parameters<typeof t>[0]][] = [
    ["#products", "nav.products"], ["#platforms", "nav.platforms"], ["#accounts", "nav.accounts"],
    ["#guide", "nav.guide"], ["#partners", "nav.partners"], ["#about", "nav.about"], ["#support", "nav.support"],
  ];
  return (
    <footer className="bg-night-deep text-white/70">
      <div className="container-x grid gap-10 py-14 sm:grid-cols-2 lg:grid-cols-[1.4fr_1fr_1fr_1fr]">
        <div>
          <Logo site={site} light />
          <p className="mt-4 max-w-xs text-sm leading-relaxed">{locale === "ar" ? site.settings.brand.taglineAr : site.settings.brand.taglineEn}</p>
          {site.social.length > 0 && (
            <div className="mt-6">
              <p className="mb-3 text-xs font-bold uppercase tracking-wide text-white">{t("footer.follow")}</p>
              <ul className="flex flex-wrap gap-2">
                {site.social.map((so) => {
                  const Icon = SOCIAL[so.platform.toLowerCase()] ?? Globe;
                  return (
                    <li key={so.id}>
                      <a href={so.url} target="_blank" rel="noopener noreferrer" aria-label={so.platform}
                        className="grid size-10 place-items-center rounded-full border border-white/15 transition hover:border-brand hover:text-brand"><Icon size={18} /></a>
                    </li>
                  );
                })}
              </ul>
            </div>
          )}
        </div>
        <nav aria-label={t("footer.sections")}>
          <p className="mb-4 text-xs font-bold uppercase tracking-wide text-white">{t("footer.sections")}</p>
          <ul className="space-y-2 text-sm">{sections.map(([h, k]) => <li key={h}><a className="hover:text-brand" href={h}>{t(k)}</a></li>)}</ul>
        </nav>
        <div>
          <p className="mb-4 text-xs font-bold uppercase tracking-wide text-white">{t("footer.products")}</p>
          <ul className="space-y-2 text-sm">{site.products.slice(0, 9).map((p) => <li key={p.id}><a className="hover:text-brand" href="#products">{pick(p, "name", locale)}</a></li>)}</ul>
          <p className="mb-3 mt-6 text-xs font-bold uppercase tracking-wide text-white">{t("footer.platforms")}</p>
          <ul className="space-y-2 text-sm">{site.platforms.map((p) => <li key={p.id}><a className="hover:text-brand" href="#platforms">{pick(p, "name", locale)}</a></li>)}</ul>
        </div>
        <div>
          <p className="mb-4 text-xs font-bold uppercase tracking-wide text-white">{t("footer.legal")}</p>
          <ul className="space-y-2 text-sm">
            {site.legal.map((d) => <li key={d.slug}><button type="button" className="text-start hover:text-brand" onClick={() => setLegal(d.slug)}>{pick(d, "title", locale)}</button></li>)}
          </ul>
          <div className="mt-6 space-y-3">
            <label className="block text-xs font-bold uppercase tracking-wide text-white">{t("lang.label")}
              <select className="mt-2 w-full rounded-lg border border-white/15 bg-transparent px-3 py-2 text-sm text-white" value={locale}
                onChange={(e) => switchLanguage(e.target.value as "ar" | "en")}>
                <option className="text-ink" value="ar">العربية</option><option className="text-ink" value="en">English</option>
              </select>
            </label>
            {ct.countries.length > 0 && (
              <label className="block text-xs font-bold uppercase tracking-wide text-white">{t("footer.country")}
                <select className="mt-2 w-full rounded-lg border border-white/15 bg-transparent px-3 py-2 text-sm text-white" value={country}
                  onChange={(e) => { setCountry(e.target.value); document.cookie = `fcp_country=${e.target.value}; path=/; max-age=31536000; samesite=lax`; }}>
                  <option className="text-ink" value="">—</option>
                  {ct.countries.map((c) => <option className="text-ink" key={c} value={c}>{c}</option>)}
                </select>
              </label>
            )}
          </div>
        </div>
      </div>
      <div className="border-t border-white/10">
        <div className="container-x space-y-4 py-8 text-xs leading-relaxed">
          <p className="flex gap-2 rounded-[var(--radius)] border border-copper/40 bg-copper/10 p-4 text-white/85">
            <AlertTriangle size={16} className="mt-0.5 shrink-0 text-copper" />
            <span><strong className="text-white">{t("footer.risk")}: </strong>{locale === "ar" ? ct.riskWarningAr : ct.riskWarningEn}</span>
          </p>
          {(locale === "ar" ? ct.legalInfoAr : ct.legalInfoEn) && <RichText text={locale === "ar" ? ct.legalInfoAr : ct.legalInfoEn} />}
          <p>© {year} {company || (locale === "ar" ? site.settings.brand.siteNameAr : site.settings.brand.siteNameEn)}. {locale === "ar" ? ct.copyrightAr : ct.copyrightEn}</p>
        </div>
      </div>
      <LegalModal slug={legal} onClose={() => setLegal(null)} />
    </footer>
  );
}
