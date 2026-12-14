import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { ApiError, clientIp, json, readJson, route, userAgent } from "@/lib/http";
import { rateLimit } from "@/lib/rate-limit";
import { hashPassword, passwordProblems } from "@/lib/auth/crypto";
import { consume } from "@/lib/auth/tokens";
import { revokeAllSessions } from "@/lib/auth/session";
import { securityEvent } from "@/lib/audit";
import { notify } from "@/lib/notify";

export const POST = route(async (req: NextRequest) => {
  rateLimit(`reset:${clientIp(req)}`, 20, 60 * 60_000);
  const { token, password } = await readJson(req, z.object({ token: z.string().max(100), password: z.string().max(200) }));
  const problem = passwordProblems(password);
  if (problem) throw new ApiError(422, problem);
  const userId = await consume(token, "PASSWORD_RESET");
  if (!userId) throw new ApiError(400, "token_invalid");
  const current = await prisma.user.findUniqueOrThrow({ where: { id: userId } });
  // Using the link proves control of the mailbox, so it also confirms the e-mail address.
  const user = await prisma.user.update({
    where: { id: userId },
    data: {
      passwordHash: await hashPassword(password), passwordChangedAt: new Date(), failedLogins: 0, lockedUntil: null,
      emailVerifiedAt: current.emailVerifiedAt ?? new Date(),
    },
  });
  await revokeAllSessions(userId);
  await securityEvent({ type: "PASSWORD_RESET", userId, email: user.email, ip: clientIp(req), userAgent: userAgent(req) });
  await notify(userId, "SECURITY", { ar: "تم تغيير كلمة المرور", en: "Password changed" },
    { ar: "تمت إعادة تعيين كلمة مرور حسابك وتسجيل الخروج من جميع الأجهزة.", en: "Your password was reset and all devices were signed out." });
  return json({ ok: true });
});
