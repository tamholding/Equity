// Write side of the ledger. Every balance-changing action is a new row; posted
// rows are never edited (a database trigger enforces it). Corrections are
// reversals or adjustments linked to the original, with a reason.
import { Prisma, TxSource, TxType } from "@prisma/client";
import { prisma, Tx } from "./db";
import { ApiError } from "./http";
import { audit } from "./audit";
import { notify } from "./notify";
import { getSetting } from "./settings";
import { balanceAt, rebuildHistory, withdrawalHold } from "./ledger-query";
import { D, Direction, EVIDENCE_REQUIRED, NATURAL_DIRECTION, TxTypeKey } from "./ledger-math";
import { zonedYmd } from "./periods";
import { randomToken } from "./auth/crypto";
import type { ReqCtx } from "./auth/guard";
import { TX_LABELS } from "./labels";

export function newReference(prefix: string) {
  const d = new Date().toISOString().slice(0, 10).replace(/-/g, "");
  return `${prefix}-${d}-${randomToken(6).replace(/[-_]/g, "0").slice(0, 7).toUpperCase()}`;
}

async function lockAccount(db: Tx, accountId: string) {
  await db.$queryRaw`SELECT id FROM "ClientAccount" WHERE id = ${accountId} FOR UPDATE`;
}

export type NewTxInput = {
  accountId: string;
  type: TxTypeKey;
  direction?: Direction;
  amount: Prisma.Decimal;
  currency: string;
  occurredAt: Date;
  description: string;
  externalReference?: string | null;
  relatedId?: string | null;
  reason?: string | null;
  adminNotes?: string | null;
  documentIds?: string[];
  idempotencyKey?: string | null;
  source?: TxSource;
};

/** Outflows that must not take a real account below zero. Losses and fees can (negative balance). */
const NEEDS_FUNDS: TxTypeKey[] = ["WITHDRAWAL", "BALANCE_DEBIT"];

async function postEffects(db: Tx, ctx: ReqCtx | null, txId: string) {
  const tx = await db.financialTransaction.findUniqueOrThrow({ where: { id: txId }, include: { account: true } });
  const tz = (await getSetting("system")).timezone;
  await rebuildHistory(db, tx.accountId, tz, zonedYmd(tx.occurredAt, tz));
  const label = TX_LABELS[tx.type];
  const sign = tx.direction === "CREDIT" ? "+" : "−";
  await notify(tx.account.userId, "TRANSACTION",
    { ar: `عملية جديدة: ${label.ar}`, en: `New transaction: ${label.en}` },
    {
      ar: `${sign}${tx.amount.toFixed(2)} ${tx.currency} — المرجع ${tx.reference}`,
      en: `${sign}${tx.amount.toFixed(2)} ${tx.currency} — reference ${tx.reference}`,
    }, db);
  if (tx.source === "DEPOSIT_REQUEST" || tx.source === "WITHDRAWAL_REQUEST") {
    await completeLinkedRequest(db, ctx, tx.id, tx.source, tx.account.userId);
  }
}

export async function completeLinkedRequest(db: Tx, ctx: ReqCtx | null, txId: string, source: TxSource, userId: string) {
  const isDep = source === "DEPOSIT_REQUEST";
  const req = isDep
    ? await db.depositRequest.findUnique({ where: { completedTxId: txId } })
    : await db.withdrawalRequest.findUnique({ where: { completedTxId: txId } });
  if (!req || req.status === "COMPLETED") return;
  if (isDep) await db.depositRequest.update({ where: { id: req.id }, data: { status: "COMPLETED" } });
  else await db.withdrawalRequest.update({ where: { id: req.id }, data: { status: "COMPLETED" } });
  await db.requestEvent.create({
    data: {
      ...(isDep ? { depositRequestId: req.id } : { withdrawalRequestId: req.id }),
      actorId: ctx?.user.id ?? "system", actorRole: ctx?.user.roleKey ?? "SYSTEM",
      fromStatus: req.status, toStatus: "COMPLETED", note: `Ledger entry posted (${txId})`,
    },
  });
  await notify(userId, isDep ? "DEPOSIT" : "WITHDRAWAL",
    isDep ? { ar: "تم تنفيذ الإيداع", en: "Deposit completed" } : { ar: "تم تنفيذ السحب", en: "Withdrawal completed" },
    { ar: `الطلب ${req.reference} مكتمل.`, en: `Request ${req.reference} is completed.` }, db);
}

/**
 * Records a transaction. Below the dual-approval threshold it posts at once;
 * at or above it, it waits for a second staff member with transactions.approve.
 */
