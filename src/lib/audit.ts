import { Prisma } from "@prisma/client";
import { prisma, Tx } from "./db";
import type { ReqCtx } from "./auth/guard";

type AuditInput = {
  action: string;
  entityType: string;
  entityId?: string | null;
  before?: unknown;
  after?: unknown;
  reason?: string | null;
  relatedIds?: string[];
};

/** JSON-safe copy: Decimals and dates to strings, secrets removed. */
export function snapshot(v: unknown): Prisma.InputJsonValue | undefined {
  if (v === undefined || v === null) return undefined;
  return JSON.parse(
    JSON.stringify(v, (k, val) =>
      ["passwordHash", "totpSecretEnc", "recoveryCodes", "tokenHash"].includes(k)
        ? undefined
        : typeof val === "bigint"
          ? val.toString()
          : val,
    ),
  );
}

/** Appends to the audit log (append-only; the table rejects UPDATE/DELETE). */
export async function audit(ctx: ReqCtx | null, input: AuditInput, db: Tx | typeof prisma = prisma) {
  await db.auditLog.create({
    data: {
      actorId: ctx?.user.id ?? null,
      actorEmail: ctx?.user.email ?? null,
      action: input.action,
      entityType: input.entityType,
      entityId: input.entityId ?? null,
      before: snapshot(input.before),
      after: snapshot(input.after),
      reason: input.reason ?? null,
      ip: ctx?.ip ?? null,
      userAgent: ctx?.ua ?? null,
      relatedIds: input.relatedIds ?? [],
    },
  });
}

export async function securityEvent(input: {
  type: string; userId?: string | null; email?: string | null; ip?: string; userAgent?: string; meta?: unknown;
}) {
  await prisma.securityEvent.create({
    data: {
      type: input.type,
      userId: input.userId ?? null,
      email: input.email ?? null,
      ip: input.ip ?? null,
      userAgent: input.userAgent ?? null,
      meta: snapshot(input.meta),
    },
  });
}
