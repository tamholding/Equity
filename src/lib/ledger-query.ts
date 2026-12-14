// Read side of the ledger: everything is computed from POSTED transactions.
import { Prisma } from "@prisma/client";
import { prisma, Tx } from "./db";
import { D, Group, summarize, ZERO, signedAmount, Direction, TxTypeKey } from "./ledger-math";
import { addDays, parseYmd, Range, YMD, ymdString, zonedMidnight, zonedYmd } from "./periods";

type Db = Tx | typeof prisma;

export async function groupsFor(db: Db, accountIds: string[], from?: Date | null, to?: Date | null): Promise<Group[]> {
  const rows = await db.financialTransaction.groupBy({
    by: ["effectiveType", "direction"],
    where: {
      accountId: { in: accountIds },
      status: "POSTED",
      ...(from || to ? { occurredAt: { ...(from ? { gte: from } : {}), ...(to ? { lt: to } : {}) } } : {}),
    },
    _sum: { amount: true },
  });
  return rows.map((r) => ({
    effectiveType: r.effectiveType as TxTypeKey,
    direction: r.direction as Direction,
    sum: r._sum.amount ?? ZERO,
  }));
}

/** Balance from all posted movements strictly before `before` (or all time). */
export async function balanceAt(db: Db, accountId: string, before?: Date | null): Promise<Prisma.Decimal> {
  return summarize(await groupsFor(db, [accountId], null, before ?? null)).netChange;
}

/** Amount held by open withdrawal requests (not yet executed). */
export async function withdrawalHold(db: Db, accountId: string): Promise<Prisma.Decimal> {
  const r = await db.withdrawalRequest.aggregate({
    where: { accountId, status: { in: ["PENDING", "UNDER_REVIEW", "APPROVED"] } },
    _sum: { amount: true },
  });
  return r._sum.amount ?? ZERO;
}

type DayRow = { day: Date; effectiveType: TxTypeKey; direction: Direction; s: Prisma.Decimal; c: bigint };

/**
 * Rebuilds the AccountBalanceHistory cache for one account from `fromYmd` onward.
 * Must run inside the same DB transaction as the posting that changed the ledger.
 */
export async function rebuildHistory(db: Db, accountId: string, tz: string, fromYmd: YMD) {
  const fromDay = new Date(`${ymdString(fromYmd)}T00:00:00Z`);
  const fromInstant = zonedMidnight(fromYmd, tz);
  await db.accountBalanceHistory.deleteMany({ where: { accountId, day: { gte: fromDay } } });
  const rows = await db.$queryRaw<DayRow[]>`
    SELECT (("occurredAt" AT TIME ZONE 'UTC') AT TIME ZONE ${tz})::date AS day,
           "effectiveType"::text AS "effectiveType", direction::text AS direction,
           SUM(amount) AS s, COUNT(*) AS c
    FROM "FinancialTransaction"
    WHERE "accountId" = ${accountId} AND status = 'POSTED' AND "occurredAt" >= ${fromInstant}
    GROUP BY 1, 2, 3 ORDER BY 1`;
  if (rows.length === 0) return;
  let running = await balanceAt(db, accountId, fromInstant);
  const byDay = new Map<string, DayRow[]>();
  for (const r of rows) {
    const k = r.day.toISOString().slice(0, 10);
    byDay.set(k, [...(byDay.get(k) ?? []), r]);
  }
  const data: Prisma.AccountBalanceHistoryCreateManyInput[] = [];
  for (const [k, list] of [...byDay.entries()].sort(([a], [b]) => a.localeCompare(b))) {
    const sum = summarize(list.map((r) => ({ effectiveType: r.effectiveType, direction: r.direction, sum: D(r.s) })));
    const opening = running;
    running = running.add(sum.netChange);
    data.push({
      accountId, day: new Date(`${k}T00:00:00Z`), openingBalance: opening, closingBalance: running,
      deposits: sum.deposits, withdrawals: sum.withdrawals, profit: sum.profit, loss: sum.loss,
      credits: sum.credits.add(sum.opening), debits: sum.debits,
      txCount: list.reduce((n, r) => n + Number(r.c), 0),
    });
  }
  await db.accountBalanceHistory.createMany({ data });
}

