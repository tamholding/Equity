"use client";
import { useState } from "react";
import { ArrowRight, Bell, KeyRound, Lock, Plus, Search, UserPlus } from "lucide-react";
import { api } from "@/components/ui/api";
import { useI18n } from "@/components/ui/i18n";
import { Empty, Modal, Spinner, StatusChip } from "@/components/ui/kit";
import { TxTable } from "@/components/dashboard/TxTable";
import { Cards, Summary } from "@/components/dashboard/Cards";
import { ACCOUNT_STATUS_LABELS, lbl, REQ_STATUS_LABELS } from "@/lib/labels";
import { Loading, PageHead, Pager, useAction, useLoad, usePerm } from "./AdminKit";
import { useCfg } from "./AdminApp";
import { RecordTx, TxActions } from "./Finance";

type Row = { id: string; fullName: string; email: string; status: string; isDemo: boolean; createdAt: string; profile: { phone: string | null; country: string | null; kycStatus: string } | null; accounts: { id: string; accountNumber: string; currency: string; status: string }[] };

export function Clients() {
  const { t, locale, date } = useI18n();
  const can = usePerm();
  const [q, setQ] = useState("");
  const [query, setQuery] = useState("");
  const [demo, setDemo] = useState("0");
  const [page, setPage] = useState(1);
  const [create, setCreate] = useState(false);
  const url = `/api/v1/admin/clients?page=${page}&demo=${demo}${query ? `&q=${encodeURIComponent(query)}` : ""}`;
  const { data } = useLoad<{ total: number; pageSize: number; items: Row[] }>(url, [url]);
  return (
    <div>
      <PageHead title={t("adm.clients")}>{can("clients.create") && <button type="button" className="btn-primary btn-sm" onClick={() => setCreate(true)}><UserPlus size={16} />{t("adm.newClient")}</button>}</PageHead>
      <form className="mb-4 flex flex-wrap gap-2" onSubmit={(e) => { e.preventDefault(); setPage(1); setQuery(q); }}>
        <label className="relative min-w-60 flex-1"><Search size={16} className="absolute inset-y-0 start-3 my-auto text-muted" />
          <input value={q} onChange={(e) => setQ(e.target.value)} className="input ps-9" placeholder={`${t("common.name")} / ${t("common.email")} / ${t("dash.accountNo")}`} aria-label={t("common.search")} /></label>
        <select value={demo} onChange={(e) => { setDemo(e.target.value); setPage(1); }} className="input w-auto" aria-label="demo">
          <option value="0">{t("common.all")} − {t("demo.badge")}</option><option value="1">{t("adm.includeDemo")}</option><option value="only">{t("demo.badge")}</option>
        </select>
      </form>
      {!data ? <Loading /> : data.items.length === 0 ? <Empty text={t("common.none")} /> : (
        <div className="overflow-x-auto rounded-[var(--radius)] border border-black/8 bg-white">
          <table className="table-x">
            <thead><tr><th>{t("adm.client")}</th><th>{t("common.phone")}</th><th>{t("adm.accounts")}</th><th>{t("adm.kycStatus")}</th><th>{t("adm.userStatus")}</th><th>{t("dash.opened")}</th><th /></tr></thead>
            <tbody>{data.items.map((u) => (
              <tr key={u.id} className="hover:bg-surface">
                <td><a href={`#client/${u.id}`} className="font-bold hover:text-brand-deep">{u.fullName}</a>{u.isDemo && <span className="chip ms-2 bg-amber-100 text-amber-800">{t("demo.badge")}</span>}<span className="block text-xs text-muted">{u.email}</span></td>
                <td dir="ltr" className="text-start text-xs">{u.profile?.phone ?? "—"}</td>
                <td className="text-xs">{u.accounts.map((a) => <span key={a.id} className="me-2 inline-flex items-center gap-1"><span dir="ltr" className="font-mono">{a.accountNumber}</span><StatusChip status={a.status} label={lbl(ACCOUNT_STATUS_LABELS, a.status, locale)} /></span>)}</td>
                <td className="text-xs">{u.profile?.kycStatus ?? "—"}</td>
                <td><StatusChip status={u.status} label={lbl(ACCOUNT_STATUS_LABELS, u.status, locale)} /></td>
                <td className="text-xs">{date(u.createdAt, false)}</td>
                <td><a href={`#client/${u.id}`} aria-label={t("common.details")}><ArrowRight size={16} className="rtl:-scale-x-100" /></a></td>
              </tr>
            ))}</tbody>
          </table>
        </div>
      )}
      {data && <Pager page={page} total={data.total} size={data.pageSize} onPage={setPage} />}
      {create && <CreateClient onClose={() => setCreate(false)} />}
    </div>
  );
}

