import { AuthTokenKind } from "@prisma/client";
import { prisma } from "../db";
import { env } from "../env";
import { sendMail } from "../mail";
import { getSetting } from "../settings";
import { randomToken, sha256 } from "./crypto";

const TTL: Record<AuthTokenKind, number> = { EMAIL_VERIFY: 24 * 3600_000, PASSWORD_RESET: 3600_000 };

async function issue(userId: string, kind: AuthTokenKind) {
  await prisma.authToken.updateMany({ where: { userId, kind, usedAt: null }, data: { usedAt: new Date() } });
  const token = randomToken(32);
  await prisma.authToken.create({ data: { userId, kind, tokenHash: sha256(token), expiresAt: new Date(Date.now() + TTL[kind]) } });
  return token;
}

/** Consumes a single-use token; returns the user id or null. */
export async function consume(token: unknown, kind: AuthTokenKind): Promise<string | null> {
  if (typeof token !== "string" || token.length < 20 || token.length > 100) return null;
  const row = await prisma.authToken.findUnique({ where: { tokenHash: sha256(token) } });
  if (!row || row.kind !== kind || row.usedAt || row.expiresAt < new Date()) return null;
  const upd = await prisma.authToken.updateMany({ where: { id: row.id, usedAt: null }, data: { usedAt: new Date() } });
  return upd.count === 1 ? row.userId : null;
}

async function siteName(locale: string) {
  const b = await getSetting("brand");
  return locale === "ar" ? b.siteNameAr : b.siteNameEn;
}

export async function sendVerification(user: { id: string; email: string; locale: string; fullName: string }) {
  const token = await issue(user.id, "EMAIL_VERIFY");
  const ar = user.locale === "ar";
  const name = await siteName(user.locale);
  await sendMail({
    to: user.email, locale: user.locale, heading: name,
    subject: ar ? "تأكيد البريد الإلكتروني" : "Confirm your e-mail address",
    lines: ar
      ? [`مرحبًا ${user.fullName}،`, "اضغط الزر لتأكيد بريدك الإلكتروني. الرابط صالح لمدة 24 ساعة."]
      : [`Hello ${user.fullName},`, "Click the button to confirm your e-mail address. The link is valid for 24 hours."],
    action: { label: ar ? "تأكيد البريد" : "Confirm e-mail", url: `${env.appUrl}/verify-email?token=${token}` },
  });
}

export async function sendPasswordReset(user: { id: string; email: string; locale: string; fullName: string }, byStaff = false) {
  const token = await issue(user.id, "PASSWORD_RESET");
  const ar = user.locale === "ar";
  const name = await siteName(user.locale);
  await sendMail({
    to: user.email, locale: user.locale, heading: name,
    subject: ar ? "إعادة تعيين كلمة المرور" : "Reset your password",
    lines: ar
      ? [`مرحبًا ${user.fullName}،`, byStaff ? "أرسل لك فريقنا رابطًا لتعيين كلمة مرور جديدة." : "طلبت إعادة تعيين كلمة المرور.", "الرابط صالح لمدة ساعة واحدة. إن لم تطلب ذلك فتجاهل هذه الرسالة."]
      : [`Hello ${user.fullName},`, byStaff ? "Our team sent you a link to set a new password." : "You asked to reset your password.", "The link is valid for one hour. If you did not ask for this, ignore this e-mail."],
    action: { label: ar ? "تعيين كلمة مرور جديدة" : "Set a new password", url: `${env.appUrl}/reset-password?token=${token}` },
  });
}