export type SeriesPoint = {
  label: string; balance: string; profit: string; loss: string; deposits: string; withdrawals: string; net: string;
};

/** Chart series for a period: hourly from the ledger, daily/monthly from the history cache. */
export async function seriesFor(accountId: string, tz: string, range: Range, accountStart: YMD): Promise<SeriesPoint[]> {
  const startYmd = range.fromYmd ?? accountStart;
  const startInstant = zonedMidnight(startYmd, tz);
  let balance = await balanceAt(prisma, accountId, startInstant);
  const fmt = (d: Prisma.Decimal) => d.toFixed(2);

  if (range.bucket === "hour") {
    const rows = await prisma.$queryRaw<{ h: number; effectiveType: TxTypeKey; direction: Direction; s: Prisma.Decimal }[]>`
      SELECT EXTRACT(HOUR FROM (("occurredAt" AT TIME ZONE 'UTC') AT TIME ZONE ${tz}))::int AS h,
             "effectiveType"::text AS "effectiveType", direction::text AS direction, SUM(amount) AS s
      FROM "FinancialTransaction"
      WHERE "accountId" = ${accountId} AND status = 'POSTED' AND "occurredAt" >= ${startInstant} AND "occurredAt" < ${range.to}
      GROUP BY 1, 2, 3`;
    const out: SeriesPoint[] = [];
    for (let h = 0; h < 24; h++) {
      const s = summarize(rows.filter((r) => r.h === h).map((r) => ({ ...r, sum: D(r.s) })));
      balance = balance.add(s.netChange);
      out.push({
        label: `${String(h).padStart(2, "0")}:00`, balance: fmt(balance), profit: fmt(s.profit), loss: fmt(s.loss),
        deposits: fmt(s.deposits), withdrawals: fmt(s.withdrawals), net: fmt(s.netProfit),
      });
    }
    return out;
  }

  const fromDay = new Date(`${ymdString(startYmd)}T00:00:00Z`);
  const toDay = new Date(`${ymdString(range.toYmd)}T00:00:00Z`);
  const hist = await prisma.accountBalanceHistory.findMany({
    where: { accountId, day: { gte: fromDay, lte: toDay } }, orderBy: { day: "asc" },
  });
  const byDay = new Map(hist.map((h) => [h.day.toISOString().slice(0, 10), h]));
  const totalDays = Math.round((toDay.getTime() - fromDay.getTime()) / 86400000) + 1;
  const monthly = totalDays > 400;
  const points = new Map<string, { b: Prisma.Decimal; p: Prisma.Decimal; l: Prisma.Decimal; d: Prisma.Decimal; w: Prisma.Decimal }>();
  for (let i = 0, cur = startYmd; i < totalDays; i++, cur = addDays(cur, 1)) {
    const key = ymdString(cur);
    const h = byDay.get(key);
    if (h) balance = D(h.closingBalance);
    const label = monthly ? key.slice(0, 7) : key;
    const prev = points.get(label) ?? { b: balance, p: ZERO, l: ZERO, d: ZERO, w: ZERO };
    points.set(label, {
      b: balance,
      p: prev.p.add(h?.profit ?? 0), l: prev.l.add(h?.loss ?? 0),
      d: prev.d.add(h?.deposits ?? 0), w: prev.w.add(h?.withdrawals ?? 0),
    });
  }
  return [...points.entries()].map(([label, v]) => ({
    label, balance: fmt(v.b), profit: fmt(v.p), loss: fmt(v.l), deposits: fmt(v.d), withdrawals: fmt(v.w), net: fmt(v.p.sub(v.l)),
  }));
}

export function accountStartYmd(createdAt: Date, firstTx: Date | null, tz: string): YMD {
  const a = zonedYmd(createdAt, tz);
  if (!firstTx) return a;
  const b = zonedYmd(firstTx, tz);
  return ymdString(b) < ymdString(a) ? b : a;
}

export { parseYmd, signedAmount };
