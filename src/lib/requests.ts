// Deposit / withdrawal request workflow. A request never moves money: only the ledger
// entry recorded at execution does. Flow:
//   AWAITING_VERIFICATION → (email OTP) → PENDING → UNDER_REVIEW → APPROVED → COMPLETED
// with ADDITIONAL_INFO, SECURITY_REVIEW, REJECTED and CANCELLED as side states.
// Every transition is an append-only RequestEvent. The balance changes only at execution,
// once the external movement has been verified and documented.
import { Prisma, RequestStatus } from "@prisma/client";
import { prisma, Tx } from "./db";
import { ApiError } from "./http";
import { audit } from "./audit";
import { notify } from "./notify";
import { balanceAt, withdrawalHold } from "./ledger-query";
import { completeLinkedRequest, createTransaction, newReference } from "./ledger-post";
import { issueChallenge, verifyChallenge, resendWaitMs, latestChallenge } from "./otp";
import { getSetting } from "./settings";
import type { ReqCtx } from "./auth/guard";
import { REQ_STATUS_LABELS } from "./labels";

export type Kind = "deposit" | "withdrawal";

// Requests that still occupy a client "slot" (not yet closed).
const OPEN: RequestStatus[] = ["AWAITING_VERIFICATION", "PENDING", "UNDER_REVIEW", "ADDITIONAL_INFO", "SECURITY_REVIEW", "APPROVED"];
// Staff-driven transitions. AWAITING_VERIFICATION is left only by the client (OTP) or by cancelling.
const NEXT: Record<string, RequestStatus[]> = {
  PENDING: ["UNDER_REVIEW", "SECURITY_REVIEW", "REJECTED", "CANCELLED"],
  UNDER_REVIEW: ["ADDITIONAL_INFO", "SECURITY_REVIEW", "APPROVED", "REJECTED", "CANCELLED"],
  ADDITIONAL_INFO: ["UNDER_REVIEW", "SECURITY_REVIEW", "REJECTED", "CANCELLED"],
  SECURITY_REVIEW: ["UNDER_REVIEW", "APPROVED", "REJECTED", "CANCELLED"],
  APPROVED: ["COMPLETED", "REJECTED"],
};

type AnyReq = {
  id: string; reference: string; accountId: string; userId: string; amount: Prisma.Decimal; currency: string;
  status: RequestStatus; completedTxId: string | null;
};

const table = (db: Tx | typeof prisma, kind: Kind) => (kind === "deposit" ? db.depositRequest : db.withdrawalRequest) as unknown as {
  findUnique(a: object): Promise<AnyReq | null>;
  update(a: object): Promise<AnyReq>;
  updateMany(a: object): Promise<{ count: number }>;
};
const fk = (kind: Kind, id: string) => (kind === "deposit" ? { depositRequestId: id } : { withdrawalRequestId: id });

async function event(db: Tx, kind: Kind, req: AnyReq, actor: { id: string; role: string }, from: RequestStatus | null, to: RequestStatus, note?: string | null) {
  await db.requestEvent.create({ data: { ...fk(kind, req.id), actorId: actor.id, actorRole: actor.role, fromStatus: from, toStatus: to, note: note || null } });
}

async function lockAccount(t: Tx, accountId: string) {
  await t.$queryRaw`SELECT id FROM "ClientAccount" WHERE id = ${accountId} FOR UPDATE`;
}

type AccountControls = {
  status: string; isDemo: boolean; depositEnabled: boolean; withdrawalEnabled: boolean;
  securityReviewRequired: boolean; securityReviewDoneAt: Date | null; restrictionUntil: Date | null;
};

/** Enforces the per-account financial permissions & security controls before a request may proceed.
 *  Login and read access are unaffected by these — only submitting new requests is gated. */
export function assertCanRequest(acc: AccountControls, kind: Kind) {
  if (acc.status === "SUSPENDED") throw new ApiError(403, "account_suspended");
  if (acc.status === "RESTRICTED") throw new ApiError(403, "account_restricted");
  if (acc.status !== "ACTIVE") throw new ApiError(409, "account_not_active");
  if (acc.restrictionUntil && acc.restrictionUntil.getTime() > Date.now()) throw new ApiError(403, "account_restricted");
  if (acc.securityReviewRequired && !acc.securityReviewDoneAt) throw new ApiError(403, "security_review_required");
  if (kind === "deposit" && !acc.depositEnabled) throw new ApiError(403, "deposit_disabled");
  if (kind === "withdrawal" && !acc.withdrawalEnabled) throw new ApiError(403, "withdrawal_disabled");
}