function CreateClient({ onClose }: { onClose: () => void }) {
  const { t } = useI18n();
  const cfg = useCfg();
  const { busy, run } = useAction();
  return (
    <Modal open onClose={onClose} title={t("adm.newClient")} wide labelClose={t("common.close")}>
      <form className="grid gap-4 sm:grid-cols-2" onSubmit={(e) => {
        e.preventDefault();
        const f = Object.fromEntries(new FormData(e.currentTarget)) as Record<string, string>;
        run(async () => {
          const r = await api<{ id: string }>("/api/v1/admin/clients", { body: { ...f, activate: f.activate === "on" } });
          onClose(); window.location.hash = `client/${r.id}`;
        });
      }}>
        <label><span className="label">{t("common.name")}</span><input name="fullName" required minLength={2} maxLength={120} className="input" /></label>
        <label><span className="label">{t("common.email")}</span><input name="email" type="email" required className="input" dir="ltr" /></label>
        <label><span className="label">{t("common.phone")}</span><input name="phone" maxLength={40} className="input" dir="ltr" /></label>
        <label><span className="label">{t("auth.country")}</span><input name="country" maxLength={60} className="input" /></label>
        <label><span className="label">{t("dash.city")}</span><input name="city" maxLength={80} className="input" /></label>
        <label><span className="label">{t("dash.nationality")}</span><input name="nationality" maxLength={60} className="input" /></label>
        <label className="sm:col-span-2"><span className="label">{t("dash.address")}</span><input name="address" maxLength={240} className="input" /></label>
        <label><span className="label">{t("dash.accountCurrency")}</span><select name="currency" defaultValue={cfg.defaultCurrency} className="input">{cfg.currencies.map((c) => <option key={c}>{c}</option>)}</select></label>
        <label><span className="label">{t("dash.accountNo")}</span><input name="accountNumber" maxLength={24} className="input font-mono" dir="ltr" placeholder={t("adm.accountNoAuto")} /></label>
        <label className="sm:col-span-2"><span className="label">{t("adm.notes")}</span><textarea name="notes" rows={2} maxLength={2000} className="input" /></label>
        <label className="flex items-center gap-2 text-sm font-semibold"><input type="checkbox" name="activate" defaultChecked className="size-4" />{t("adm.activate")}</label>
        <p className="text-xs text-muted sm:col-span-2">{t("adm.sendReset")} ✓</p>
        <button disabled={busy} className="btn-primary sm:col-span-2">{busy && <Spinner />}{t("common.save")}</button>
      </form>
    </Modal>
  );
}

type Acc = {
  id: string; accountNumber: string; currency: string; status: string; isDemo: boolean; balance: string; hold: string; label: string | null;
  depositEnabled: boolean; withdrawalEnabled: boolean; securityReviewRequired: boolean; securityReviewDoneAt: string | null;
  restrictionReason: string | null; restrictedAt: string | null; restrictionUntil: string | null;
};
type Detail = {
  user: { id: string; email: string; fullName: string; status: string; isDemo: boolean; createdAt: string; emailVerifiedAt: string | null; totpEnabledAt: string | null; lockedUntil: string | null; marketingOptIn: boolean };
  profile: { phone: string | null; country: string | null; city: string | null; address: string | null; nationality: string | null; kycStatus: string; adminNotes: string | null } | null;
  accounts: Acc[];
  requests: { id: string; kind: string; reference: string; amount: string; currency: string; status: string; createdAt: string }[];
  logins: { id: string; type: string; ip: string | null; createdAt: string }[];
  emailOtp: {
    email: string; emailVerifiedAt: string | null; marketingOptIn: boolean; smtpConfigured: boolean; lastSendFailure: string | null;
    challenges: { id: string; purpose: string; createdAt: string; sendCount: number; attempts: number; maxAttempts: number; consumedAt: string | null; canceledAt: string | null; expiresAt: string }[];
  };
};

