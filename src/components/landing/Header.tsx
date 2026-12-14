"use client";
import { useEffect, useState } from "react";
import { AnimatePresence, motion } from "framer-motion";
import { Globe, LayoutDashboard, LifeBuoy, Menu, X } from "lucide-react";
import { clsx } from "clsx";
import { switchLanguage, useI18n } from "@/components/ui/i18n";
import { Img } from "@/components/ui/kit";
import { AuthModal } from "@/components/auth/AuthModal";
import type { Site } from "./shared";

export type Me = { name: string; kind: "STAFF" | "CLIENT" } | null;

const NAV = [
  ["products", "nav.products"], ["platforms", "nav.platforms"], ["accounts", "nav.accounts"],
  ["guide", "nav.guide"], ["partners", "nav.partners"], ["about", "nav.about"],
] as const;

export function Logo({ site, light }: { site: Site; light?: boolean }) {
  const { locale } = useI18n();
  const name = locale === "ar" ? site.settings.brand.siteNameAr : site.settings.brand.siteNameEn;
  return (
    <a href="/" className="flex items-center gap-2.5" aria-label={name}>
      <Img src={site.settings.brand.logoUrl || "/assets/brand/logo-mark.svg"} alt="" width={40} height={40} className="size-10 rounded-xl object-contain" priority />
      <span className={clsx("max-w-[11rem] text-[15px] font-extrabold leading-tight sm:max-w-none", light ? "text-white" : "text-ink")}>{name}</span>
    </a>
  );
}

export function Header({ site, me, registrationOpen }: { site: Site; me: Me; registrationOpen: boolean }) {
  const { t, locale } = useI18n();
  const [scrolled, setScrolled] = useState(false);
  const [open, setOpen] = useState(false);
  const [auth, setAuth] = useState(false);

  useEffect(() => {
    const on = () => setScrolled(window.scrollY > 24);
    on();
    window.addEventListener("scroll", on, { passive: true });
    const openLogin = () => setAuth(true);
    window.addEventListener("fcp:login", openLogin);
    if (new URLSearchParams(location.search).get("login") === "1") setAuth(true);
    return () => {
      window.removeEventListener("scroll", on);
      window.removeEventListener("fcp:login", openLogin);
    };
  }, []);

  const panel = me ? (me.kind === "STAFF" ? "/admin" : "/dashboard") : null;
  const other = locale === "ar" ? "en" : "ar";

  return (
    <header className="sticky top-0 z-50">
      <div className="hidden bg-night-deep text-[13px] text-white/75 md:block">
        <div className="container-x flex h-9 items-center justify-end gap-6">
          <a href="#support" className="flex items-center gap-1.5 hover:text-white"><LifeBuoy size={14} />{t("nav.support")}</a>
          <button type="button" onClick={() => switchLanguage(other)} className="flex items-center gap-1.5 hover:text-white" lang={other}>
            <Globe size={14} />{t("lang.switch")}
          </button>
          {!me && <button type="button" onClick={() => setAuth(true)} className="font-bold hover:text-white">{t("nav.login")}</button>}
        </div>
      </div>
      <div className={clsx("border-b transition-all duration-300", scrolled ? "border-black/10 bg-white/95 shadow-[0_6px_30px_-12px_rgba(0,0,0,.25)] backdrop-blur" : "border-transparent bg-white")}>
        <nav className="container-x flex h-[72px] items-center justify-between gap-4" aria-label="Main">
          <Logo site={site} />
          <ul className="hidden items-center gap-1 lg:flex">
            {NAV.map(([id, key]) => (
              <li key={id}><a href={`#${id}`} className="rounded-full px-3 py-2 text-[14px] font-bold text-ink/80 transition hover:bg-black/5 hover:text-ink">{t(key)}</a></li>
            ))}
          </ul>
          <div className="flex items-center gap-2">
            {panel ? (
              <a href={panel} className="btn-primary btn-sm"><LayoutDashboard size={16} />{me!.kind === "STAFF" ? t("nav.admin") : t("nav.dashboard")}</a>
            ) : (
              <>
                <button type="button" onClick={() => setAuth(true)} className="btn-outline btn-sm hidden text-ink sm:inline-flex">{t("nav.login")}</button>
                {registrationOpen && <a href="/register" className="btn-primary btn-sm">{t("nav.open")}</a>}
              </>
            )}
            <button type="button" className="rounded-full p-2 hover:bg-black/5 lg:hidden" onClick={() => setOpen(true)} aria-label={t("nav.menu")} aria-expanded={open}>
              <Menu size={22} />
            </button>
          </div>
        </nav>
      </div>

      <AnimatePresence>
        {open && (
          <motion.div className="fixed inset-0 z-[60] bg-black/50 lg:hidden" initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }} onClick={() => setOpen(false)}>
            <motion.aside className="absolute inset-y-0 end-0 flex w-[86%] max-w-sm flex-col bg-night p-6 text-white"
              initial={{ x: locale === "ar" ? "-100%" : "100%" }} animate={{ x: 0 }} exit={{ x: locale === "ar" ? "-100%" : "100%" }}
              transition={{ type: "spring", damping: 28, stiffness: 260 }} onClick={(e) => e.stopPropagation()}>
              <div className="mb-8 flex items-center justify-between">
                <Logo site={site} light />
                <button type="button" onClick={() => setOpen(false)} aria-label={t("nav.close")} className="rounded-full p-2 hover:bg-white/10"><X /></button>
              </div>
              <ul className="space-y-1">
                {[...NAV, ["support", "nav.support"] as const].map(([id, key]) => (
                  <li key={id}><a onClick={() => setOpen(false)} href={`#${id}`} className="block rounded-xl px-3 py-3 text-lg font-bold hover:bg-white/10">{t(key)}</a></li>
                ))}
              </ul>
              <div className="mt-auto space-y-3">
                {!me && <button type="button" onClick={() => { setOpen(false); setAuth(true); }} className="btn-outline-light w-full">{t("nav.login")}</button>}
                {!me && registrationOpen && <a href="/register" className="btn-primary w-full">{t("nav.open")}</a>}
                <button type="button" onClick={() => switchLanguage(other)} className="flex w-full items-center justify-center gap-2 py-2 text-white/80"><Globe size={16} />{t("lang.switch")}</button>
              </div>
            </motion.aside>
          </motion.div>
        )}
      </AnimatePresence>
      <AuthModal open={auth} onClose={() => setAuth(false)} registrationOpen={registrationOpen} />
    </header>
  );
}
