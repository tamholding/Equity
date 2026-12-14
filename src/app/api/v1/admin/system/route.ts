import { NextRequest } from "next/server";
import { z } from "zod";
import { Prisma } from "@prisma/client";
import { prisma } from "@/lib/db";
import { ApiError, json, readJson, route } from "@/lib/http";
import { requireStaff, requireStepUp } from "@/lib/auth/guard";
import { audit } from "@/lib/audit";
import { getSetting, isValidTimeZone } from "@/lib/settings";
import { rebuildHistory } from "@/lib/ledger-query";

export const GET = route(async (req: NextRequest) => {
  await requireStaff(req, "settings.manage");
  return json({ system: await getSetting("system") });
});

const Body = z.object({
  publicRegistration: z.boolean(),
  timezone: z.string().max(60),
  defaultCurrency: z.string().regex(/^[A-Z]{3}$/),
  currencies: z.array(z.string().regex(/^[A-Z]{3}$/)).min(1).max(30),
  accountPrefix: z.string().regex(/^[A-Z0-9]{2,8}$/),
  dualApprovalThreshold: z.string().regex(/^\d{1,16}(\.\d{1,4})?$/),
  stepUpCode: z.string().max(10).optional(),
});

/** System settings apply at once (no draft). A time-zone change rebuilds the daily history. */
export const PUT = route(async (req: NextRequest) => {
  const ctx = await requireStaff(req, "settings.manage");
  const { stepUpCode, ...b } = await readJson(req, Body);
  await requireStepUp(ctx, stepUpCode);
  if (!isValidTimeZone(b.timezone)) throw new ApiError(422, "invalid_timezone");
  if (!b.currencies.includes(b.defaultCurrency)) throw new ApiError(422, "default_currency_not_allowed");
  const used = await prisma.clientAccount.findMany({ distinct: ["currency"], select: { currency: true } });
  const missing = used.map((u) => u.currency).filter((c) => !b.currencies.includes(c));
  if (missing.length) throw new ApiError(409, "currency_in_use", { currencies: missing });
  const before = await getSetting("system");
  await prisma.websiteSetting.upsert({ where: { key: "system" }, update: { value: b as Prisma.InputJsonValue }, create: { key: "system", value: b as Prisma.InputJsonValue } });
  if (before.timezone !== b.timezone) {
    const accounts = await prisma.clientAccount.findMany({ select: { id: true } });
    for (const a of accounts) {
      await prisma.$transaction(async (t) => {
        await t.accountBalanceHistory.deleteMany({ where: { accountId: a.id } });
        await rebuildHistory(t, a.id, b.timezone, { y: 1970, m: 1, d: 1 });
      }, { timeout: 60_000 });
    }
  }
  await audit(ctx, { action: "settings.system.updated", entityType: "WebsiteSetting", entityId: "system", before, after: b });
  return json({ ok: true });
});