export function ClientDetail({ id }: { id: string }) {
  const { t, locale, money, date } = useI18n();
  const can = usePerm();
  const cfg = useCfg();
  const { busy, run } = useAction();
  const { data, reload } = useLoad<Detail>(`/api/v1/admin/clients/${id}`, [id]);
  const [accId, setAccId] = useState("");
  const [record, setRecord] = useState(false);
  const [notifyOpen, setNotifyOpen] = useState(false);
  const [pulse, setPulse] = useState(0);
  const { data: summary } = useLoad<Summary>(data && (accId || data.accounts[0]?.id) ? `/api/v1/admin/accounts/${accId || data.accounts[0].id}/summary?period=30d` : null, [accId, data, pulse]);
  if (!data) return <Loading />;
  const acc = data.accounts.find((a) => a.id === accId) ?? data.accounts[0];
  const refresh = () => { reload(); setPulse((p) => p + 1); };
  const post = (body: object, ok?: string) => run(async () => { await api(`/api/v1/admin/clients/${id}`, { body }); refresh(); }, ok);
  const p = data.profile;
  return (
    <div className="space-y-6">
      <PageHead title={data.user.fullName} sub={data.user.email}>
        {data.user.isDemo && <span className="chip bg-amber-100 text-amber-800">{t("demo.badge")}</span>}
        {can("clients.notify") && <button type="button" className="btn-outline btn-sm text-ink" onClick={() => setNotifyOpen(true)}><Bell size={15} />{t("adm.notify")}</button>}
        {can("clients.reset_password") && <button type="button" disabled={busy} className="btn-outline btn-sm text-ink" onClick={() => post({ action: "reset_password" }, t("common.sent"))}><KeyRound size={15} />{t("adm.sendReset")}</button>}
        {data.user.lockedUntil && can("clients.status") && <button type="button" className="btn-outline btn-sm text-ink" onClick={() => post({ action: "unlock" })}><Lock size={15} />Unlock</button>}
      </PageHead>

      <div className="grid gap-6 xl:grid-cols-[1fr_1.2fr]">
        <section className="card p-5">
          <h2 className="mb-4 font-extrabold">{t("adm.clientDetails")}</h2>
          <form className="grid gap-3 sm:grid-cols-2" onSubmit={(e) => {
            e.preventDefault();
            const f = Object.fromEntries(new FormData(e.currentTarget)) as Record<string, string>;
            const status = f.status !== data.user.status ? f.status : undefined;
            const reason = status ? window.prompt(t("adm.reasonRequired")) ?? "" : undefined;
            if (status && !reason) return;
            run(async () => { await api(`/api/v1/admin/clients/${id}`, { method: "PATCH", body: { ...f, status, reason } }); refresh(); });
          }}>
            <label><span className="label">{t("common.name")}</span><input name="fullName" defaultValue={data.user.fullName} className="input" /></label>
            <label><span className="label">{t("common.email")}</span><input name="email" type="email" defaultValue={data.user.email} className="input" dir="ltr" /></label>
            <label><span className="label">{t("common.phone")}</span><input name="phone" defaultValue={p?.phone ?? ""} className="input" dir="ltr" /></label>
            <label><span className="label">{t("auth.country")}</span><input name="country" defaultValue={p?.country ?? ""} className="input" /></label>
            <label><span className="label">{t("dash.city")}</span><input name="city" defaultValue={p?.city ?? ""} className="input" /></label>
            <label><span className="label">{t("dash.nationality")}</span><input name="nationality" defaultValue={p?.nationality ?? ""} className="input" /></label>
            <label className="sm:col-span-2"><span className="label">{t("dash.address")}</span><input name="address" defaultValue={p?.address ?? ""} className="input" /></label>
            <label><span className="label">{t("adm.kycStatus")}</span><select name="kycStatus" defaultValue={p?.kycStatus ?? "NOT_STARTED"} className="input">{["NOT_STARTED", "PENDING", "VERIFIED", "REJECTED"].map((k) => <option key={k}>{k}</option>)}</select></label>
            <label><span className="label">{t("adm.userStatus")}</span><select name="status" defaultValue={data.user.status} disabled={!can("clients.status")} className="input"><option value="ACTIVE">{lbl(ACCOUNT_STATUS_LABELS, "ACTIVE", locale)}</option><option value="SUSPENDED">{lbl(ACCOUNT_STATUS_LABELS, "SUSPENDED", locale)}</option></select></label>
            <label className="sm:col-span-2"><span className="label">{t("adm.notes")}</span><textarea name="adminNotes" defaultValue={p?.adminNotes ?? ""} rows={2} className="input" /></label>
            <p className="text-xs text-muted sm:col-span-2">{t("dash.opened")}: {date(data.user.createdAt)} · e-mail {data.user.emailVerifiedAt ? "✓" : "✗"} · 2FA {data.user.totpEnabledAt ? "✓" : "✗"}</p>
            {can("clients.update") && <button disabled={busy} className="btn-dark btn-sm sm:col-span-2 sm:justify-self-start">{t("common.save")}</button>}
          </form>
        </section>

        <section className="card p-5">
          <div className="mb-4 flex flex-wrap items-center justify-between gap-2">
            <h2 className="font-extrabold">{t("adm.accounts")}</h2>
            {can("accounts.create") && <button type="button" className="btn-outline btn-sm text-ink" onClick={() => {
              const currency = window.prompt(`${t("dash.accountCurrency")} (${cfg.currencies.join(", ")})`, cfg.defaultCurrency);
              if (currency) post({ action: "add_account", currency: currency.toUpperCase().trim() });
            }}><Plus size={15} />{t("adm.newAccount")}</button>}
          </div>
          <ul className="space-y-2">
            {data.accounts.map((a) => (
              <li key={a.id} className={`rounded-xl border p-3 ${a.id === acc?.id ? "border-brand-deep bg-brand/5" : "border-black/10"}`}>
                <button type="button" onClick={() => setAccId(a.id)} className="flex w-full flex-wrap items-center gap-3 text-start">
                  <span className="font-mono font-bold" dir="ltr">{a.accountNumber}</span>
                  <StatusChip status={a.status} label={lbl(ACCOUNT_STATUS_LABELS, a.status, locale)} />
                  <span className="num ms-auto font-extrabold">{money(a.balance, a.currency)}</span>
                </button>
                {a.id === acc?.id && can("clients.status") && a.status !== "CLOSED" && (
                  <div className="mt-3 flex flex-wrap gap-2">
                    {(["ACTIVE", "SUSPENDED", "CLOSED"] as const).filter((s) => s !== a.status).map((s) => (
                      <button key={s} type="button" disabled={busy} className="btn-outline btn-sm text-ink" onClick={() => {
                        const reason = window.prompt(t("adm.reasonRequired"));
                        if (reason && reason.trim().length >= 3) run(async () => { await api(`/api/v1/admin/accounts/${a.id}`, { method: "PATCH", body: { status: s, reason } }); refresh(); });
                      }}>{s === "ACTIVE" ? t("adm.activate") : s === "SUSPENDED" ? t("adm.suspend") : t("adm.close")}</button>
                    ))}
                  </div>
                )}
                {a.id === acc?.id && a.status !== "CLOSED" && <FinancialControls a={a} post={post} busy={busy} />}
              </li>
            ))}
          </ul>
          {data.requests.length > 0 && (
            <div className="mt-5">
              <p className="mb-2 text-xs font-bold uppercase text-muted">{t("adm.requests")}</p>
              <ul className="space-y-1 text-sm">{data.requests.slice(0, 6).map((r) => (
                <li key={r.id} className="flex items-center justify-between gap-2"><a className="link" href="#requests">{r.kind === "deposit" ? t("dash.deposit") : t("dash.withdraw")} · <span className="num">{money(r.amount, r.currency)}</span></a><StatusChip status={r.status} label={lbl(REQ_STATUS_LABELS, r.status, locale)} /></li>
              ))}</ul>
            </div>
          )}
        </section>
      </div>

      {acc && (
        <>
          {summary && <Cards s={summary} />}
          <section className="card p-5">
            <div className="mb-4 flex flex-wrap items-center justify-between gap-2">
              <h2 className="font-extrabold">{t("dash.history")} · <span dir="ltr" className="font-mono">{acc.accountNumber}</span></h2>
              {can("transactions.create") && acc.status !== "CLOSED" && <button type="button" className="btn-primary btn-sm" onClick={() => setRecord(true)}><Plus size={15} />{t("adm.recordTx")}</button>}
            </div>
            <TxTable base={`/api/v1/admin/accounts/${acc.id}`} currency={acc.currency} refreshKey={pulse}
              actions={(tx, close) => <TxActions tx={tx} account={acc} onDone={refresh} close={close} />} />
          </section>
          {record && <RecordTx open onClose={() => setRecord(false)} account={acc} onDone={refresh} />}
        </>
      )}

      <EmailOtp d={data.emailOtp} post={post} busy={busy} canUpdate={can("clients.update")} />

      <section className="card p-5">
        <h2 className="mb-3 font-extrabold">{t("dash.loginHistory")}</h2>
        <ul className="grid gap-1 text-xs sm:grid-cols-2">{data.logins.map((l) => <li key={l.id} className="flex justify-between gap-2 rounded px-2 py-1 odd:bg-surface"><span className="font-bold">{l.type}</span><span className="text-muted" dir="ltr">{l.ip} · {date(l.createdAt)}</span></li>)}</ul>
      </section>

      <Modal open={notifyOpen} onClose={() => setNotifyOpen(false)} title={t("adm.notify")} labelClose={t("common.close")}>
        <form className="space-y-3" onSubmit={(e) => {
          e.preventDefault();
          const f = Object.fromEntries(new FormData(e.currentTarget)) as Record<string, string>;
          post({ action: "notify", ...f }, t("common.sent"));
          setNotifyOpen(false);
        }}>
          <input name="titleAr" required maxLength={160} placeholder={`${t("common.subject")} (${t("adm.arabic")})`} className="input" dir="rtl" />
          <textarea name="bodyAr" required maxLength={2000} rows={3} placeholder={`${t("common.message")} (${t("adm.arabic")})`} className="input" dir="rtl" />
          <input name="titleEn" required maxLength={160} placeholder={`${t("common.subject")} (${t("adm.english")})`} className="input" dir="ltr" />
          <textarea name="bodyEn" required maxLength={2000} rows={3} placeholder={`${t("common.message")} (${t("adm.english")})`} className="input" dir="ltr" />
          <button className="btn-primary w-full">{t("common.submit")}</button>
        </form>
      </Modal>
    </div>
  );
}

