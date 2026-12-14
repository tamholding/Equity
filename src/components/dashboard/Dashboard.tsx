"use client";
import { useCallback, useEffect, useState } from "react";
import { Globe, LogOut, RefreshCw } from "lucide-react";
import clsx from "clsx";
import { api } from "@/components/ui/api";
import { I18nProvider, switchLanguage, useI18n } from "@/components/ui/i18n";
import { Img, Spinner, StatusChip, ToastProvider } from "@/components/ui/kit";
import type { Brand } from "@/components/auth/AuthShell";
import { Locale } from "@/lib/i18n";
import { ACCOUNT_STATUS_LABELS, lbl } from "@/lib/labels";
import { Cards, PeriodSummary, Summary } from "./Cards";
import { Notifications } from "./Notifications";
import { PerfChart, Period, PeriodPicker, periodQuery } from "./PerfChart";
import { Acct, Method, Requests, Review } from "./Requests";
import { SecurityPanel } from "./SecurityPanel";
import { TxTable } from "./TxTable";

type User = { name: string; email: string; isDemo: boolean; totp: boolean };
type Account = Acct & { accountNumber: string; isDemo: boolean; label: string | null };
const TABS = ["overview", "history", "requests", "security"] as const;

export async function logout() {
  await api("/api/v1/auth/logout", { method: "POST" }).catch(() => {});
  window.location.assign("/login");
}

