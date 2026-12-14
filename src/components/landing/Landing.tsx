"use client";
import { Info } from "lucide-react";
import { I18nProvider, useI18n } from "@/components/ui/i18n";
import type { Locale } from "@/lib/i18n";
import { Footer } from "./Footer";
import { Header, Me } from "./Header";
import { Hero } from "./Hero";
import { News, Products, Promotions, Why } from "./SectionsA";
import { Education, Funding, Platforms, Steps } from "./SectionsB";
import { About, Custom, Partners, Security, Support } from "./SectionsC";
import type { C, Site } from "./shared";

function Body({ site, me, demo, preview }: { site: Site; me: Me; demo: boolean; preview: boolean }) {
  const { t } = useI18n();
  const reg = site.settings.system.publicRegistration;
  return (
    <>
      {preview && <div className="bg-copper py-2 text-center text-sm font-bold text-copper-ink">{t("common.preview")}</div>}
      {demo && (
        <div className="bg-[#fff4d6] py-1.5 text-center text-xs font-semibold text-[#6b4a00]">
          <Info size={13} className="me-1 inline align-[-2px]" />{t("demo.banner")}
        </div>
      )}
      <Header site={site} me={me} registrationOpen={reg} />
      <main>
        {site.sections.map((sec) => {
          const c = sec.content as C;
          switch (sec.type) {
            case "hero": return <Hero key={sec.key} c={c} />;
            case "promotions": return <Promotions key={sec.key} c={c} site={site} />;
            case "why": return <Why key={sec.key} c={c} />;
            case "news": return <News key={sec.key} c={c} site={site} />;
            case "products": return <Products key={sec.key} c={c} site={site} />;
            case "steps": return <Steps key={sec.key} c={c} />;
            case "funding": return <Funding key={sec.key} c={c} site={site} />;
            case "platforms": return <Platforms key={sec.key} c={c} site={site} />;
            case "education": return <Education key={sec.key} c={c} site={site} />;
            case "security": return <Security key={sec.key} c={c} />;
            case "about": return <About key={sec.key} c={c} site={site} />;
            case "partners": return <Partners key={sec.key} c={c} />;
            case "support": return <Support key={sec.key} c={c} site={site} />;
            default: return <Custom key={sec.key} c={c} />;
          }
        })}
      </main>
      <Footer site={site} />
    </>
  );
}

export function Landing(props: { site: Site; me: Me; demo: boolean; preview: boolean; locale: Locale }) {
  return (
    <I18nProvider locale={props.locale} tz={props.site.settings.system.timezone}>
      <Body {...props} />
    </I18nProvider>
  );
}
