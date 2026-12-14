// Email one-time-password (OTP) verification for deposit/withdrawal requests.
//
// Guarantees enforced here (see the project requirements):
//  - 6-digit numeric code, 5-minute validity (configurable in admin settings).
//  - Only the HMAC-SHA256 of the code is stored; the plaintext is e-mailed and never
//    persisted, logged, or exposed to staff.
//  - Single-use: a consumed code cannot be used again.
//  - Attempt-limited: after `maxAttempts` wrong tries the challenge is locked.
//  - Bound to the exact client, request, amount and operation type.
//  - Issuing a new code cancels the previous active one for the same request.
//  - Verification can never be skipped, and a code is never "sent" silently — the caller
//    must observe the delivery result and tell the client the truth.
import { createHmac, randomInt } from "node:crypto";
import { OtpPurpose, Prisma } from "@prisma/client";
import { prisma, Tx } from "./db";
import { env } from "./env";
import { ApiError } from "./http";
import { getSetting } from "./settings";
import { sendMail } from "./mail";
import { log } from "./log";
import type { Kind } from "./requests";

type Db = Tx | typeof prisma;

const purposeOf = (kind: Kind): OtpPurpose => (kind === "deposit" ? "DEPOSIT" : "WITHDRAWAL");
const fk = (kind: Kind, id: string) => (kind === "deposit" ? { depositRequestId: id } : { withdrawalRequestId: id });

function hashCode(code: string): string {
  return createHmac("sha256", env.encryptionKey).update(code).digest("hex");
}

function generateCode(length: number): string {
  let s = "";
  for (let i = 0; i < length; i++) s += randomInt(0, 10).toString();
  return s;
}

/** Create and store a fresh challenge for a request, cancelling any previous active one.
 *  Returns the plaintext code (for the caller to e-mail) plus non-secret metadata. */
export async function issueChallenge(db: Db, input: {
  userId: string; accountId: string; kind: Kind; amount: Prisma.Decimal; currency: string; requestId: string;
}) {
  const cfg = await getSetting("otp");
  const now = new Date();
  await db.otpChallenge.updateMany({
    where: { ...fk(input.kind, input.requestId), consumedAt: null, canceledAt: null },
    data: { canceledAt: now },
  });
  const code = generateCode(cfg.length);
  const challenge = await db.otpChallenge.create({
    data: {
      userId: input.userId, accountId: input.accountId, purpose: purposeOf(input.kind),
      amount: input.amount, currency: input.currency, codeHash: hashCode(code),
      expiresAt: new Date(now.getTime() + cfg.ttlMinutes * 60_000), maxAttempts: cfg.maxAttempts,
      lastSentAt: now, ...fk(input.kind, input.requestId),
    },
  });
  return { code, challenge, cfg };
}

/** Deliver the code by e-mail. Returns true only if the mail provider accepted it. */
export async function deliverOtp(opts: {
  to: string; locale: string; code: string; kind: Kind; amount: string; currency: string; minutes: number; subjectAr: string; subjectEn: string;
}): Promise<boolean> {
  const ar = opts.locale === "ar";
  const op = ar ? (opts.kind === "deposit" ? "إيداع" : "سحب") : opts.kind === "deposit" ? "deposit" : "withdrawal";
  return sendMail({
    to: opts.to,
    subject: ar ? opts.subjectAr : opts.subjectEn,
    locale: opts.locale,
    heading: ar ? "رمز التحقق" : "Verification code",
    lines: ar
      ? [
          `رمز التحقق الخاص بعملية ${op} بمبلغ ${opts.amount} ${opts.currency} هو:`,
          opts.code,
          `الرمز صالح لمدة ${opts.minutes} دقائق ولا يمكن استخدامه إلا مرة واحدة.`,
          "إذا لم تطلب هذه العملية، تجاهل هذه الرسالة ولا تشارك الرمز مع أي شخص.",
        ]
      : [
          `Your verification code for the ${op} of ${opts.amount} ${opts.currency} is:`,
          opts.code,
          `The code is valid for ${opts.minutes} minutes and can be used only once.`,
          "If you did not request this, ignore this message and never share the code with anyone.",
        ],
  });
}

/** The most recent challenge for a request (active or not), for status display and resend logic. */
export async function latestChallenge(db: Db, kind: Kind, requestId: string) {
  return db.otpChallenge.findFirst({ where: fk(kind, requestId), orderBy: { createdAt: "desc" } });
}

export type OtpStatus = {
  requestId: string; sent: boolean; expiresAt: string; length: number;
  resendAvailableAt: string; maxAttempts: number; attemptsLeft: number;
};

export function otpStatus(challenge: { expiresAt: Date; lastSentAt: Date; maxAttempts: number; attempts: number }, cfg: { length: number; resendSeconds: number }, sent: boolean): OtpStatus {
  return {
    requestId: "",
    sent,
    expiresAt: challenge.expiresAt.toISOString(),
    length: cfg.length,
    resendAvailableAt: new Date(challenge.lastSentAt.getTime() + cfg.resendSeconds * 1000).toISOString(),
    maxAttempts: challenge.maxAttempts,
    attemptsLeft: Math.max(0, challenge.maxAttempts - challenge.attempts),
  };
}

/** Verify a code against the active challenge of a request. Throws typed errors and never reveals the code.
 *  On success returns the challenge; the caller advances the request out of AWAITING_VERIFICATION. */
export async function verifyChallenge(db: Tx, kind: Kind, requestId: string, code: unknown) {
  const ch = await db.otpChallenge.findFirst({
    where: { ...fk(kind, requestId), consumedAt: null, canceledAt: null },
    orderBy: { createdAt: "desc" },
  });
  if (!ch) throw new ApiError(400, "otp_not_found");
  if (ch.expiresAt.getTime() <= Date.now()) {
    await db.otpChallenge.update({ where: { id: ch.id }, data: { canceledAt: new Date() } });
    throw new ApiError(400, "otp_expired");
  }
  if (ch.attempts >= ch.maxAttempts) throw new ApiError(429, "otp_too_many_attempts");
  const given = typeof code === "string" ? code.trim() : "";
  if (!/^\d+$/.test(given) || hashCode(given) !== ch.codeHash) {
    const upd = await db.otpChallenge.update({ where: { id: ch.id }, data: { attempts: { increment: 1 } } });
    const left = Math.max(0, upd.maxAttempts - upd.attempts);
    if (left === 0) await db.otpChallenge.update({ where: { id: ch.id }, data: { canceledAt: new Date() } });
    throw new ApiError(400, "otp_invalid", { attemptsLeft: left });
  }
  await db.otpChallenge.update({ where: { id: ch.id }, data: { consumedAt: new Date() } });
  return ch;
}

/** How long the client must still wait before a resend is allowed (ms, 0 if allowed now). */
export function resendWaitMs(lastSentAt: Date, resendSeconds: number): number {
  return Math.max(0, lastSentAt.getTime() + resendSeconds * 1000 - Date.now());
}

export { hashCode as _hashCodeForTests };
