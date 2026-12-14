import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { ApiError, clientIp, json, readJson, route, userAgent } from "@/lib/http";
import { rateLimit } from "@/lib/rate-limit";
import { getAuth } from "@/lib/auth/session";
import { verifyTotp } from "@/lib/auth/totp";
import { sha256 } from "@/lib/auth/crypto";
import { securityEvent } from "@/lib/audit";

const Body = z.object({ code: z.string().trim().min(6).max(20) });

/** Second login step: TOTP code or a single-use recovery code. */
export const POST = route(async (req: NextRequest) => {
  const auth = await getAuth();
  if (!auth) throw new ApiError(401, "unauthenticated");
  if (!auth.user.totpEnabled || auth.twoFactorPassed) return json({ next: auth.user.kind === "STAFF" ? "/admin" : "/dashboard" });
  rateLimit(`2fa:${auth.sessionId}`, 6, 10 * 60_000);
  const { code } = await readJson(req, Body);
  const ip = clientIp(req), ua = userAgent(req);
  const user = await prisma.user.findUniqueOrThrow({ where: { id: auth.user.id } });

  let ok = verifyTotp(user.totpSecretEnc, code);
  let usedRecovery = false;
  if (!ok) {
    const h = sha256(code.replace(/\s/g, "").toUpperCase());
    if (user.recoveryCodes.includes(h)) {
      await prisma.user.update({ where: { id: user.id }, data: { recoveryCodes: user.recoveryCodes.filter((c) => c !== h) } });
      ok = usedRecovery = true;
    }
  }
  if (!ok) {
    await securityEvent({ type: "TWO_FACTOR_FAILED", userId: user.id, email: user.email, ip, userAgent: ua });
    throw new ApiError(401, "invalid_code");
  }
  await prisma.loginSession.update({ where: { id: auth.sessionId }, data: { twoFactorPassed: true, stepUpAt: new Date() } });
  await securityEvent({ type: "LOGIN_SUCCESS", userId: user.id, email: user.email, ip, userAgent: ua, meta: { twoFactor: true, usedRecovery } });
  return json({ next: user.kind === "STAFF" ? "/admin" : "/dashboard" });
});