function FinancialControls({ a, post, busy }: { a: Acc; post: (body: object, ok?: string) => void; busy: boolean }) {
  const { t, date } = useI18n();
  const can = usePerm();
  const restricted = a.status === "RESTRICTED";
  const reviewOn = a.securityReviewRequired && !a.securityReviewDoneAt;
  return (
    <div className="mt-3 rounded-xl border border-black/10 bg-surface p-3">
      <p className="mb-2 text-xs font-bold uppercase text-muted">{t("adm.financialControls")}</p>
      {can("clients.update") && (
        <div className="flex flex-wrap items-center gap-x-4 gap-y-2 text-sm">
          <span className="flex items-center gap-2">{t("adm.allowDeposit")}:
            <button type="button" disabled={busy} className={a.depositEnabled ? "chip bg-profit/15 text-profit" : "chip bg-black/5 text-muted"}
              onClick={() => post({ action: "set_account_flags", accountId: a.id, depositEnabled: !a.depositEnabled })}>{a.depositEnabled ? t("adm.on") : t("adm.off")}</button></span>
          <span className="flex items-center gap-2">{t("adm.allowWithdrawal")}:
            <button type="button" disabled={busy} className={a.withdrawalEnabled ? "chip bg-profit/15 text-profit" : "chip bg-black/5 text-muted"}
              onClick={() => post({ action: "set_account_flags", accountId: a.id, withdrawalEnabled: !a.withdrawalEnabled })}>{a.withdrawalEnabled ? t("adm.on") : t("adm.off")}</button></span>
        </div>
      )}
      {can("clients.update") && (
        <div className="mt-3 flex flex-wrap items-center gap-2 border-t border-black/5 pt-3 text-sm">
          <span className="text-muted">{t("adm.securityReview")}:</span>
          <span className="font-bold">{reviewOn ? t("adm.reviewRequired") : t("adm.reviewNone")}</span>
          {!a.securityReviewRequired
            ? <button type="button" disabled={busy} className="btn-outline btn-sm text-ink" onClick={() => post({ action: "set_security_review", accountId: a.id, required: true })}>{t("adm.markReviewRequired")}</button>
            : <>
                <button type="button" disabled={busy} className="btn-outline btn-sm text-ink" onClick={() => post({ action: "set_security_review", accountId: a.id, completed: true, required: false })}>{t("adm.markReviewed")}</button>
                <button type="button" disabled={busy} className="btn-outline btn-sm text-ink" onClick={() => post({ action: "set_security_review", accountId: a.id, required: false })}>{t("adm.clearReview")}</button>
              </>}
        </div>
      )}
      {can("clients.status") && (
        <div className="mt-3 flex flex-wrap items-center gap-2 border-t border-black/5 pt-3 text-sm">
          {restricted ? <>
            <span className="chip bg-loss/10 text-loss">{t("adm.restricted")}</span>
            {a.restrictionReason && <span className="text-muted">{a.restrictionReason}</span>}
            {a.restrictionUntil && <span className="text-xs text-muted">{t("adm.restrictedUntil")}: {date(a.restrictionUntil, false)}</span>}
            <button type="button" disabled={busy} className="btn-outline btn-sm text-ink" onClick={() => post({ action: "lift_restriction", accountId: a.id })}>{t("adm.liftRestriction")}</button>
          </> : (
            <button type="button" disabled={busy} className="btn-outline btn-sm text-loss" onClick={() => {
              const reason = window.prompt(t("adm.restrictReason"));
              if (!reason || reason.trim().length < 3) return;
              const d = window.prompt(t("adm.restrictDays"));
              const untilDays = d && /^\d+$/.test(d.trim()) ? Number(d.trim()) : undefined;
              post({ action: "restrict_account", accountId: a.id, reason: reason.trim(), ...(untilDays ? { untilDays } : {}) });
            }}>{t("adm.restrict")}</button>
          )}
        </div>
      )}
    </div>
  );
}