export type Quote = { amount: string; feeFixed: string; feePercent: string; fee: string; net: string; min: string | null; max: string | null; reviewMinHours: number; reviewMaxHours: number };

/** Computes the fee, net amount and limits for a request — used for the client summary and validated on create. */
export async function quoteRequest(kind: Kind, amount: Prisma.Decimal, method: { minAmount: Prisma.Decimal | null; maxAmount: Prisma.Decimal | null; feeFixed: Prisma.Decimal | null; feePercent: Prisma.Decimal | null }): Promise<Quote> {
  const reqCfg = await getSetting("requests");
  const fixed = method.feeFixed ?? new Prisma.Decimal(0);
  const pct = method.feePercent ?? new Prisma.Decimal(0);
  const fee = fixed.add(amount.mul(pct).div(100)).toDecimalPlaces(4);
  const net = amount.sub(fee).toDecimalPlaces(4); // fee reduces what the client receives/is credited
  return {
    amount: amount.toFixed(2), feeFixed: fixed.toFixed(2), feePercent: pct.toFixed(2), fee: fee.toFixed(2),
    net: net.toFixed(2), min: method.minAmount?.toFixed(2) ?? null, max: method.maxAmount?.toFixed(2) ?? null,
    reviewMinHours: kind === "deposit" ? reqCfg.depositReviewMinHours : reqCfg.withdrawalReviewMinHours,
    reviewMaxHours: kind === "deposit" ? reqCfg.depositReviewMaxHours : reqCfg.withdrawalReviewMaxHours,
  };
}

export type CreateResult = { request: AnyReq; otp: { code: string; expiresAt: Date; maxAttempts: number; length: number; resendSeconds: number }; email: string; locale: string };

/** Creates a request in AWAITING_VERIFICATION and issues an email OTP bound to it.
 *  The returned `otp.code` is for the route to e-mail; it is never stored or returned to the client. */
export async function createRequest(ctx: ReqCtx, kind: Kind, input: {
  accountId: string; amount: Prisma.Decimal; paymentMethodId: string; note?: string; destination?: string; documentIds?: string[];
}): Promise<CreateResult> {
  return prisma.$transaction(async (t) => {
    const acc = await t.clientAccount.findFirst({ where: { id: input.accountId, userId: ctx.user.id } });
    if (!acc) throw new ApiError(404, "not_found");
    assertCanRequest(acc, kind);
    const pm = await t.paymentMethod.findUnique({ where: { id: input.paymentMethodId } });
    if (!pm || !pm.isActive || !(kind === "deposit" ? pm.depositEnabled : pm.withdrawalEnabled)) throw new ApiError(422, "payment_method_unavailable");
    if (pm.minAmount && input.amount.lt(pm.minAmount)) throw new ApiError(422, "amount_below_min", { min: pm.minAmount.toFixed(2) });
    if (pm.maxAmount && input.amount.gt(pm.maxAmount)) throw new ApiError(422, "amount_above_max", { max: pm.maxAmount.toFixed(2) });
    await lockAccount(t, acc.id);
    const openWhere = { userId: ctx.user.id, status: { in: OPEN } };
    const open = kind === "deposit" ? await t.depositRequest.count({ where: openWhere }) : await t.withdrawalRequest.count({ where: openWhere });
    if (open >= 5) throw new ApiError(429, "too_many_open_requests");
    const base = { reference: newReference(kind === "deposit" ? "DR" : "WR"), accountId: acc.id, userId: ctx.user.id, amount: input.amount, currency: acc.currency, paymentMethodId: pm.id, clientNote: input.note || null, status: "AWAITING_VERIFICATION" as RequestStatus };
    let req: AnyReq;
    if (kind === "withdrawal") {
      if (!input.destination?.trim()) throw new ApiError(422, "destination_required");
      const available = (await balanceAt(t, acc.id)).sub(await withdrawalHold(t, acc.id));
      if (available.lt(input.amount)) throw new ApiError(409, "insufficient_balance");
      req = await t.withdrawalRequest.create({ data: { ...base, destinationDetails: input.destination.trim() } });
    } else {
      req = await t.depositRequest.create({ data: base });
    }
    if (input.documentIds?.length) {
      const n = await t.financialDocument.updateMany({
        where: { id: { in: input.documentIds }, uploadedById: ctx.user.id, transactionId: null, depositRequestId: null, withdrawalRequestId: null },
        data: fk(kind, req.id),
      });
      if (n.count !== input.documentIds.length) throw new ApiError(422, "document_invalid");
    }
    const { code, challenge, cfg } = await issueChallenge(t, { userId: ctx.user.id, accountId: acc.id, kind, amount: req.amount, currency: req.currency, requestId: req.id });
    await event(t, kind, req, { id: ctx.user.id, role: "CLIENT" }, null, "AWAITING_VERIFICATION", input.note);
    await audit(ctx, { action: `${kind}_request.created`, entityType: kind === "deposit" ? "DepositRequest" : "WithdrawalRequest", entityId: req.id, after: { reference: req.reference, status: req.status, amount: req.amount } }, t);
    return { request: req, otp: { code, expiresAt: challenge.expiresAt, maxAttempts: challenge.maxAttempts, length: cfg.length, resendSeconds: cfg.resendSeconds }, email: ctx.user.email, locale: ctx.user.locale ?? "ar" };
  });
}

