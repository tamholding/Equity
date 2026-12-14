"use client";
import { motion } from "framer-motion";
import { ArrowDownRight, ArrowUpRight, Info } from "lucide-react";
import clsx from "clsx";
import { useI18n } from "@/components/ui/i18n";
import type { TKey } from "@/lib/i18n";

export type Summary = {
  account: { id: string; accountNumber: string; currency: string; status: string; createdAt: string; isDemo: boolean };
  cards: Record<string, string | null>;
  period: Record<string, string | null>;
  hold: string;
  lastUpdate: string | null;
};

type Tone = "plain" | "profit" | "loss" | "signed";
const CARDS: { k: string; l: TKey; tone: Tone; hint?: TKey; big?: boolean }[] = [
  { k: "totalBalance", l: "dash.totalBalance", tone: "plain", big: true },
  { k: "available", l: "dash.available", tone: "plain", hint: "dash.holdHint", big: true },
  { k: "todayProfit", l: "dash.todayProfit", tone: "profit" },
  { k: "todayLoss", l: "dash.todayLoss", tone: "loss" },
  { k: "todayNet", l: "dash.todayNet", tone: "signed" },
  { k: "yProfit", l: "dash.yProfit", tone: "profit" },
  { k: "yLoss", l: "dash.yLoss", tone: "loss" },
  { k: "yNet", l: "dash.yNet", tone: "signed" },
  { k: "totalProfit", l: "dash.totalProfit", tone: "profit" },
  { k: "totalLoss", l: "dash.totalLoss", tone: "loss" },
  { k: "totalNet", l: "dash.totalNet", tone: "signed" },
  { k: "totalDeposits", l: "dash.totalDeposits", tone: "plain" },
  { k: "totalWithdrawals", l: "dash.totalWithdrawals", tone: "plain" },
  { k: "totalCredits", l: "dash.totalCredits", tone: "plain" },
  { k: "totalDebits", l: "dash.totalDebits", tone: "plain" },
];

function color(tone: Tone, v: number) {
  if (tone === "profit") return v > 0 ? "text-profit" : "text-ink";
  if (tone === "loss") return v > 0 ? "text-loss" : "text-ink";
  if (tone === "signed") return v > 0 ? "text-profit" : v < 0 ? "text-loss" : "text-ink";
  return "text-ink";
}

export function Cards({ s }: { s: Summary }) {
  const { t, money } = useI18n();
  const cur = s.account.currency;
  const perf = s.cards.performance;
  const pv = perf === null ? null : Number(perf);
  return (
    <div className="grid grid-cols-2 gap-3 md:grid-cols-3 xl:grid-cols-4">
      {CARDS.map((c, i) => {
        const v = Number(s.cards[c.k] ?? 0);
        return (
          <motion.div key={c.k} initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }} transition={{ delay: i * 0.025 }}
            className={clsx("card p-4", c.big && "col-span-2 bg-night text-white md:col-span-1 xl:col-span-2")}>
            <p className={clsx("flex items-center gap-1 text-xs font-bold uppercase tracking-wide", c.big ? "text-brand" : "text-muted")}>
              {t(c.l)}{c.hint && <span title={t(c.hint)}><Info size={12} /></span>}
            </p>
            <p className={clsx("num mt-2 font-extrabold", c.big ? "text-2xl text-white sm:text-3xl" : clsx("text-lg sm:text-xl", color(c.tone, v)))}>
              {c.tone === "signed" && v > 0 ? "+" : ""}{money(s.cards[c.k] ?? "0", cur)}
            </p>
            {c.k === "available" && Number(s.hold) > 0 && <p className="mt-1 text-xs text-white/60">− {money(s.hold, cur)}</p>}
          </motion.div>
        );
      })}
      <motion.div initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }} className="card p-4">
        <p className="flex items-center gap-1 text-xs font-bold uppercase tracking-wide text-muted">{t("dash.performance")}<span title={t("dash.performanceHint")}><Info size={12} /></span></p>
        <p className={clsx("num mt-2 flex items-center gap-1 text-xl font-extrabold", pv === null ? "text-muted" : pv > 0 ? "text-profit" : pv < 0 ? "text-loss" : "text-ink")}>
          {pv !== null && pv > 0 && <ArrowUpRight size={20} />}{pv !== null && pv < 0 && <ArrowDownRight size={20} />}
          {pv === null ? "—" : `${pv > 0 ? "+" : ""}${pv.toFixed(2)}%`}
        </p>
      </motion.div>
    </div>
  );
}

export function PeriodSummary({ s }: { s: Summary }) {
  const { t, money } = useI18n();
  const cur = s.account.currency;
  const rows: [TKey, string, Tone][] = [
    ["dash.totalDeposits", "deposits", "plain"], ["dash.totalWithdrawals", "withdrawals", "plain"],
    ["dash.series.profit", "profit", "profit"], ["dash.series.loss", "loss", "loss"],
    ["dash.totalCredits", "credits", "plain"], ["dash.totalDebits", "debits", "plain"], ["dash.series.net", "net", "signed"],
  ];
  return (
    <dl className="grid grid-cols-2 gap-x-6 gap-y-2 text-sm sm:grid-cols-4 lg:grid-cols-8">
      <div><dt className="text-xs text-muted">{t("dash.balanceBefore")}</dt><dd className="num font-bold">{money(s.period.startBalance ?? "0", cur)}</dd></div>
      {rows.map(([l, k, tone]) => {
        const v = Number(s.period[k] ?? 0);
        return <div key={k}><dt className="text-xs text-muted">{t(l)}</dt><dd className={clsx("num font-bold", color(tone, v))}>{money(s.period[k] ?? "0", cur)}</dd></div>;
      })}
    </dl>
  );
}
