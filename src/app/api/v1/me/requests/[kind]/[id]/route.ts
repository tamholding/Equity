import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { ApiError, json, readJson, route } from "@/lib/http";
import { requireClient } from "@/lib/auth/guard";
import { clientAction, resendRequestOtp, verifyRequestOtp } from "@/lib/requests";
import { deliverOtp } from "@/lib/otp";
import { getSetting } from "@/lib/settings";
import { rateLimit } from "@/lib/rate-limit";
import { log } from "@/lib/log";

const Body = z.discriminatedUnion("action", [
  z.object({ action: z.literal("cancel"), note: z.string().trim().max(2000).optional().default("") }),
  z.object({ action: z.literal("reply"), note: z.string().trim().max(2000).optional().default(""), documentIds: z.array(z.string().max(40)).max(5).optional().default([]) }),
  z.object({ action: z.literal("verify"), code: z.string().trim().max(12) }),
  z.object({ action: z.literal("resend") }),
]);

export const POST = route<{ kind: string; id: string }>(async (req: NextRequest, { kind, id }) => {
  const ctx = await requireClient(req);
  if (kind !== "deposit" && kind !== "withdrawal") throw new ApiError(404, "not_found");
  const b = await readJson(req, Body);

  if (b.action === "verify") {
    rateLimit(`otp-verify:${ctx.user.id}`, 20, 10 * 60_000);
    const r = await verifyRequestOtp(ctx, kind, id, b.code);
    return json({ id: r.id, status: r.status });
  }
  if (b.action === "resend") {
    rateLimit(`otp-resend:${ctx.user.id}`, 10, 10 * 60_000);
    const { otp, email, locale, request } = await resendRequestOtp(ctx, kind, id);
    const cfg = await getSetting("otp");
    const sent = await deliverOtp({ to: email, locale, code: otp.code, kind, amount: request.amount.toFixed(2), currency: request.currency, minutes: cfg.ttlMinutes, subjectAr: cfg.emailSubjectAr, subjectEn: cfg.emailSubjectEn });
    if (!sent) {
      log.error("otp_email_failed", { userId: ctx.user.id, requestId: id, kind });
      await prisma.securityEvent.create({ data: { userId: ctx.user.id, email, type: "otp_email_failed", ip: ctx.ip, userAgent: ctx.ua, meta: { requestId: id, kind } } });
    }
    return json({ ok: true, otp: { sent, length: otp.length, maxAttempts: otp.maxAttempts, expiresAt: otp.expiresAt.toISOString(), resendAfterSeconds: otp.resendSeconds } });
  }
  const r = await clientAction(ctx, kind, id, b.action, "note" in b ? b.note ?? "" : "", "documentIds" in b ? b.documentIds ?? [] : []);
  return json({ id: r.id, status: r.status });
});
