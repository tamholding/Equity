"use client";
import { createContext, useContext, useEffect, useState } from "react";
import { BadgeCheck, FileClock, Globe, Inbox, LayoutDashboard, LogOut, Menu, Palette, ScrollText, Settings, ShieldAlert, Users, Wallet, X, ArrowLeftRight, UserCog } from "lucide-react";
import clsx from "clsx";
import { I18nProvider, switchLanguage, useI18n } from "@/components/ui/i18n";
import { Img, ToastProvider } from "@/components/ui/kit";
import type { Brand } from "@/components/auth/AuthShell";
import { logout } from "@/components/dashboard/Dashboard";
import type { Locale, TKey } from "@/lib/i18n";
import { PermCtx, StepUpProvider } from "./AdminKit";
import { Overview } from "./Overview";
import { ClientDetail, Clients } from "./Clients";
import { Approvals, Transactions } from "./Finance";
import { RequestsAdmin } from "./RequestsAdmin";
import { Content } from "./Content";
import { Messages } from "./Messages";
import { Staff } from "./Staff";
import { AuditLog, SecurityLog } from "./Logs";
import { SystemSettings } from "./SystemSettings";

type Me = { name: string; email: string; roleAr: string; roleEn: string };
export type AdminCfg = { currencies: string[]; defaultCurrency: string };
export const CfgCtx = createContext<AdminCfg>({ currencies: ["USD"], defaultCurrency: "USD" });
export const useCfg = () => useContext(CfgCtx);

const NAV: { k: string; l: TKey; icon: typeof Users; perm: string }[] = [
  { k: "overview", l: "adm.overview", icon: LayoutDashboard, perm: "dashboard.view" },
  { k: "clients", l: "adm.clients", icon: Users, perm: "clients.view" },
  { k: "transactions", l: "adm.transactions", icon: Wallet, perm: "transactions.view" },
  { k: "approvals", l: "adm.approvals", icon: BadgeCheck, perm: "transactions.approve" },
  { k: "requests", l: "adm.requests", icon: ArrowLeftRight, perm: "requests.view" },
  { k: "content", l: "adm.content", icon: Palette, perm: "cms.view" },
  { k: "messages", l: "adm.messages", icon: Inbox, perm: "messages.view" },
  { k: "staff", l: "adm.staff", icon: UserCog, perm: "staff.view" },
  { k: "audit", l: "adm.audit", icon: ScrollText, perm: "audit.view" },
  { k: "security", l: "adm.security", icon: ShieldAlert, perm: "security.view" },
  { k: "settings", l: "adm.settings", icon: Settings, perm: "settings.manage" },
];

/** Hash routing: #clients, #client/<id>, … keeps the admin a single page with working back/forward. */
export function go(hash: string) { window.location.hash = hash; }
function useHash() {
  const [h, setH] = useState("");
  useEffect(() => {
    const f = () => setH(window.location.hash.slice(1));
    f();
    window.addEventListener("hashchange", f);
    return () => window.removeEventListener("hashchange", f);
  }, []);
  return h;
}