/** Verifies the email OTP; on success the request moves to PENDING and becomes visible to staff. */
export async function verifyRequestOtp(ctx: ReqCtx, kind: Kind, id: string, code: unknown) {
  return prisma.$transaction(async (t) => {
    const req = await table(t, kind).findUnique({ where: { id } });
    if (!req || req.userId !== ctx.user.id) throw new ApiError(404, "not_found");
    if (req.status !== "AWAITING_VERIFICATION") throw new ApiError(409, "not_awaiting_verification");
    await lockAccount(t, req.accountId);
    const acc = await t.clientAccount.findUniqueOrThrow({ where: { id: req.accountId } });
    assertCanRequest(acc, kind); // re-check: controls may have changed since submission
    await verifyChallenge(t, kind, id, code); // throws otp_invalid / otp_expired / otp_too_many_attempts
    const upd = await table(t, kind).update({ where: { id }, data: { status: "PENDING" } });
    await event(t, kind, req, { id: ctx.user.id, role: "CLIENT" }, "AWAITING_VERIFICATION", "PENDING", "Email verification passed");
    await audit(ctx, { action: `${kind}_request.verified`, entityType: kind === "deposit" ? "DepositRequest" : "WithdrawalRequest", entityId: id, after: { status: "PENDING" } }, t);
    await notify(req.userId, kind === "deposit" ? "DEPOSIT" : "WITHDRAWAL",
      { ar: kind === "deposit" ? "تم استلام طلب الإيداع" : "تم استلام طلب السحب", en: kind === "deposit" ? "Deposit request received" : "Withdrawal request received" },
      { ar: `الطلب ${req.reference} قيد المراجعة. لن يتغير رصيدك حتى يتم التنفيذ.`, en: `Request ${req.reference} is under review. Your balance changes only when it is executed.` }, t);
    return upd;
  });
}

/** Issues a new OTP for a request awaiting verification, respecting the resend cool-down. */
export async function resendRequestOtp(ctx: ReqCtx, kind: Kind, id: string) {
  const cfg = await getSetting("otp");
  return prisma.$transaction(async (t) => {
    const req = await table(t, kind).findUnique({ where: { id } });
    if (!req || req.userId !== ctx.user.id) throw new ApiError(404, "not_found");
    if (req.status !== "AWAITING_VERIFICATION") throw new ApiError(409, "not_awaiting_verification");
    const last = await latestChallenge(t, kind, id);
    if (last) {
      const wait = resendWaitMs(last.lastSentAt, cfg.resendSeconds);
      if (wait > 0) throw new ApiError(429, "otp_resend_too_soon", { retryAfterSeconds: Math.ceil(wait / 1000) });
    }
    const { code, challenge } = await issueChallenge(t, { userId: ctx.user.id, accountId: req.accountId, kind, amount: req.amount, currency: req.currency, requestId: req.id });
    await audit(ctx, { action: `${kind}_request.otp_resent`, entityType: kind === "deposit" ? "DepositRequest" : "WithdrawalRequest", entityId: id }, t);
    return { request: req, otp: { code, expiresAt: challenge.expiresAt, maxAttempts: challenge.maxAttempts, length: cfg.length, resendSeconds: cfg.resendSeconds }, email: ctx.user.email, locale: ctx.user.locale ?? "ar" };
  });
}

