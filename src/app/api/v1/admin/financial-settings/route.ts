import { NextRequest } from "next/server";
import { z } from "zod";
import { Prisma } from "@prisma/client";
import { prisma } from "@/lib/db";
import { ApiError, json, readJson, route } from "@/lib/http";
import { requireStaff, requireStepUp } from "@/lib/auth/guard";
import { audit } from "@/lib/audit";
import { getSetting } from "@/lib/settings";
import { env } from "@/lib/env";

export const GET = route(async (req: NextRequest) => {
  await requireStaff(req, "settings.manage");
  const [otp, requests] = await Promise.all([getSetting("otp"), getSetting("requests")]);
  return json({ otp, requests, smtp: { configured: !!env.smtp.host, host: env.smtp.host || null, from: env.smtp.from } });
});

const Body = z.object({
  otp: z.object({
    length: z.number().int().min(4).max(8),
    ttlMinutes: z.number().int().min(1).max(30),
    resendSeconds: z.number().int().min(30).max(600),
    maxAttempts: z.number().int().min(3).max(10),
    emailSubjectAr: z.string().trim().min(1).max(160),
    emailSubjectEn: z.string().trim().min(1).max(160),
  }),
  requests: z.object({
    depositReviewMinHours: z.number().int().min(0).max(336),
    depositReviewMaxHours: z.number().int().min(1).max(336),
    withdrawalReviewMinHours: z.number().int().min(0).max(336),
    withdrawalReviewMaxHours: z.number().int().min(1).max(336),
  }),
  stepUpCode: z.string().max(10).optional(),
});

/** OTP policy and review-duration windows. Sensitive, so a fresh step-up is required. */
export const PUT = route(async (req: NextRequest) => {
  const ctx = await requireStaff(req, "settings.manage");
  const { stepUpCode, otp, requests } = await readJson(req, Body);
  await requireStepUp(ctx, stepUpCode);
  if (requests.depositReviewMinHours > requests.depositReviewMaxHours || requests.withdrawalReviewMinHours > requests.withdrawalReviewMaxHours) {
    throw new ApiError(422, "review_range_invalid");
  }
  const [beforeOtp, beforeReq] = await Promise.all([getSetting("otp"), getSetting("requests")]);
  await prisma.$transaction([
    prisma.websiteSetting.upsert({ where: { key: "otp" }, update: { value: otp as Prisma.InputJsonValue }, create: { key: "otp", value: otp as Prisma.InputJsonValue } }),
    prisma.websiteSetting.upsert({ where: { key: "requests" }, update: { value: requests as Prisma.InputJsonValue }, create: { key: "requests", value: requests as Prisma.InputJsonValue } }),
  ]);
  await audit(ctx, { action: "settings.financial.updated", entityType: "WebsiteSetting", entityId: "otp,requests", before: { otp: beforeOtp, requests: beforeReq }, after: { otp, requests } });
  return json({ ok: true });
});
