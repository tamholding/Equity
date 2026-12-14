// Read models for the client dashboard and statements. Every figure is derived from POSTED ledger rows.
import { Prisma, TxType } from "@prisma/client";
import { prisma } from "./db";
import { ApiError } from "./http";
import { D, money, performancePct, summarize, ZERO } from "./ledger-math";
import { accountStartYmd, balanceAt, groupsFor, withdrawalHold } from "./ledger-query";
import { addDays, parseYmd, PERIOD_KEYS, PeriodKey, Range, resolvePeriod, zonedMidnight, zonedYmd } from "./periods";
import { getSetting } from "./settings";

export async function ownAccount(userId: string, accountId: string) {
  const acc = await prisma.clientAccount.findFirst({ where: { id: accountId, userId } });
  if (!acc) throw new ApiError(404, "not_found");
  return acc;
}

export function rangeFromQuery(sp: URLSearchParams, tz: string): Range {
  const key = (sp.get("period") ?? "30d") as PeriodKey;
  if (!PERIOD_KEYS.includes(key)) throw new RangeError("invalid_period");
  return resolvePeriod(key, tz, new Date(), { from: sp.get("from") ?? undefined, to: sp.get("to") ?? undefined });
}

/** The 16 dashboard figures plus the selected-period summary and performance. */
export async function accountSummary(accountId: string, range: Range) {
  const tz = (await getSetting("system")).timezone;
  const now = new Date();
  const today = resolvePeriod("today", tz, now);
  const yesterday = resolvePeriod("yesterday", tz, now);
  const [all, tG, yG, pG, hold, startBal, last] = await Promise.all([
    groupsFor(prisma, [accountId]),
    groupsFor(prisma, [accountId], today.from, today.to),
    groupsFor(prisma, [accountId], yesterday.from, yesterday.to),
    groupsFor(prisma, [accountId], range.from, range.to),
    withdrawalHold(prisma, accountId),
    range.from ? balanceAt(prisma, accountId, range.from) : Promise.resolve(ZERO),
    prisma.financialTransaction.findFirst({ where: { accountId, status: "POSTED" }, orderBy: { postedAt: "desc" }, select: { postedAt: true } }),
  ]);
  const a = summarize(all), td = summarize(tG), yd = summarize(yG), p = summarize(pG);
  const total = a.netChange;
  const available = Prisma.Decimal.max(total.sub(hold), ZERO);
  const perf = performancePct(startBal, p);
  return {
    cards: {
      totalBalance: money(total), available: money(available),
      todayProfit: money(td.profit), todayLoss: money(td.loss), todayNet: money(td.netProfit),
      yProfit: money(yd.profit), yLoss: money(yd.loss), yNet: money(yd.netProfit),
      totalProfit: money(a.profit), totalLoss: money(a.loss), totalNet: money(a.netProfit),
      totalDeposits: money(a.deposits.add(a.opening)), totalWithdrawals: money(a.withdrawals),
      totalCredits: money(a.credits), totalDebits: money(a.debits),
      performance: perf ? perf.toFixed(2) : null,
    },
    period: {
      key: range.key, from: range.from, to: range.to,
      startBalance: money(startBal), endBalance: money(startBal.add(p.netChange)),
      opening: money(p.opening), deposits: money(p.deposits), withdrawals: money(p.withdrawals), profit: money(p.profit), loss: money(p.loss),
      credits: money(p.credits), debits: money(p.debits), net: money(p.netProfit), change: money(p.netChange),
    },
    hold: money(hold),
    lastUpdate: last?.postedAt ?? null,
  };
}

export async function chartStart(accountId: string, createdAt: Date, tz: string) {
  const first = await prisma.financialTransaction.findFirst({ where: { accountId, status: "POSTED" }, orderBy: { occurredAt: "asc" }, select: { occurredAt: true } });
  return accountStartYmd(createdAt, first?.occurredAt ?? null, tz);
}

export type TxFilter = {
  q?: string; type?: string; direction?: string; from?: string; to?: string; min?: string; max?: string;
  sort?: string; page?: number; pageSize?: number;
};

export function filterFromQuery(sp: URLSearchParams): TxFilter {
  const g = (k: string) => sp.get(k)?.slice(0, 120) || undefined;
  return {
    q: g("q"), type: g("type"), direction: g("direction"), from: g("from"), to: g("to"), min: g("min"), max: g("max"), sort: g("sort"),
    page: Math.max(1, Number(sp.get("page")) || 1), pageSize: Math.min(200, Math.max(5, Number(sp.get("pageSize")) || 20)),
  };
}

