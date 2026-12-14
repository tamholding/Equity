import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { ApiError, json, readJson, route } from "@/lib/http";
import { requireUser } from "@/lib/auth/guard";
import { hashPassword, passwordProblems, verifyPassword } from "@/lib/auth/crypto";
import { revokeAllSessions } from "@/lib/auth/session";
import { securityEvent } from "@/lib/audit";
import { notify } from "@/lib/notify";
import { rateLimit } from "@/lib/rate-limit";

/** Changes the password and signs out every other session. */
export const POST = route(async (req: NextRequest) => {
  const ctx = await requireUser(req);
  rateLimit(`pw:${ctx.user.id}`, 10, 60 * 60_000);
  const { current, next } = await readJson(req, z.object({ current: z.string().max(200), next: z.string().max(200) }));
  const user = await prisma.user.findUniqueOrThrow({ where: { id: ctx.user.id } });
  if (!(await verifyPassword(user.passwordHash, current))) throw new ApiError(403, "wrong_password");
  const problem = passwordProblems(next);
  if (problem) throw new ApiError(422, problem);
  await prisma.user.update({ where: { id: user.id }, data: { passwordHash: await hashPassword(next), passwordChangedAt: new Date() } });
  await revokeAllSessions(user.id, ctx.sessionId);
  await securityEvent({ type: "PASSWORD_CHANGED", userId: user.id, email: user.email, ip: ctx.ip, userAgent: ctx.ua });
  await notify(user.id, "SECURITY", { ar: "تم تغيير كلمة المرور", en: "Password changed" },
    { ar: "تم تغيير كلمة المرور وتسجيل الخروج من الأجهزة الأخرى.", en: "Your password was changed and other devices were signed out." });
  return json({ ok: true });
});
