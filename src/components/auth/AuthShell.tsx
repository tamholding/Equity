"use client";
import { motion } from "framer-motion";
import { Globe } from "lucide-react";
import { I18nProvider, switchLanguage, useI18n } from "@/components/ui/i18n";
import { Img } from "@/components/ui/kit";
import type { Locale } from "@/lib/i18n";

export type Brand = { siteNameAr: string; siteNameEn: string; logoUrl: string; taglineAr: string; taglineEn: string };

function Inner({ brand, title, sub, children, demo }: { brand: Brand; title: string; sub?: string; children: React.ReactNode; demo: boolean }) {
  const { locale, t } = useI18n();
  const name = locale === "ar" ? brand.siteNameAr : brand.siteNameEn;
  return (
    <div className="grid min-h-dvh lg:grid-cols-[1fr_1.05fr]">
      <aside className="relative hidden overflow-hidden bg-night p-12 text-white lg:flex lg:flex-col">
        <div aria-hidden className="absolute -top-32 end-[-20%] size-[520px] rounded-full bg-brand/25 blur-[120px]" />
        <a href="/" className="relative flex items-center gap-3">
          <Img src={brand.logoUrl || "/assets/brand/logo-mark.svg"} alt="" width={44} height={44} className="size-11 rounded-xl" priority />
          <span className="text-lg font-extrabold">{name}</span>
        </a>
        <motion.div className="relative my-auto" initial={{ opacity: 0, y: 20 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.7 }}>
          <Img src="/assets/sections/security.svg" alt="" width={900} height={720} className="mx-auto h-auto w-full max-w-md" priority />
          <p className="mt-6 text-center text-2xl font-extrabold">{locale === "ar" ? brand.taglineAr : brand.taglineEn}</p>
        </motion.div>
        {demo && <p className="relative text-center text-xs text-white/50">{t("demo.banner")}</p>}
      </aside>
      <main className="flex flex-col bg-surface">
        <div className="flex items-center justify-between p-5">
          <a href="/" className="flex items-center gap-2 lg:invisible">
            <Img src={brand.logoUrl || "/assets/brand/logo-mark.svg"} alt="" width={36} height={36} className="size-9 rounded-lg" />
            <span className="font-extrabold">{name}</span>
          </a>
          <button type="button" onClick={() => switchLanguage(locale === "ar" ? "en" : "ar")} className="flex items-center gap-1.5 rounded-full px-3 py-1.5 text-sm font-bold hover:bg-black/5">
            <Globe size={16} />{t("lang.switch")}
          </button>
        </div>
        <div className="flex flex-1 items-center justify-center p-5 pb-16">
          <motion.div className="card w-full max-w-md p-7 sm:p-9" initial={{ opacity: 0, y: 16 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.5 }}>
            <h1 className="text-2xl font-extrabold">{title}</h1>
            {sub && <p className="mt-1.5 text-sm text-muted">{sub}</p>}
            <div className="mt-6">{children}</div>
          </motion.div>
        </div>
      </main>
    </div>
  );
}

export function AuthShell(props: { locale: Locale; tz: string; brand: Brand; title: string; sub?: string; demo: boolean; children: React.ReactNode }) {
  return (
    <I18nProvider locale={props.locale} tz={props.tz}>
      <Inner {...props} />
    </I18nProvider>
  );
}
