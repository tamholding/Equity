import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { ApiError, json, readJson, route } from "@/lib/http";
import { requireStaff } from "@/lib/auth/guard";
import { audit } from "@/lib/audit";
import { notify } from "@/lib/notify";
import { ACCOUNT_STATUS_LABELS } from "@/lib/labels";

const Body = z.object({ status: z.enum(["ACTIVE", "SUSPENDED", "CLOSED"]), reason: z.string().trim().min(3).max(500), label: z.string().max(60).optional() });

/** Account status changes (a closed account cannot be reopened; history is kept). */
export const PATCH = route<{ id: string }>(async (req: NextRequest, { id }) => {
  const ctx = await requireStaff(req, "clients.status");
  const b = await readJson(req, Body);
  const acc = await prisma.clientAccount.findUnique({ where: { id } });
  if (!acc) throw new ApiError(404, "not_found");
  if (acc.status === "CLOSED") throw new ApiError(409, "account_closed");
  const upd = await prisma.clientAccount.update({ where: { id }, data: { status: b.status, ...(b.label !== undefined ? { label: b.label || null } : {}) } });
  await audit(ctx, { action: `account.status.${b.status.toLowerCase()}`, entityType: "ClientAccount", entityId: id, before: acc, after: upd, reason: b.reason, relatedIds: [acc.userId] });
  const l = ACCOUNT_STATUS_LABELS[b.status];
  await notify(acc.userId, "ACCOUNT", { ar: `حالة الحساب: ${l.ar}`, en: `Account status: ${l.en}` }, { ar: `الحساب ${acc.accountNumber}`, en: `Account ${acc.accountNumber}` });
  return json({ ok: true });
});