function Shell({ brand, me, perms, demoEnv }: { brand: Brand; me: Me; perms: Set<string>; demoEnv: boolean }) {
  const { t, locale } = useI18n();
  const hash = useHash();
  const [menu, setMenu] = useState(false);
  const nav = NAV.filter((n) => perms.has(n.perm));
  const [page, arg] = hash.split("/");
  const current = page || nav[0]?.k || "";
  useEffect(() => setMenu(false), [hash]);
  const allowed = (k: string) => nav.some((n) => n.k === k) || (k === "client" && perms.has("clients.view"));
  const view = !allowed(current) ? <p className="card p-8 text-center text-muted">{t("adm.forbidden")}</p> : {
    overview: <Overview />, clients: <Clients />, client: <ClientDetail id={arg ?? ""} />, transactions: <Transactions />, approvals: <Approvals />,
    requests: <RequestsAdmin />, content: <Content />, messages: <Messages />, staff: <Staff />, audit: <AuditLog />, security: <SecurityLog />, settings: <SystemSettings />,
  }[current] ?? null;
  const name = locale === "ar" ? brand.siteNameAr : brand.siteNameEn;
  const side = (
    <nav className="flex h-full flex-col bg-night text-white">
      <a href="/" className="flex items-center gap-2 border-b border-white/10 p-4">
        <Img src={brand.logoUrl || "/assets/brand/logo-mark.svg"} alt="" width={36} height={36} className="size-9 rounded-lg" />
        <span className="min-w-0"><span className="block truncate font-extrabold">{name}</span><span className="block text-[11px] uppercase tracking-wide text-brand">{t("adm.title")}</span></span>
      </a>
      <ul className="flex-1 space-y-0.5 overflow-y-auto p-2">
        {nav.map((n) => (
          <li key={n.k}>
            <a href={`#${n.k}`} className={clsx("flex items-center gap-3 rounded-lg px-3 py-2.5 text-sm font-semibold transition", (current === n.k || (current === "client" && n.k === "clients")) ? "bg-brand text-brand-ink" : "text-white/75 hover:bg-white/10 hover:text-white")}>
              <n.icon size={18} />{t(n.l)}
            </a>
          </li>
        ))}
      </ul>
      <div className="border-t border-white/10 p-3 text-sm">
        <p className="truncate font-bold">{me.name}</p>
        <p className="truncate text-xs text-white/55">{locale === "ar" ? me.roleAr : me.roleEn} · {me.email}</p>
        <div className="mt-3 flex gap-1">
          <a href="/" target="_blank" className="flex flex-1 items-center justify-center gap-1 rounded-lg bg-white/10 py-2 text-xs font-bold hover:bg-white/15"><FileClock size={14} />{t("adm.viewSite")}</a>
          <button type="button" onClick={() => switchLanguage(locale === "ar" ? "en" : "ar")} className="grid w-10 place-items-center rounded-lg bg-white/10 hover:bg-white/15" aria-label={t("lang.label")}><Globe size={15} /></button>
          <button type="button" onClick={logout} className="grid w-10 place-items-center rounded-lg bg-white/10 hover:bg-loss" aria-label={t("common.logout")}><LogOut size={15} className="rtl:-scale-x-100" /></button>
        </div>
      </div>
    </nav>
  );
  return (
    <div className="min-h-dvh bg-surface lg:grid lg:grid-cols-[260px_1fr]">
      <aside className="sticky top-0 hidden h-dvh lg:block">{side}</aside>
      {menu && <div className="fixed inset-0 z-50 flex lg:hidden"><div className="w-72">{side}</div><button type="button" aria-label={t("nav.close")} className="flex-1 bg-black/50" onClick={() => setMenu(false)}><X className="ms-auto me-4 text-white" /></button></div>}
      <div className="min-w-0">
        {demoEnv && <div className="bg-[#fff4d6] py-1 text-center text-xs font-semibold text-[#6b4a00]">{t("demo.banner")}</div>}
        <header className="sticky top-0 z-30 flex h-14 items-center gap-3 border-b border-black/5 bg-white/90 px-4 backdrop-blur lg:hidden">
          <button type="button" onClick={() => setMenu(true)} aria-label={t("nav.menu")}><Menu /></button>
          <span className="font-extrabold">{t("adm.title")}</span>
        </header>
        <main className="mx-auto max-w-[1400px] p-4 sm:p-6">{view}</main>
      </div>
    </div>
  );
}

export function AdminApp(props: { locale: Locale; tz: string; brand: Brand; demoEnv: boolean; me: Me; permissions: string[] } & AdminCfg) {
  const perms = new Set(props.permissions);
  return (
    <I18nProvider locale={props.locale} tz={props.tz}>
      <ToastProvider>
        <PermCtx.Provider value={perms}>
          <CfgCtx.Provider value={{ currencies: props.currencies, defaultCurrency: props.defaultCurrency }}>
            <StepUpProvider><Shell brand={props.brand} me={props.me} perms={perms} demoEnv={props.demoEnv} /></StepUpProvider>
          </CfgCtx.Provider>
        </PermCtx.Provider>
      </ToastProvider>
    </I18nProvider>
  );
}
