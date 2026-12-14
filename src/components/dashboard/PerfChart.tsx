"use client";
import { useEffect, useState } from "react";
import { Area, Bar, CartesianGrid, ComposedChart, Legend, ResponsiveContainer, Tooltip, XAxis, YAxis } from "recharts";
import clsx from "clsx";
import { api } from "@/components/ui/api";
import { useI18n } from "@/components/ui/i18n";
import { Spinner } from "@/components/ui/kit";
import type { TKey } from "@/lib/i18n";

export const PERIODS = ["today", "yesterday", "7d", "30d", "this_month", "last_month", "3m", "this_year", "all", "custom"] as const;
export type Period = { key: (typeof PERIODS)[number]; from?: string; to?: string };
export const periodQuery = (p: Period) => `period=${p.key}${p.key === "custom" ? `&from=${p.from}&to=${p.to}` : ""}`;

type Point = { label: string; balance: string; profit: string; loss: string; deposits: string; withdrawals: string; net: string };
const SERIES = [
  { k: "profit", c: "#198754", l: "dash.series.profit" },
  { k: "loss", c: "#dc3545", l: "dash.series.loss" },
  { k: "deposits", c: "#0950b8", l: "dash.series.deposits" },
  { k: "withdrawals", c: "#c98a55", l: "dash.series.withdrawals" },
] as const;

export function PeriodPicker({ value, onChange }: { value: Period; onChange: (p: Period) => void }) {
  const { t } = useI18n();
  const [from, setFrom] = useState(value.from ?? "");
  const [to, setTo] = useState(value.to ?? "");
  return (
    <div className="flex flex-wrap items-center gap-1.5">
      {PERIODS.filter((p) => p !== "custom").map((p) => (
        <button key={p} type="button" onClick={() => onChange({ key: p })} aria-pressed={value.key === p}
          className={clsx("rounded-full px-3 py-1.5 text-xs font-bold transition", value.key === p ? "bg-night text-brand" : "bg-white text-ink ring-1 ring-black/10 hover:ring-brand-deep")}>
          {t(`period.${p}` as TKey)}
        </button>
      ))}
      <span className="flex items-center gap-1 rounded-full bg-white px-2 py-1 ring-1 ring-black/10">
        <span className="px-1 text-xs font-bold">{t("period.custom")}</span>
        <input type="date" value={from} onChange={(e) => setFrom(e.target.value)} aria-label={t("common.from")} className="rounded border-0 bg-transparent text-xs" />
        <input type="date" value={to} onChange={(e) => setTo(e.target.value)} aria-label={t("common.to")} className="rounded border-0 bg-transparent text-xs" />
        <button type="button" disabled={!from || !to} onClick={() => onChange({ key: "custom", from, to })}
          className={clsx("rounded-full px-2.5 py-1 text-xs font-bold", value.key === "custom" ? "bg-night text-brand" : "bg-brand text-brand-ink disabled:opacity-40")}>{t("period.apply")}</button>
      </span>
    </div>
  );
}

export function PerfChart({ accountId, period, currency }: { accountId: string; period: Period; currency: string }) {
  const { t, money, locale } = useI18n();
  const [data, setData] = useState<Point[] | null>(null);
  const [mode, setMode] = useState<"balance" | "flows">("balance");
  useEffect(() => {
    setData(null);
    api<{ points: Point[] }>(`/api/v1/me/accounts/${accountId}/series?${periodQuery(period)}`).then((r) => setData(r.points)).catch(() => setData([]));
  }, [accountId, period]);
  const rows = (data ?? []).map((p) => Object.fromEntries(Object.entries(p).map(([k, v]) => [k, k === "label" ? v : Number(v)])));
  const nf = new Intl.NumberFormat(locale === "ar" ? "ar-EG-u-nu-latn" : "en-US", { notation: "compact", maximumFractionDigits: 1 });
  return (
    <div>
      <div className="mb-3 flex gap-1" role="tablist">
        {(["balance", "flows"] as const).map((m) => (
          <button key={m} role="tab" type="button" aria-selected={mode === m} onClick={() => setMode(m)}
            className={clsx("rounded-lg px-3 py-1.5 text-xs font-bold", mode === m ? "bg-brand/20 text-brand-deep" : "text-muted hover:bg-black/5")}>
            {m === "balance" ? t("dash.series.balance") : `${t("dash.series.profit")} / ${t("dash.series.loss")}`}
          </button>
        ))}
      </div>
      <div className="h-72 w-full" dir="ltr">
        {data === null ? <div className="grid h-full place-items-center"><Spinner /></div> : (
          <ResponsiveContainer width="100%" height="100%">
            <ComposedChart data={rows} margin={{ top: 8, right: 8, left: 0, bottom: 0 }}>
              <defs>
                <linearGradient id="balFill" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stopColor="#006b67" stopOpacity={0.28} /><stop offset="100%" stopColor="#006b67" stopOpacity={0} /></linearGradient>
              </defs>
              <CartesianGrid stroke="#e6ebeb" vertical={false} />
              <XAxis dataKey="label" tick={{ fontSize: 11, fill: "#667085" }} tickLine={false} axisLine={false} minTickGap={24} />
              <YAxis tick={{ fontSize: 11, fill: "#667085" }} tickLine={false} axisLine={false} width={56} tickFormatter={(v: number) => nf.format(v)} domain={["auto", "auto"]} />
              <Tooltip formatter={(v, name) => [money(Number(v), currency), String(name)]} contentStyle={{ borderRadius: 12, border: "1px solid #e6ebeb", fontSize: 12 }} />
              <Legend wrapperStyle={{ fontSize: 12 }} />
              {mode === "balance" ? (
                <Area type="monotone" dataKey="balance" name={t("dash.series.balance")} stroke="#006b67" strokeWidth={2.2} fill="url(#balFill)" dot={false} activeDot={{ r: 4 }} />
              ) : SERIES.map((s) => <Bar key={s.k} dataKey={s.k} name={t(s.l)} fill={s.c} radius={[3, 3, 0, 0]} maxBarSize={18} />)}
            </ComposedChart>
          </ResponsiveContainer>
        )}
      </div>
    </div>
  );
}
