import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { ApiError, clientIp, json, readJson, route, userAgent } from "@/lib/http";
import { getAuth } from "@/lib/auth/session";
import { newRecoveryCodes, verifyTotp } from "@/lib/auth/totp";
import { audit, securityEvent } from "@/lib/audit";
import { notify } from "@/lib/notify";
import { rateLimit } from "@/lib/rate-limit";

/** Confirms enrolment with a code from the app; returns recovery codes once. */
export const POST = route(async (req: NextRequest) => {
  const auth = await getAuth();
  if (!auth || auth.user.totpEnabled) throw new ApiError(401, "unauthenticated");
  rateLimit(`2fa-enable:${auth.user.id}`, 10, 10 * 60_000);
  const { code } = await readJson(req, z.object({ code: z.string().trim().max(10) }));
  const user = await prisma.user.findUniqueOrThrow({ where: { id: auth.user.id } });
  if (!verifyTotp(user.totpSecretEnc, code)) throw new ApiError(422, "invalid_code");
  const { codes, hashes } = newRecoveryCodes();
  await prisma.user.update({ where: { id: user.id }, data: { totpEnabledAt: new Date(), recoveryCodes: hashes } });
  await prisma.loginSession.update({ where: { id: auth.sessionId }, data: { twoFactorPassed: true, stepUpAt: new Date() } });
  const ctx = { ...auth, ip: clientIp(req), ua: userAgent(req) };
  await securityEvent({ type: "TWO_FACTOR_ENABLED", userId: user.id, email: user.email, ip: ctx.ip, userAgent: ctx.ua });
  await audit(ctx, { action: "user.2fa_enabled", entityType: "User", entityId: user.id });
  await notify(user.id, "SECURITY", { ar: "تم تفعيل التحقق بخطوتين", en: "Two-factor authentication enabled" },
    { ar: "أصبح حسابك محميًا بالتحقق بخطوتين.", en: "Your account is now protected by two-factor authentication." });
  return json({ recoveryCodes: codes, next: user.kind === "STAFF" ? "/admin" : "/dashboard" });
});
