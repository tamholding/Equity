import { NextRequest } from "next/server";
import { prisma } from "@/lib/db";
import { json, route } from "@/lib/http";
import { requireClient } from "@/lib/auth/guard";
import { balanceAt, withdrawalHold } from "@/lib/ledger-query";
import { money } from "@/lib/ledger-math";
import { getSetting } from "@/lib/settings";

/** The client's accounts (with balances and the financial controls they see) and the payment
 *  methods currently open for requests, with their limits and fees. */
export const GET = route(async (req: NextRequest) => {
  const ctx = await requireClient(req);
  const [rawAccounts, methods, reqCfg] = await Promise.all([
    prisma.clientAccount.findMany({ where: { userId: ctx.user.id }, orderBy: { createdAt: "asc" } }),
    prisma.paymentMethod.findMany({
      where: { isActive: true, OR: [{ depositEnabled: true }, { withdrawalEnabled: true }] }, orderBy: { sortOrder: "asc" },
      select: {
        id: true, nameAr: true, nameEn: true, logoUrl: true, depositEnabled: true, withdrawalEnabled: true,
        processingTimeAr: true, processingTimeEn: true, descAr: true, descEn: true,
        minAmount: true, maxAmount: true, feeFixed: true, feePercent: true,
      },
    }),
    getSetting("requests"),
  ]);
  const accounts = await Promise.all(rawAccounts.map(async (a) => {
    const available = (await balanceAt(prisma, a.id)).sub(await withdrawalHold(prisma, a.id));
    const restricted = !!a.restrictionUntil && a.restrictionUntil.getTime() > Date.now();
    return {
      id: a.id, accountNumber: a.accountNumber, currency: a.currency, status: a.status, isDemo: a.isDemo, label: a.label,
      balance: money(await balanceAt(prisma, a.id)), available: money(available),
      depositEnabled: a.depositEnabled && a.status === "ACTIVE" && !restricted,
      withdrawalEnabled: a.withdrawalEnabled && a.status === "ACTIVE" && !restricted,
      securityReviewRequired: a.securityReviewRequired && !a.securityReviewDoneAt,
      restrictionReason: a.restrictionReason, restrictionUntil: a.restrictionUntil,
    };
  }));
  const fmt = (d: { toFixed(n: number): string } | null) => (d ? d.toFixed(2) : null);
  return json({
    accounts,
    methods: methods.map((m) => ({ ...m, minAmount: fmt(m.minAmount), maxAmount: fmt(m.maxAmount), feeFixed: fmt(m.feeFixed), feePercent: fmt(m.feePercent) })),
    review: reqCfg,
  });
});