/** Client actions on their own request: cancel, or reply when information was requested. */
export async function clientAction(ctx: ReqCtx, kind: Kind, id: string, action: "cancel" | "reply", note: string, documentIds: string[] = []) {
  return prisma.$transaction(async (t) => {
    const req = await table(t, kind).findUnique({ where: { id } });
    if (!req || req.userId !== ctx.user.id) throw new ApiError(404, "not_found");
    await lockAccount(t, req.accountId);
    const fresh = (await table(t, kind).findUnique({ where: { id } }))!;
    if (action === "cancel") {
      if (!["AWAITING_VERIFICATION", "PENDING", "UNDER_REVIEW", "ADDITIONAL_INFO"].includes(fresh.status)) throw new ApiError(409, "cannot_cancel");
      const upd = await table(t, kind).update({ where: { id }, data: { status: "CANCELLED" } });
      await t.otpChallenge.updateMany({ where: { ...fk(kind, id), consumedAt: null, canceledAt: null }, data: { canceledAt: new Date() } });
      await event(t, kind, fresh, { id: ctx.user.id, role: "CLIENT" }, fresh.status, "CANCELLED", note);
      await audit(ctx, { action: `${kind}_request.cancelled`, entityType: kind === "deposit" ? "DepositRequest" : "WithdrawalRequest", entityId: id, after: { status: "CANCELLED" } }, t);
      return upd;
    }
    // reply to an information request
    if (fresh.status !== "ADDITIONAL_INFO" && fresh.status !== "UNDER_REVIEW" && fresh.status !== "PENDING") throw new ApiError(409, "request_closed");
    if (!note.trim() && documentIds.length === 0) throw new ApiError(422, "note_required");
    if (documentIds.length) {
      const n = await t.financialDocument.updateMany({
        where: { id: { in: documentIds }, uploadedById: ctx.user.id, transactionId: null, depositRequestId: null, withdrawalRequestId: null },
        data: fk(kind, id),
      });
      if (n.count !== documentIds.length) throw new ApiError(422, "document_invalid");
    }
    const to: RequestStatus = fresh.status === "ADDITIONAL_INFO" ? "UNDER_REVIEW" : fresh.status;
    const upd = await table(t, kind).update({ where: { id }, data: { status: to, infoRequest: null } });
    await event(t, kind, fresh, { id: ctx.user.id, role: "CLIENT" }, fresh.status, to, `Client reply: ${note}`.slice(0, 2000));
    return upd;
  });
}

/** Staff transitions. `execute` records the ledger entry (the only step that changes a balance). */
export async function staffAction(ctx: ReqCtx, kind: Kind, id: string, action: "review" | "info" | "security" | "approve" | "reject" | "execute", input: {
  note?: string; externalReference?: string; occurredAt?: Date; documentIds?: string[];
}) {
  return prisma.$transaction(async (t) => {
    const r0 = await table(t, kind).findUnique({ where: { id } });
    if (!r0) throw new ApiError(404, "not_found");
    if (r0.status === "AWAITING_VERIFICATION") throw new ApiError(409, "awaiting_client_verification");
    await lockAccount(t, r0.accountId);
    const req = (await table(t, kind).findUnique({ where: { id } }))!;
    const actor = { id: ctx.user.id, role: ctx.user.roleKey };
    const to: RequestStatus = { review: "UNDER_REVIEW", info: "ADDITIONAL_INFO", security: "SECURITY_REVIEW", approve: "APPROVED", reject: "REJECTED", execute: "COMPLETED" }[action] as RequestStatus;
    if (action === "info") {
      if (!NEXT[req.status]?.includes("ADDITIONAL_INFO")) throw new ApiError(409, "invalid_transition");
      if (!input.note?.trim()) throw new ApiError(422, "note_required");
      await table(t, kind).update({ where: { id }, data: { status: "ADDITIONAL_INFO", infoRequest: input.note } });
    } else {
      if (!NEXT[req.status]?.includes(to)) throw new ApiError(409, "invalid_transition");
      if (action === "reject" && !input.note?.trim()) throw new ApiError(422, "reason_required");
      if (action === "execute") {
        if (req.completedTxId) throw new ApiError(409, "already_executed");
        // Real money movement must be documented: an external reference, or a document on the request / execution.
        const acc = await t.clientAccount.findUniqueOrThrow({ where: { id: req.accountId } });
        const reqDocs = await t.financialDocument.count({ where: fk(kind, req.id) });
        if (!acc.isDemo && !input.externalReference?.trim() && reqDocs === 0 && !(input.documentIds?.length)) throw new ApiError(422, "evidence_required");
        const { tx } = await createTransaction(ctx, {
          accountId: req.accountId, type: kind === "deposit" ? "DEPOSIT" : "WITHDRAWAL", amount: req.amount, currency: req.currency,
          occurredAt: input.occurredAt ?? new Date(), description: `${kind === "deposit" ? "Deposit" : "Withdrawal"} request ${req.reference}`,
          externalReference: input.externalReference || null, documentIds: input.documentIds, adminNotes: input.note || null,
          source: kind === "deposit" ? "DEPOSIT_REQUEST" : "WITHDRAWAL_REQUEST", idempotencyKey: `req:${req.id}`,
        }, t);
        await table(t, kind).update({ where: { id }, data: { completedTxId: tx.id } });
        if (tx.status === "POSTED") await completeLinkedRequest(t, ctx, tx.id, tx.source, req.userId);
        else await event(t, kind, req, actor, req.status, req.status, `Ledger entry ${tx.reference} awaits second approval`);
        await audit(ctx, { action: `${kind}_request.executed`, entityType: kind === "deposit" ? "DepositRequest" : "WithdrawalRequest", entityId: id, before: req, after: { completedTxId: tx.id, txStatus: tx.status }, relatedIds: [tx.id] }, t);
        return { ...req, completedTxId: tx.id, txStatus: tx.status };
      }
      await table(t, kind).update({ where: { id }, data: { status: to, ...(action === "reject" ? { rejectionReason: input.note } : {}) } });
    }
    await event(t, kind, req, actor, req.status, to, input.note);
    await audit(ctx, { action: `${kind}_request.${action}`, entityType: kind === "deposit" ? "DepositRequest" : "WithdrawalRequest", entityId: id, before: req, after: { status: to, note: input.note } }, t);
    const lab = REQ_STATUS_LABELS[to];
    await notify(req.userId, kind === "deposit" ? "DEPOSIT" : "WITHDRAWAL",
      action === "info" ? { ar: "مطلوب معلومات إضافية", en: "More information needed" } : { ar: `تحديث الطلب: ${lab.ar}`, en: `Request update: ${lab.en}` },
      { ar: `الطلب ${req.reference}${input.note ? ` — ${input.note}` : ""}`, en: `Request ${req.reference}${input.note ? ` — ${input.note}` : ""}` }, t);
    return { ...req, status: to };
  }, { timeout: 20_000 });
}

