import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { ApiError, json, readJson, route } from "@/lib/http";
import { requireClient } from "@/lib/auth/guard";
import { createRequest, listRequests } from "@/lib/requests";
import { deliverOtp } from "@/lib/otp";
import { getSetting } from "@/lib/settings";
import { parseAmount } from "@/lib/ledger-math";
import { rateLimit } from "@/lib/rate-limit";
import { log } from "@/lib/log";

export const GET = route(async (req: NextRequest) => {
  const ctx = await requireClient(req);
  const items = await listRequests({ userId: ctx.user.id });
  return json({ items: items.map(({ account: _a, ...r }) => r) });
});

const Body = z.object({
  kind: z.enum(["deposit", "withdrawal"]),
  accountId: z.string().max(40),
  amount: z.string().max(30),
  paymentMethodId: z.string().max(40),
  note: z.string().trim().max(1000).optional().default(""),
  destination: z.string().trim().max(500).optional().default(""),
  externalReference: z.string().trim().max(120).optional().default(""),
  documentIds: z.array(z.string().max(40)).max(5).optional().default([]),
});

export const POST = route(async (req: NextRequest) => {
  const ctx = await requireClient(req);
  rateLimit(`request:${ctx.user.id}`, 20, 60 * 60_000);
  const b = await readJson(req, Body);
  const amount = parseAmount(b.amount);
  if (!amount) throw new ApiError(422, "invalid_amount");
  // The client's external reference is optional context for staff; keep it with the request note.
  const note = [b.note, b.externalReference && `Ref: ${b.externalReference}`].filter(Boolean).join(" · ");
  const { request, otp, email, locale } = await createRequest(ctx, b.kind, { ...b, note, amount });

  // Send the code AFTER the request is committed. Never tell the client it was sent unless it was.
  const cfg = await getSetting("otp");
  const sent = await deliverOtp({ to: email, locale, code: otp.code, kind: b.kind, amount: request.amount.toFixed(2), currency: request.currency, minutes: cfg.ttlMinutes, subjectAr: cfg.emailSubjectAr, subjectEn: cfg.emailSubjectEn });
  if (!sent) {
    log.error("otp_email_failed", { userId: ctx.user.id, requestId: request.id, kind: b.kind });
    await prisma.securityEvent.create({ data: { userId: ctx.user.id, email, type: "otp_email_failed", ip: ctx.ip, userAgent: ctx.ua, meta: { requestId: request.id, kind: b.kind } } });
  }
  return json({
    id: request.id, reference: request.reference, status: request.status,
    otp: { sent, length: otp.length, maxAttempts: otp.maxAttempts, expiresAt: otp.expiresAt.toISOString(), resendAfterSeconds: otp.resendSeconds },
  }, 201);
});
