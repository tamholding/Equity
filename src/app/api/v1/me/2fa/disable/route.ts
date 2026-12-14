import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { ApiError, json, readJson, route } from "@/lib/http";
import { requireUser } from "@/lib/auth/guard";
import { verifyPassword } from "@/lib/auth/crypto";
import { verifyTotp } from "@/lib/auth/totp";
import { audit, securityEvent } from "@/lib/audit";
import { notify } from "@/lib/notify";

/** Clients may turn 2FA off (password + current code). Staff cannot: it is mandatory. */
export const POST = route(async (req: NextRequest) => {
  const ctx = await requireUser(req);
  if (ctx.user.kind === "STAFF") throw new ApiError(403, "staff_2fa_mandatory");
  const { password, code } = await readJson(req, z.object({ password: z.string().max(200), code: z.string().max(10) }));
  const user = await prisma.user.findUniqueOrThrow({ where: { id: ctx.user.id } });
  if (!(await verifyPassword(user.passwordHash, password))) throw new ApiError(403, "wrong_password");
  if (!verifyTotp(user.totpSecretEnc, code)) throw new ApiError(403, "invalid_code");
  await prisma.user.update({ where: { id: user.id }, data: { totpEnabledAt: null, totpSecretEnc: null, recoveryCodes: [] } });
  await securityEvent({ type: "TWO_FACTOR_DISABLED", userId: user.id, email: user.email, ip: ctx.ip, userAgent: ctx.ua });
  await audit(ctx, { action: "user.2fa_disabled", entityType: "User", entityId: user.id });
  await notify(user.id, "SECURITY", { ar: "تم إيقاف التحقق بخطوتين", en: "Two-factor authentication disabled" },
    { ar: "إذا لم تقم بذلك فغيّر كلمة المرور فورًا وتواصل مع الدعم.", en: "If this was not you, change your password now and contact support." });
  return json({ ok: true });
});