export async function createTransaction(ctx: ReqCtx | null, input: NewTxInput, db?: Tx) {
  const run = async (t: Tx) => {
    const account = await t.clientAccount.findUnique({ where: { id: input.accountId } });
    if (!account) throw new ApiError(404, "account_not_found");
    if (account.status === "CLOSED") throw new ApiError(409, "account_closed");
    if (input.currency !== account.currency) throw new ApiError(422, "currency_mismatch");
    if (input.occurredAt.getTime() > Date.now() + 5 * 60_000) throw new ApiError(422, "occurred_in_future");
    const source = input.source ?? "ADMIN_MANUAL";
    if (source === "DEMO_SEED" && !account.isDemo) throw new ApiError(422, "demo_source_on_real_account");

    let direction = NATURAL_DIRECTION[input.type];
    let effectiveType: TxTypeKey = input.type;
    let related = null as null | { id: string; effectiveType: TxType; accountId: string };
    if (input.relatedId) {
      related = await t.financialTransaction.findUnique({
        where: { id: input.relatedId }, select: { id: true, effectiveType: true, accountId: true },
      });
      if (!related || related.accountId !== account.id) throw new ApiError(422, "related_tx_invalid");
    }
    if (input.type === "ADJUSTMENT") {
      if (!input.direction) throw new ApiError(422, "direction_required");
      if (!input.reason?.trim()) throw new ApiError(422, "reason_required");
      direction = input.direction;
      if (related) effectiveType = related.effectiveType as TxTypeKey;
    }
    if (!direction) throw new ApiError(422, "invalid_type");
    if (input.type === "OPENING_BALANCE") {
      const exists = await t.financialTransaction.count({
        where: { accountId: account.id, type: "OPENING_BALANCE", status: { not: "REJECTED" } },
      });
      if (exists) throw new ApiError(409, "opening_balance_exists");
    }
    const docIds = input.documentIds ?? [];
    if (!account.isDemo && EVIDENCE_REQUIRED.includes(input.type) && source === "ADMIN_MANUAL"
      && !input.externalReference?.trim() && docIds.length === 0) {
      throw new ApiError(422, "evidence_required");
    }
    if (input.idempotencyKey) {
      const dup = await t.financialTransaction.findUnique({ where: { idempotencyKey: input.idempotencyKey } });
      if (dup) return { tx: dup, duplicate: true };
    }

    await lockAccount(t, account.id);
    const threshold = D((await getSetting("system")).dualApprovalThreshold || "0");
    const needsApproval = ctx !== null && source !== "DEMO_SEED" && threshold.gt(0) && input.amount.gte(threshold);
    if (direction === "DEBIT" && NEEDS_FUNDS.includes(input.type) && !needsApproval) {
      const bal = await balanceAt(t, account.id);
      const hold = source === "WITHDRAWAL_REQUEST" ? D(0) : await withdrawalHold(t, account.id);
      if (bal.sub(hold).lt(input.amount)) throw new ApiError(409, "insufficient_balance");
    }

    const tx = await t.financialTransaction.create({
      data: {
        reference: newReference("TX"),
        accountId: account.id,
        type: input.type,
        effectiveType,
        direction,
        amount: input.amount,
        currency: account.currency,
        status: needsApproval ? "PENDING_APPROVAL" : "POSTED",
        postedAt: needsApproval ? null : new Date(),
        occurredAt: input.occurredAt,
        description: input.description,
        source,
        externalReference: input.externalReference?.trim() || null,
        idempotencyKey: input.idempotencyKey || null,
        relatedId: related?.id ?? null,
        isDemo: account.isDemo,
        adminNotes: input.adminNotes || null,
        createdById: ctx?.user.id ?? null,
      },
    });
    if (docIds.length) {
      const n = await t.financialDocument.updateMany({
        where: { id: { in: docIds }, transactionId: null, depositRequestId: null, withdrawalRequestId: null },
        data: { transactionId: tx.id },
      });
      if (n.count !== docIds.length) throw new ApiError(422, "document_invalid");
    }
    if (input.type === "ADJUSTMENT" && related) {
      await t.financialAdjustment.create({
        data: { kind: "CORRECTION", originalTxId: related.id, correctionTxId: tx.id, reason: input.reason!, createdById: ctx?.user.id ?? "system" },
      });
    }
    if (ctx) {
      await audit(ctx, {
        action: needsApproval ? "transaction.created_pending" : "transaction.posted",
        entityType: "FinancialTransaction", entityId: tx.id, after: tx, reason: input.reason ?? null,
        relatedIds: [account.id, ...(related ? [related.id] : [])],
      }, t);
    }
    if (!needsApproval) await postEffects(t, ctx, tx.id);
    return { tx, duplicate: false };
  };
  return db ? run(db) : prisma.$transaction(run, { isolationLevel: "ReadCommitted", timeout: 20_000 });
}

