import { NextRequest } from "next/server";
import { prisma } from "@/lib/db";
import { json, route } from "@/lib/http";
import { requireStaff } from "@/lib/auth/guard";
import { money, summarize } from "@/lib/ledger-math";
import { groupsFor } from "@/lib/ledger-query";

/** KPIs per currency (amounts are never converted between currencies). */
export const GET = route(async (req: NextRequest) => {
  await requireStaff(req, "dashboard.view");
  const includeDemo = req.nextUrl.searchParams.get("demo") === "1";
  const accWhere = includeDemo ? {} : { isDemo: false };
  const userWhere = { kind: "CLIENT" as const, ...(includeDemo ? {} : { isDemo: false }) };
  const [clients, accounts, pendingDep, pendingWd, pendingTx, recent, newClients] = await Promise.all([
    prisma.user.count({ where: userWhere }),
    prisma.clientAccount.findMany({ where: accWhere, select: { id: true, currency: true, status: true } }),
    prisma.depositRequest.count({ where: { status: { in: ["PENDING", "UNDER_REVIEW", "APPROVED"] }, account: accWhere } }),
    prisma.withdrawalRequest.count({ where: { status: { in: ["PENDING", "UNDER_REVIEW", "APPROVED"] }, account: accWhere } }),
    prisma.financialTransaction.count({ where: { status: "PENDING_APPROVAL", ...(includeDemo ? {} : { isDemo: false }) } }),
    prisma.financialTransaction.findMany({
      where: includeDemo ? {} : { isDemo: false }, orderBy: { createdAt: "desc" }, take: 8,
      select: { id: true, reference: true, type: true, direction: true, amount: true, currency: true, status: true, occurredAt: true, account: { select: { accountNumber: true, user: { select: { fullName: true } } } } },
    }),
    prisma.user.findMany({ where: userWhere, orderBy: { createdAt: "desc" }, take: 6, select: { id: true, fullName: true, email: true, createdAt: true, isDemo: true } }),
  ]);
  const currencies = [...new Set(accounts.map((a) => a.currency))].sort();
  const perCurrency = await Promise.all(currencies.map(async (cur) => {
    const ids = accounts.filter((a) => a.currency === cur).map((a) => a.id);
    const s = summarize(await groupsFor(prisma, ids));
    return { currency: cur, balances: money(s.netChange), deposits: money(s.deposits.add(s.opening)), withdrawals: money(s.withdrawals), profit: money(s.profit), loss: money(s.loss) };
  }));
  const monthly = await prisma.$queryRaw<{ m: string; deposits: string; withdrawals: string; currency: string }[]>`
    SELECT to_char(date_trunc('month', "occurredAt"), 'YYYY-MM') AS m, currency,
      COALESCE(SUM(amount) FILTER (WHERE "effectiveType" = 'DEPOSIT' AND direction = 'CREDIT'), 0)::text AS deposits,
      COALESCE(SUM(amount) FILTER (WHERE "effectiveType" = 'WITHDRAWAL' AND direction = 'DEBIT'), 0)::text AS withdrawals
    FROM "FinancialTransaction"
    WHERE status = 'POSTED' AND "occurredAt" > now() - interval '12 months' AND (${includeDemo} OR "isDemo" = false)
    GROUP BY 1, 2 ORDER BY 1`;
  return json({
    clients, active: accounts.filter((a) => a.status === "ACTIVE").length, suspended: accounts.filter((a) => a.status === "SUSPENDED").length,
    pendingRequests: pendingDep + pendingWd, pendingTx, perCurrency, monthly,
    recent: recent.map((r) => ({ ...r, amount: money(r.amount) })), newClients,
  });
});
