import { NextRequest } from "next/server";
import { z } from "zod";
import { Prisma } from "@prisma/client";
import { prisma } from "@/lib/db";
import { ApiError, json, readJson, route } from "@/lib/http";
import { requireStaff, requireStepUp } from "@/lib/auth/guard";
import { createTransaction } from "@/lib/ledger-post";
import { MANUAL_TYPES, money, parseAmount } from "@/lib/ledger-math";

/** Global list: pending approvals (status=PENDING_APPROVAL) or latest entries, with search. */
export const GET = route(async (req: NextRequest) => {
  await requireStaff(req, "transactions.view");
  const sp = req.nextUrl.searchParams;
  const q = sp.get("q")?.trim().slice(0, 100);
  const page = Math.max(1, Number(sp.get("page")) || 1);
  const where: Prisma.FinancialTransactionWhereInput = {
    ...(sp.get("status") ? { status: sp.get("status") as "POSTED" } : {}),
    ...(sp.get("demo") === "1" ? {} : { isDemo: false }),
    ...(q ? { OR: [{ reference: { contains: q, mode: "insensitive" } }, { externalReference: { contains: q, mode: "insensitive" } }, { account: { accountNumber: { contains: q, mode: "insensitive" } } }, { description: { contains: q, mode: "insensitive" } }] } : {}),
  };
  const [total, rows] = await Promise.all([
    prisma.financialTransaction.count({ where }),
    prisma.financialTransaction.findMany({
      where, orderBy: [{ createdAt: "desc" }, { seq: "desc" }], take: 30, skip: (page - 1) * 30,
      include: { account: { select: { id: true, accountNumber: true, user: { select: { id: true, fullName: true } } } }, documents: { select: { id: true, originalName: true, mimeType: true } }, related: { select: { reference: true } } },
    }),
  ]);
  const staffIds = [...new Set(rows.flatMap((r) => [r.createdById, r.approvedById]).filter(Boolean) as string[])];
  const staff = new Map((await prisma.user.findMany({ where: { id: { in: staffIds } }, select: { id: true, fullName: true } })).map((u) => [u.id, u.fullName]));
  return json({
    total, page, pageSize: 30,
    items: rows.map(({ seq: _s, ...r }) => ({ ...r, amount: money(r.amount), relatedReference: r.related?.reference ?? null, createdBy: r.createdById ? staff.get(r.createdById) ?? null : null, approvedBy: r.approvedById ? staff.get(r.approvedById) ?? null : null })),
  });
});

const Body = z.object({
  accountId: z.string().max(40),
  type: z.enum(MANUAL_TYPES as [string, ...string[]]),
  direction: z.enum(["CREDIT", "DEBIT"]).optional(),
  amount: z.string().max(30),
  occurredAt: z.string().datetime({ offset: true }).or(z.string().regex(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(:\d{2})?$/)),
  description: z.string().trim().min(3).max(500),
  externalReference: z.string().trim().max(120).optional().default(""),
  relatedId: z.string().max(40).optional().or(z.literal("")),
  reason: z.string().trim().max(1000).optional().default(""),
  adminNotes: z.string().trim().max(2000).optional().default(""),
  documentIds: z.array(z.string().max(40)).max(10).optional().default([]),
  idempotencyKey: z.string().max(80).optional(),
  stepUpCode: z.string().max(10).optional(),
});

/** Records a documented ledger entry. Sensitive: requires a fresh authenticator code. */
export const POST = route(async (req: NextRequest) => {
  const ctx = await requireStaff(req, "transactions.create");
  const b = await readJson(req, Body);
  await requireStepUp(ctx, b.stepUpCode);
  const amount = parseAmount(b.amount);
  if (!amount) throw new ApiError(422, "invalid_amount");
  const acc = await prisma.clientAccount.findUnique({ where: { id: b.accountId } });
  if (!acc) throw new ApiError(404, "account_not_found");
  const occurredAt = new Date(b.occurredAt);
  if (Number.isNaN(+occurredAt)) throw new ApiError(422, "invalid_date");
  const { tx, duplicate } = await createTransaction(ctx, {
    accountId: acc.id, type: b.type as (typeof MANUAL_TYPES)[number], direction: b.direction, amount, currency: acc.currency, occurredAt,
    description: b.description, externalReference: b.externalReference || null, relatedId: b.relatedId || null,
    reason: b.reason || null, adminNotes: b.adminNotes || null, documentIds: b.documentIds, idempotencyKey: b.idempotencyKey || null,
  });
  return json({ id: tx.id, reference: tx.reference, status: tx.status, duplicate }, duplicate ? 200 : 201);
});