/** Second-person approval (maker–checker). */
export async function approveTransaction(ctx: ReqCtx, id: string) {
  return prisma.$transaction(async (t) => {
    const tx = await t.financialTransaction.findUnique({ where: { id } });
    if (!tx) throw new ApiError(404, "not_found");
    await lockAccount(t, tx.accountId);
    const fresh = await t.financialTransaction.findUniqueOrThrow({ where: { id } });
    if (fresh.status !== "PENDING_APPROVAL") throw new ApiError(409, "not_pending");
    if (fresh.createdById === ctx.user.id) throw new ApiError(403, "maker_cannot_approve");
    if (fresh.direction === "DEBIT" && NEEDS_FUNDS.includes(fresh.type as TxTypeKey)) {
      const bal = await balanceAt(t, fresh.accountId);
      const hold = fresh.source === "WITHDRAWAL_REQUEST" ? D(0) : await withdrawalHold(t, fresh.accountId);
      if (bal.sub(hold).lt(fresh.amount)) throw new ApiError(409, "insufficient_balance");
    }
    const posted = await t.financialTransaction.update({
      where: { id }, data: { status: "POSTED", postedAt: new Date(), approvedById: ctx.user.id },
    });
    await audit(ctx, { action: "transaction.approved", entityType: "FinancialTransaction", entityId: id, before: fresh, after: posted, relatedIds: [fresh.accountId] }, t);
    await postEffects(t, ctx, id);
    return posted;
  }, { timeout: 20_000 });
}

export async function rejectTransaction(ctx: ReqCtx, id: string, reason: string) {
  return prisma.$transaction(async (t) => {
    const tx = await t.financialTransaction.findUnique({ where: { id } });
    if (!tx || tx.status !== "PENDING_APPROVAL") throw new ApiError(409, "not_pending");
    const updated = await t.financialTransaction.update({
      where: { id }, data: { status: "REJECTED", rejectedById: ctx.user.id, rejectionReason: reason },
    });
    if (tx.source === "DEPOSIT_REQUEST") {
      await t.depositRequest.updateMany({ where: { completedTxId: id }, data: { completedTxId: null } });
    } else if (tx.source === "WITHDRAWAL_REQUEST") {
      await t.withdrawalRequest.updateMany({ where: { completedTxId: id }, data: { completedTxId: null } });
    }
    await audit(ctx, { action: "transaction.rejected", entityType: "FinancialTransaction", entityId: id, before: tx, after: updated, reason, relatedIds: [tx.accountId] }, t);
    return updated;
  });
}

/** Full reversal: a new opposite entry counted in the original's category. */
export async function reverseTransaction(ctx: ReqCtx, id: string, reason: string, occurredAt?: Date) {
  return prisma.$transaction(async (t) => {
    const orig = await t.financialTransaction.findUnique({ where: { id } });
    if (!orig) throw new ApiError(404, "not_found");
    if (orig.status !== "POSTED") throw new ApiError(409, "only_posted_can_be_reversed");
    if (orig.type === "REVERSAL") throw new ApiError(409, "cannot_reverse_reversal");
    await lockAccount(t, orig.accountId);
    const already = await t.financialAdjustment.findFirst({
      where: { originalTxId: id, kind: "REVERSAL", correctionTx: { status: { not: "REJECTED" } } },
    });
    if (already) throw new ApiError(409, "already_reversed");
    const threshold = D((await getSetting("system")).dualApprovalThreshold || "0");
    const needsApproval = threshold.gt(0) && orig.amount.gte(threshold);
    const rev = await t.financialTransaction.create({
      data: {
        reference: newReference("RV"), accountId: orig.accountId, type: "REVERSAL",
        effectiveType: orig.effectiveType, direction: orig.direction === "CREDIT" ? "DEBIT" : "CREDIT",
        amount: orig.amount, currency: orig.currency,
        status: needsApproval ? "PENDING_APPROVAL" : "POSTED", postedAt: needsApproval ? null : new Date(),
        occurredAt: occurredAt ?? new Date(), description: `Reversal of ${orig.reference}: ${reason}`,
        source: "CORRECTION", relatedId: orig.id, isDemo: orig.isDemo, createdById: ctx.user.id,
      },
    });
    await t.financialAdjustment.create({
      data: { kind: "REVERSAL", originalTxId: orig.id, correctionTxId: rev.id, reason, createdById: ctx.user.id },
    });
    await audit(ctx, { action: "transaction.reversed", entityType: "FinancialTransaction", entityId: rev.id, before: orig, after: rev, reason, relatedIds: [orig.id, orig.accountId] }, t);
    if (!needsApproval) await postEffects(t, ctx, rev.id);
    return rev;
  }, { timeout: 20_000 });
}