function EmailOtp({ d, post, busy, canUpdate }: { d: Detail["emailOtp"]; post: (body: object, ok?: string) => void; busy: boolean; canUpdate: boolean }) {
  const { t, date } = useI18n();
  return (
    <section className="card p-5">
      <h2 className="mb-4 font-extrabold">{t("adm.emailOtp")}</h2>
      <dl className="grid gap-x-6 gap-y-2 text-sm sm:grid-cols-2">
        <div className="flex justify-between gap-2"><dt className="text-muted">{t("adm.registeredEmail")}</dt><dd dir="ltr" className="font-bold">{d.email}</dd></div>
        <div className="flex justify-between gap-2"><dt className="text-muted">{t("adm.emailVerified")}</dt><dd className="font-bold">{d.emailVerifiedAt ? "✓" : "✗"}</dd></div>
        <div className="flex justify-between gap-2"><dt className="text-muted">{t("adm.smtp")}</dt><dd className={d.smtpConfigured ? "font-bold text-profit" : "font-bold text-loss"}>{d.smtpConfigured ? t("adm.configured") : t("adm.notConfigured")}</dd></div>
        <div className="flex items-center justify-between gap-2"><dt className="text-muted">{t("adm.marketing")}</dt>
          <dd><button type="button" disabled={busy || !canUpdate} className={d.marketingOptIn ? "chip bg-profit/15 text-profit" : "chip bg-black/5 text-muted"}
            onClick={() => post({ action: "set_marketing", enabled: !d.marketingOptIn })}>{d.marketingOptIn ? t("adm.on") : t("adm.off")}</button></dd></div>
        {d.lastSendFailure && <div className="flex justify-between gap-2 text-loss sm:col-span-2"><dt>{t("adm.lastSendFail")}</dt><dd>{date(d.lastSendFailure)}</dd></div>}
      </dl>
      <div className="mt-4">
        <p className="mb-2 text-xs font-bold uppercase text-muted">{t("adm.otpHistory")}</p>
        {d.challenges.length === 0 ? <p className="text-sm text-muted">{t("adm.none")}</p> : (
          <ul className="space-y-1 text-xs">
            {d.challenges.map((c) => (
              <li key={c.id} className="flex flex-wrap items-center gap-x-3 gap-y-1 rounded px-2 py-1 odd:bg-surface">
                <span className="font-bold">{c.purpose === "DEPOSIT" ? t("dash.deposit") : t("dash.withdraw")}</span>
                <span className="text-muted">{date(c.createdAt)}</span>
                <span className="text-muted">{c.sendCount} {t("adm.otpSends")} · {c.attempts}/{c.maxAttempts} {t("adm.otpAttempts")}</span>
                <span className={c.consumedAt ? "chip bg-profit/15 text-profit" : "chip bg-black/5 text-muted"}>{c.consumedAt ? t("adm.otpVerified") : t("adm.otpPending")}</span>
              </li>
            ))}
          </ul>
        )}
        <p className="mt-2 text-xs text-muted">{t("adm.otpNote")}</p>
      </div>
    </section>
  );
}