export async function listRequests(where: { userId?: string; status?: RequestStatus; isDemo?: boolean; kind?: Kind; excludeAwaiting?: boolean }, take = 50) {
  const w = {
    ...(where.userId ? { userId: where.userId } : {}),
    ...(where.status ? { status: where.status } : {}),
    ...(where.excludeAwaiting ? { status: { not: "AWAITING_VERIFICATION" as RequestStatus } } : {}),
    ...(where.isDemo === false ? { account: { isDemo: false } } : {}),
  };
  const inc = { documents: { select: { id: true, originalName: true, mimeType: true } }, events: { orderBy: { createdAt: "asc" as const } }, account: { select: { accountNumber: true, isDemo: true, user: { select: { fullName: true, email: true } } } }, otpChallenges: { orderBy: { createdAt: "desc" as const }, take: 1, select: { consumedAt: true, sendCount: true, attempts: true, expiresAt: true, createdAt: true } } };
  const wantD = where.kind !== "withdrawal";
  const wantW = where.kind !== "deposit";
  const [d, w2, methods] = await Promise.all([
    wantD ? prisma.depositRequest.findMany({ where: w, include: inc, orderBy: { createdAt: "desc" }, take }) : Promise.resolve([]),
    wantW ? prisma.withdrawalRequest.findMany({ where: w, include: inc, orderBy: { createdAt: "desc" }, take }) : Promise.resolve([]),
    prisma.paymentMethod.findMany({ select: { id: true, nameAr: true, nameEn: true } }),
  ]);
  const pm = new Map(methods.map((m) => [m.id, m]));
  const otpOf = (r: { otpChallenges: { consumedAt: Date | null; sendCount: number; attempts: number }[] }) => {
    const c = r.otpChallenges[0];
    return c ? { verified: !!c.consumedAt, sendCount: c.sendCount, attempts: c.attempts } : { verified: false, sendCount: 0, attempts: 0 };
  };
  return [...d.map((r) => ({ ...r, kind: "deposit" as const, destinationDetails: null as string | null })), ...w2.map((r) => ({ ...r, kind: "withdrawal" as const }))]
    .map((r) => ({ ...r, amount: r.amount.toFixed(2), method: r.paymentMethodId ? pm.get(r.paymentMethodId) ?? null : null, otp: otpOf(r), otpChallenges: undefined }))
    .sort((a, b) => +b.createdAt - +a.createdAt);
}
