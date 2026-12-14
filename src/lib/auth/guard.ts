import { NextRequest } from "next/server";
import { prisma } from "../db";
import { ApiError, clientIp, userAgent } from "../http";
import { AuthContext, getAuth } from "./session";
import { verifyTotp } from "./totp";

export type ReqCtx = AuthContext & { ip: string; ua: string };

/** Any fully signed-in user (2FA passed when enabled). */
export async function requireUser(req: NextRequest): Promise<ReqCtx> {
  const auth = await getAuth();
  if (!auth) throw new ApiError(401, "unauthenticated");
  if (auth.user.totpEnabled && !auth.twoFactorPassed) throw new ApiError(401, "two_factor_required");
  if (auth.user.status !== "ACTIVE") throw new ApiError(403, "account_not_active");
  return { ...auth, ip: clientIp(req), ua: userAgent(req) };
}

export async function requireClient(req: NextRequest): Promise<ReqCtx> {
  const ctx = await requireUser(req);
  if (ctx.user.kind !== "CLIENT") throw new ApiError(403, "clients_only");
  return ctx;
}

/**
 * Staff with a permission. Two-factor authentication is mandatory for staff:
 * a staff member who has not enrolled may only reach the enrolment endpoints.
 */
export async function requireStaff(req: NextRequest, ...perms: string[]): Promise<ReqCtx> {
  const ctx = await requireUser(req);
  if (ctx.user.kind !== "STAFF") throw new ApiError(403, "staff_only");
  if (!ctx.user.totpEnabled) throw new ApiError(403, "two_factor_setup_required");
  for (const p of perms) if (!ctx.permissions.has(p)) throw new ApiError(403, "forbidden", { permission: p });
  return ctx;
}

export function can(ctx: ReqCtx | AuthContext, perm: string) {
  return ctx.permissions.has(perm);
}

const STEP_UP_WINDOW_MS = 5 * 60_000;

/**
 * Re-confirmation for sensitive financial actions: a fresh TOTP code, or one
 * given in the last 5 minutes on this session.
 */
export async function requireStepUp(ctx: ReqCtx, code: unknown) {
  if (ctx.stepUpAt && Date.now() - ctx.stepUpAt.getTime() < STEP_UP_WINDOW_MS) return;
  const user = await prisma.user.findUniqueOrThrow({ where: { id: ctx.user.id }, select: { totpSecretEnc: true } });
  if (!verifyTotp(user.totpSecretEnc, code)) throw new ApiError(403, "step_up_required");
  const now = new Date();
  await prisma.loginSession.update({ where: { id: ctx.sessionId }, data: { stepUpAt: now } });
  ctx.stepUpAt = now;
}