function whereFor(accountId: string, f: TxFilter, tz: string, includeAll = false): Prisma.FinancialTransactionWhereInput {
  const w: Prisma.FinancialTransactionWhereInput = { accountId, ...(includeAll ? {} : { status: "POSTED" }) };
  if (f.q) w.OR = [
    { reference: { contains: f.q, mode: "insensitive" } },
    { description: { contains: f.q, mode: "insensitive" } },
    { externalReference: { contains: f.q, mode: "insensitive" } },
  ];
  if (f.type && (Object.values(TxType) as string[]).includes(f.type)) w.type = f.type as TxType;
  if (f.direction === "CREDIT" || f.direction === "DEBIT") w.direction = f.direction;
  const from = f.from ? parseYmd(f.from) : null, to = f.to ? parseYmd(f.to) : null;
  if (from || to) w.occurredAt = { ...(from ? { gte: zonedMidnight(from, tz) } : {}), ...(to ? { lt: zonedMidnight(addDays(to, 1), tz) } : {}) };
  const amt: Prisma.DecimalFilter = {};
  if (f.min && /^\d+(\.\d+)?$/.test(f.min)) amt.gte = D(f.min);
  if (f.max && /^\d+(\.\d+)?$/.test(f.max)) amt.lte = D(f.max);
  if (amt.gte || amt.lte) w.amount = amt;
  return w;
}

const ORDER: Record<string, Prisma.FinancialTransactionOrderByWithRelationInput[]> = {
  newest: [{ occurredAt: "desc" }, { seq: "desc" }],
  oldest: [{ occurredAt: "asc" }, { seq: "asc" }],
  amount_desc: [{ amount: "desc" }, { seq: "desc" }],
  amount_asc: [{ amount: "asc" }, { seq: "asc" }],
};

/** Balance after each posted transaction, in (occurredAt, seq) order. */
async function runningBalances(accountId: string, ids: string[]) {
  if (ids.length === 0) return new Map<string, Prisma.Decimal>();
  const rows = await prisma.$queryRaw<{ id: string; after: Prisma.Decimal }[]>`
    SELECT id, after FROM (
      SELECT id, SUM(CASE WHEN direction = 'CREDIT' THEN amount ELSE -amount END)
             OVER (ORDER BY "occurredAt", seq ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS after
      FROM "FinancialTransaction" WHERE "accountId" = ${accountId} AND status = 'POSTED'
    ) x WHERE id IN (${Prisma.join(ids)})`;
  return new Map(rows.map((r) => [r.id, D(r.after)]));
}

export async function listTransactions(accountId: string, f: TxFilter, opts: { staff?: boolean; all?: boolean } = {}) {
  const tz = (await getSetting("system")).timezone;
  const where = whereFor(accountId, f, tz, opts.staff);
  const take = opts.all ? 20000 : f.pageSize ?? 20;
  const [total, rows] = await Promise.all([
    prisma.financialTransaction.count({ where }),
    prisma.financialTransaction.findMany({
      where, orderBy: ORDER[f.sort ?? "newest"] ?? ORDER.newest, take, skip: opts.all ? 0 : ((f.page ?? 1) - 1) * take,
      include: { documents: { select: { id: true, originalName: true, mimeType: true, size: true } }, related: { select: { reference: true } } },
    }),
  ]);
  const bal = await runningBalances(accountId, rows.filter((r) => r.status === "POSTED").map((r) => r.id));
  const items = rows.map((r) => {
    const after = bal.get(r.id);
    const signed = r.direction === "CREDIT" ? r.amount : r.amount.neg();
    return {
      id: r.id, reference: r.reference, type: r.type, direction: r.direction, amount: money(r.amount), currency: r.currency,
      status: r.status, occurredAt: r.occurredAt, postedAt: r.postedAt, description: r.description, source: r.source,
      externalReference: r.externalReference, relatedReference: r.related?.reference ?? null,
      balanceBefore: after ? money(after.sub(signed)) : null, balanceAfter: after ? money(after) : null,
      documents: r.documents, isDemo: r.isDemo,
      ...(opts.staff ? { adminNotes: r.adminNotes, createdById: r.createdById, approvedById: r.approvedById, rejectionReason: r.rejectionReason } : {}),
    };
  });
  return { total, page: f.page ?? 1, pageSize: take, items };
}

export async function statementData(accountId: string, f: TxFilter) {
  const tz = (await getSetting("system")).timezone;
  const acc = await prisma.clientAccount.findUniqueOrThrow({ where: { id: accountId }, include: { user: { select: { fullName: true, email: true } } } });
  const from = f.from ? parseYmd(f.from) : null, to = f.to ? parseYmd(f.to) : null;
  const fromAt = from ? zonedMidnight(from, tz) : null, toAt = to ? zonedMidnight(addDays(to, 1), tz) : null;
  const [list, opening, closing, groups] = await Promise.all([
    listTransactions(accountId, { ...f, sort: f.sort ?? "oldest" }, { all: true }),
    fromAt ? balanceAt(prisma, accountId, fromAt) : Promise.resolve(ZERO),
    balanceAt(prisma, accountId, toAt),
    groupsFor(prisma, [accountId], fromAt, toAt),
  ]);
  return { account: acc, tz, list, opening: money(opening), closing: money(closing), summary: summarize(groups), generatedAt: new Date(), today: zonedYmd(new Date(), tz) };
}
