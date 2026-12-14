"use client";
import { useState } from "react";
import { Bar, BarChart, CartesianGrid, Legend, ResponsiveContainer, Tooltip, XAxis, YAxis } from "recharts";
import clsx from "clsx";
import { useI18n } from "@/components/ui/i18n";
import { StatusChip } from "@/components/ui/kit";
import { lbl, TX_LABELS, TX_STATUS_LABELS } from "@/lib/labels";
import { Loading, PageHead, useLoad } from "./AdminKit";

type O = {
  clients: number; active: number; suspended: number; pendingRequests: number; pendingTx: number;
  perCurrency: { currency: string; balances: string; deposits: string; withdrawals: string; profit: string; loss: string }[];
  monthly: { m: string; currency: string; deposits: string; withdrawals: string }[];
  recent: { id: string; reference: string; type: string; direction: string; amount: string; currency: string; status: string; occurredAt: string; account: { accountNumber: string; user: { fullName: string } } }[];
  newClients: { id: string; fullName: string; email: string; createdAt: string; isDemo: boolean }[];
};

export function Overview() {
  const { t, money, date, locale } = useI18n();
  const [demo, setDemo] = useState(false);
  const { data } = useLoad<O>(`/api/v1/admin/overview${demo ? "?demo=1" : ""}`, [demo]);
  const [cur, setCur] = useState("");
  if (!data) return <Loading />;
  const c = data.perCurrency.find((x) => x.currency === cur) ?? data.perCurrency[0];
  const monthly = data.monthly.filter((m) => m.currency === c?.currency).map((m) => ({ m: m.m, deposits: Number(m.deposits), withdrawals: Number(m.withdrawals) }));
  const kpi = (l: string, v: string | number, tone = "", href?: string) => (
    <a href={href} className={clsx("card block p-4", href && "hover:ring-2 hover:ring-brand")}>
      <p className="text-xs font-bold uppercase tracking-wide text-muted">{l}</p>
      <p className={clsx("num mt-2 text-xl font-extrabold", tone)}>{v}</p>
    </a>
  );
  return (
    <div>
      <PageHead title={t("adm.overview")}>
        <label className="flex items-center gap-2 text-sm font-semibold"><input type="checkbox" checked={demo} onChange={(e) => setDemo(e.target.checked)} className="size-4" />{t("adm.includeDemo")}</label>
        {data.perCurrency.length > 1 && (
          <select value={c?.currency} onChange={(e) => setCur(e.target.value)} className="input w-auto" aria-label={t("common.currency")}>
            {data.perCurrency.map((x) => <option key={x.currency}>{x.currency}</option>)}
          </select>
        )}
      </PageHead>
      <div className="grid grid-cols-2 gap-3 md:grid-cols-3 xl:grid-cols-5">
        {kpi(t("adm.kpi.clients"), data.clients, "", "#clients")}
        {kpi(t("adm.kpi.active"), data.active, "text-profit")}
        {kpi(t("adm.kpi.suspended"), data.suspended, data.suspended ? "text-loss" : "")}
        {kpi(t("adm.kpi.pending"), data.pendingRequests, data.pendingRequests ? "text-amber-600" : "", "#requests")}
        {kpi(t("adm.kpi.pendingTx"), data.pendingTx, data.pendingTx ? "text-amber-600" : "", "#approvals")}
        {c && <>
          {kpi(`${t("adm.kpi.balances")} (${c.currency})`, money(c.balances, c.currency))}
          {kpi(t("adm.kpi.deposits"), money(c.deposits, c.currency))}
          {kpi(t("adm.kpi.withdrawals"), money(c.withdrawals, c.currency))}
          {kpi(t("adm.kpi.profit"), money(c.profit, c.currency), "text-profit")}
          {kpi(t("adm.kpi.loss"), money(c.loss, c.currency), "text-loss")}
        </>}
      </div>
      <p className="mt-2 text-xs text-muted">{t("adm.perCurrency")}</p>
      <div className="mt-6 grid gap-6 xl:grid-cols-[1.4fr_1fr]">
        <section className="card p-5">
          <h2 className="mb-3 font-extrabold">{t("adm.monthly")} {c ? `· ${c.currency}` : ""}</h2>
          <div className="h-64" dir="ltr">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={monthly}>
                <CartesianGrid stroke="#e6ebeb" vertical={false} />
                <XAxis dataKey="m" tick={{ fontSize: 11 }} tickLine={false} axisLine={false} />
                <YAxis tick={{ fontSize: 11 }} tickLine={false} axisLine={false} width={60} />
                <Tooltip formatter={(v) => money(Number(v), c?.currency ?? "USD")} />
                <Legend wrapperStyle={{ fontSize: 12 }} />
                <Bar dataKey="deposits" name={t("adm.kpi.deposits")} fill="#006b67" radius={[3, 3, 0, 0]} />
                <Bar dataKey="withdrawals" name={t("adm.kpi.withdrawals")} fill="#c98a55" radius={[3, 3, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </section>
        <section className="card p-5">
          <h2 className="mb-3 font-extrabold">{t("adm.newClients")}</h2>
          <ul className="divide-y divide-black/5">
            {data.newClients.map((u) => (
              <li key={u.id}><a href={`#client/${u.id}`} className="flex items-center justify-between gap-2 py-2.5 hover:text-brand-deep">
                <span className="min-w-0"><span className="block truncate font-bold">{u.fullName}{u.isDemo && <span className="chip ms-2 bg-amber-100 text-amber-800">{t("demo.badge")}</span>}</span><span className="block truncate text-xs text-muted">{u.email}</span></span>
                <span className="shrink-0 text-xs text-muted">{date(u.createdAt, false)}</span></a></li>
            ))}
          </ul>
        </section>
      </div>
      <section className="card mt-6 p-5">
        <h2 className="mb-3 font-extrabold">{t("adm.recentTx")}</h2>
        <div className="overflow-x-auto">
          <table className="table-x">
            <thead><tr><th>{t("common.date")}</th><th>{t("common.reference")}</th><th>{t("adm.client")}</th><th>{t("common.type")}</th><th className="text-end">{t("common.amount")}</th><th>{t("common.status")}</th></tr></thead>
            <tbody>{data.recent.map((r) => (
              <tr key={r.id}><td className="text-xs">{date(r.occurredAt)}</td><td className="font-mono text-xs" dir="ltr">{r.reference}</td>
                <td>{r.account.user.fullName} <span className="text-xs text-muted" dir="ltr">{r.account.accountNumber}</span></td><td>{lbl(TX_LABELS, r.type, locale)}</td>
                <td className={clsx("num text-end font-bold", r.direction === "CREDIT" ? "text-profit" : "text-loss")}>{r.direction === "CREDIT" ? "+" : "−"}{money(r.amount, r.currency)}</td>
                <td><StatusChip status={r.status} label={lbl(TX_STATUS_LABELS, r.status, locale)} /></td></tr>
            ))}</tbody>
          </table>
        </div>
      </section>
    </div>
  );
}