function Body({ brand, user, demoEnv }: { brand: Brand; user: User; demoEnv: boolean }) {
  const { t, locale, date } = useI18n();
  const [accounts, setAccounts] = useState<Account[] | null>(null);
  const [methods, setMethods] = useState<Method[]>([]);
  const [review, setReview] = useState<Review>({ depositReviewMinHours: 1, depositReviewMaxHours: 24, withdrawalReviewMinHours: 24, withdrawalReviewMaxHours: 72 });
  const [accId, setAccId] = useState("");
  const [period, setPeriod] = useState<Period>({ key: "30d" });
  const [summary, setSummary] = useState<Summary | null>(null);
  const [tab, setTab] = useState<(typeof TABS)[number]>("overview");
  const [pulse, setPulse] = useState(0);

  useEffect(() => {
    api<{ accounts: Account[]; methods: Method[]; review: Review }>("/api/v1/me/accounts").then((r) => {
      setAccounts(r.accounts); setMethods(r.methods); if (r.review) setReview(r.review);
      setAccId((cur) => cur || r.accounts.find((a) => a.status === "ACTIVE")?.id || r.accounts[0]?.id || "");
    }).catch(() => setAccounts([]));
  }, []);
  const loadSummary = useCallback(() => {
    if (!accId) return;
    api<Summary>(`/api/v1/me/accounts/${accId}/summary?${periodQuery(period)}`).then(setSummary).catch(() => setSummary(null));
  }, [accId, period]);
  useEffect(loadSummary, [loadSummary]);
  const refresh = () => { loadSummary(); setPulse((p) => p + 1); };
  const acc = accounts?.find((a) => a.id === accId);
  const name = locale === "ar" ? brand.siteNameAr : brand.siteNameEn;

  return (
    <div className="min-h-dvh bg-surface">
      {demoEnv && <div className="bg-[#fff4d6] py-1 text-center text-xs font-semibold text-[#6b4a00]">{t("demo.banner")}</div>}
      <header className="sticky top-0 z-40 bg-night text-white shadow-lg">
        <div className="container-x flex h-16 items-center gap-3">
          <a href="/" className="flex items-center gap-2">
            <Img src={brand.logoUrl || "/assets/brand/logo-mark.svg"} alt="" width={36} height={36} className="size-9 rounded-lg" />
            <span className="hidden font-extrabold sm:inline">{name}</span>
          </a>
          {accounts && accounts.length > 1 && (
            <select value={accId} onChange={(e) => setAccId(e.target.value)} aria-label={t("dash.account")}
              className="ms-2 rounded-lg border border-white/15 bg-white/5 px-2 py-1.5 text-sm text-white">
              {accounts.map((a) => <option key={a.id} value={a.id} className="text-ink">{a.accountNumber} · {a.currency}</option>)}
            </select>
          )}
          <div className="ms-auto flex items-center gap-1">
            <Notifications pulse={pulse} dark />
            <button type="button" onClick={() => switchLanguage(locale === "ar" ? "en" : "ar")} className="flex h-10 items-center gap-1 rounded-full px-3 text-sm font-bold hover:bg-white/10"><Globe size={16} />{t("lang.switch")}</button>
            <button type="button" onClick={logout} aria-label={t("common.logout")} className="grid size-10 place-items-center rounded-full hover:bg-white/10"><LogOut size={18} className="rtl:-scale-x-100" /></button>
          </div>
        </div>
        <nav className="container-x flex gap-1 overflow-x-auto" role="tablist">
          {TABS.map((k) => (
            <button key={k} role="tab" type="button" aria-selected={tab === k} onClick={() => setTab(k)}
              className={clsx("whitespace-nowrap border-b-2 px-3 py-2.5 text-sm font-bold transition", tab === k ? "border-brand text-brand" : "border-transparent text-white/70 hover:text-white")}>
              {{ overview: t("dash.account"), history: t("dash.history"), requests: t("dash.requests"), security: t("dash.security") }[k]}
            </button>
          ))}
        </nav>
      </header>

      <main className="container-x space-y-6 py-6">
        <section className="flex flex-wrap items-center justify-between gap-3">
          <div>
            <p className="text-sm text-muted">{t("dash.welcome")},</p>
            <h1 className="text-2xl font-extrabold">{user.name}</h1>
          </div>
          {acc && (
            <dl className="flex flex-wrap gap-x-6 gap-y-1 text-sm">
              <div><dt className="text-xs text-muted">{t("dash.accountNo")}</dt><dd className="font-mono font-bold" dir="ltr">{acc.accountNumber}</dd></div>
              <div><dt className="text-xs text-muted">{t("dash.accountCurrency")}</dt><dd className="font-bold">{acc.currency}</dd></div>
              <div><dt className="text-xs text-muted">{t("dash.accountStatus")}</dt><dd><StatusChip status={acc.status} label={lbl(ACCOUNT_STATUS_LABELS, acc.status, locale)} /></dd></div>
              {summary?.lastUpdate && <div><dt className="text-xs text-muted">{t("dash.lastUpdate")}</dt><dd className="font-bold">{date(summary.lastUpdate)}</dd></div>}
              {acc.isDemo && <div className="self-center"><span className="chip bg-amber-100 text-amber-800">{t("demo.badge")}</span></div>}
            </dl>
          )}
        </section>
        {acc?.isDemo && <p className="rounded-lg bg-amber-50 p-3 text-sm font-semibold text-amber-800">{t("dash.demoNotice")}</p>}
        {acc?.status === "PENDING" && <p className="rounded-lg bg-sky-50 p-3 text-sm text-sky-900">{t("dash.pendingAccount")}</p>}
        {acc?.status === "SUSPENDED" && <p className="rounded-lg bg-loss/10 p-3 text-sm text-loss">{t("dash.suspended")}</p>}
        {acc?.status === "RESTRICTED" && <p className="rounded-lg bg-loss/10 p-3 text-sm text-loss">{acc.restrictionReason || t("dash.restricted")}</p>}

        {accounts === null ? <div className="grid h-60 place-items-center"><Spinner /></div> : !acc ? (
          <p className="card p-8 text-center text-muted">{t("dash.noAccount")}</p>
        ) : (
          <>
            {tab === "overview" && (
              <>
                <div className="flex flex-wrap items-center justify-between gap-3">
                  <PeriodPicker value={period} onChange={setPeriod} />
                  <button type="button" onClick={refresh} className="btn-outline btn-sm text-ink" aria-label="refresh"><RefreshCw size={15} /></button>
                </div>
                {summary ? <Cards s={summary} /> : <div className="grid h-40 place-items-center"><Spinner /></div>}
                <section className="card p-5">
                  <h2 className="mb-3 text-lg font-extrabold">{t("dash.chart")}</h2>
                  <PerfChart accountId={acc.id} period={period} currency={acc.currency} />
                  {summary && <div className="mt-5 border-t border-black/5 pt-4"><p className="mb-2 text-xs font-bold uppercase text-muted">{t("dash.periodSummary")}</p><PeriodSummary s={summary} /></div>}
                </section>
                <section className="card p-5">
                  <h2 className="mb-4 text-lg font-extrabold">{t("dash.history")}</h2>
                  <TxTable base={`/api/v1/me/accounts/${acc.id}`} currency={acc.currency} refreshKey={pulse} />
                </section>
              </>
            )}
            {tab === "history" && <section className="card p-5"><TxTable base={`/api/v1/me/accounts/${acc.id}`} currency={acc.currency} refreshKey={pulse} /></section>}
            {tab === "requests" && <section className="card p-5"><Requests account={acc} review={review} methods={methods} onChanged={refresh} /></section>}
          </>
        )}
        {tab === "security" && <SecurityPanel />}
      </main>
    </div>
  );
}

export function Dashboard(props: { locale: Locale; tz: string; brand: Brand; demoEnv: boolean; user: User }) {
  return (
    <I18nProvider locale={props.locale} tz={props.tz}>
      <ToastProvider><Body {...props} /></ToastProvider>
    </I18nProvider>
  );
}
