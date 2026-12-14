import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { ApiError, clientIp, json, readJson, route, userAgent } from "@/lib/http";
import { rateLimit } from "@/lib/rate-limit";
import { getDummyHash, verifyPassword } from "@/lib/auth/crypto";
import { createSession } from "@/lib/auth/session";
import { securityEvent } from "@/lib/audit";
import { notify } from "@/lib/notify";

const Body = z.object({ email: z.string().trim().toLowerCase().email().max(200), password: z.string().min(1).max(200), remember: z.boolean().optional() });

const MAX_FAILS = 5;
const LOCK_MS = 15 * 60_000;

export const POST = route(async (req: NextRequest) => {
  const ip = clientIp(req);
  const ua = userAgent(req);
  rateLimit(`login:ip:${ip}`, 30, 10 * 60_000);
  const body = await readJson(req, Body);
  rateLimit(`login:email:${body.email}`, 10, 10 * 60_000);

  const user = await prisma.user.findUnique({ where: { email: body.email } });
  const ok = await verifyPassword(user?.passwordHash ?? (await getDummyHash()), body.password);

  if (user?.lockedUntil && user.lockedUntil > new Date()) {
    await securityEvent({ type: "LOGIN_BLOCKED_LOCKED", userId: user.id, email: body.email, ip, userAgent: ua });
    throw new ApiError(423, "account_locked");
  }
  if (!user || !ok) {
    if (user) {
      const fails = user.failedLogins + 1;
      await prisma.user.update({
        where: { id: user.id },
        data: { failedLogins: fails >= MAX_FAILS ? 0 : fails, lockedUntil: fails >= MAX_FAILS ? new Date(Date.now() + LOCK_MS) : null },
      });
      if (fails >= MAX_FAILS) {
        await securityEvent({ type: "ACCOUNT_LOCKED", userId: user.id, email: body.email, ip, userAgent: ua });
        await notify(user.id, "SECURITY", { ar: "تم قفل الدخول مؤقتًا", en: "Sign-in temporarily locked" },
          { ar: "تم تسجيل عدة محاولات دخول فاشلة على حسابك.", en: "Several failed sign-in attempts were made on your account." });
      }
    }
    await securityEvent({ type: "LOGIN_FAILED", userId: user?.id, email: body.email, ip, userAgent: ua });
    throw new ApiError(401, "invalid_credentials");
  }
  if (user.status === "SUSPENDED") throw new ApiError(403, "account_suspended");
  if (!user.emailVerifiedAt) throw new ApiError(403, "email_not_verified");

  await prisma.user.update({ where: { id: user.id }, data: { failedLogins: 0, lockedUntil: null } });
  const twoFactor = !!user.totpEnabledAt;
  await createSession({ userId: user.id, ip, userAgent: ua, rememberMe: !!body.remember, twoFactorPassed: !twoFactor });
  await securityEvent({ type: twoFactor ? "LOGIN_PASSWORD_OK" : "LOGIN_SUCCESS", userId: user.id, email: user.email, ip, userAgent: ua });

  let next = user.kind === "STAFF" ? "/admin" : "/dashboard";
  if (twoFactor) next = "2fa";
  else if (user.kind === "STAFF") next = "/admin/setup-2fa";
  return json({ next });
});
