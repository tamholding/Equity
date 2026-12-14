import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { ApiError, json, readJson, route } from "@/lib/http";
import { can, requireStaff } from "@/lib/auth/guard";
import { audit } from "@/lib/audit";
import { notify } from "@/lib/notify";
import { money } from "@/lib/ledger-math";
import { balanceAt, withdrawalHold } from "@/lib/ledger-query";
import { createClientAccount } from "@/lib/accounts";
import { sendPasswordReset } from "@/lib/auth/tokens";
import { revokeAllSessions } from "@/lib/auth/session";
import { listRequests } from "@/lib/requests";
import { env } from "@/lib/env";

async function client(id: string) {
  const u = await prisma.user.findFirst({ where: { id, kind: "CLIENT" }, include: { profile: true, accounts: { orderBy: { createdAt: "asc" } } } });
  if (!u) throw new ApiError(404, "not_found");
  return u;
}

export const GET = route<{ id: string }>(async (req: NextRequest, { id }) => {
  const ctx = await requireStaff(req, "clients.view");
  const u = await client(id);
  const accounts = await Promise.all(u.accounts.map(async (a) => ({
    id: a.id, accountNumber: a.accountNumber, currency: a.currency, status: a.status, isDemo: a.isDemo, label: a.label, createdAt: a.createdAt,
    balance: money(await balanceAt(prisma, a.id)), hold: money(await withdrawalHold(prisma, a.id)),
    // Financial permissions & security controls
    depositEnabled: a.depositEnabled, withdrawalEnabled: a.withdrawalEnabled,
    securityReviewRequired: a.securityReviewRequired, securityReviewDoneAt: a.securityReviewDoneAt,
    restrictionReason: a.restrictionReason, restrictedAt: a.restrictedAt, restrictionUntil: a.restrictionUntil, restrictionReviewAt: a.restrictionReviewAt, restrictedById: a.restrictedById,
  })));
  const [requests, logins, otpChallenges] = await Promise.all([
    can(ctx, "requests.view") ? listRequests({ userId: u.id }, 20) : Promise.resolve([]),
    prisma.securityEvent.findMany({ where: { userId: u.id }, orderBy: { createdAt: "desc" }, take: 20, select: { id: true, type: true, ip: true, createdAt: true, meta: true } }),
    prisma.otpChallenge.findMany({ where: { userId: u.id }, orderBy: { createdAt: "desc" }, take: 10, select: { id: true, purpose: true, createdAt: true, sendCount: true, attempts: true, maxAttempts: true, consumedAt: true, canceledAt: true, expiresAt: true } }),
  ]);
  return json({
    user: { id: u.id, email: u.email, fullName: u.fullName, status: u.status, isDemo: u.isDemo, createdAt: u.createdAt, emailVerifiedAt: u.emailVerifiedAt, totpEnabledAt: u.totpEnabledAt, locale: u.locale, lockedUntil: u.lockedUntil, marketingOptIn: u.marketingOptIn },
    profile: u.profile, accounts, requests: requests.map(({ account: _a, ...r }) => r), logins,
    // Email & OTP management panel (codes themselves are never stored or shown).
    emailOtp: {
      email: u.email, emailVerifiedAt: u.emailVerifiedAt, marketingOptIn: u.marketingOptIn,
      smtpConfigured: !!env.smtp.host,
      challenges: otpChallenges,
      lastSendFailure: logins.find((e) => e.type === "otp_email_failed")?.createdAt ?? null,
    },
  });
});

const Patch = z.object({
  fullName: z.string().trim().min(2).max(120).optional(),
  email: z.string().trim().toLowerCase().email().max(200).optional(),
  phone: z.string().trim().max(40).optional(),
  country: z.string().trim().max(60).optional(),
  city: z.string().trim().max(80).optional(),
  address: z.string().trim().max(240).optional(),
  nationality: z.string().trim().max(60).optional(),
  kycStatus: z.enum(["NOT_STARTED", "PENDING", "VERIFIED", "REJECTED"]).optional(),
  adminNotes: z.string().max(4000).optional(),
  status: z.enum(["ACTIVE", "SUSPENDED"]).optional(),
  marketingOptIn: z.boolean().optional(),
  reason: z.string().trim().max(500).optional(),
});

export const PATCH = route<{ id: string }>(async (req: NextRequest, { id }) => {
  const ctx = await requireStaff(req, "clients.update");
  const b = await readJson(req, Patch);
  const u = await client(id);
  if (b.status && b.status !== u.status) {
    if (!can(ctx, "clients.status")) throw new ApiError(403, "forbidden");
    if (!b.reason) throw new ApiError(422, "reason_required");
  }
  if (b.email && b.email !== u.email && (await prisma.user.findUnique({ where: { email: b.email } }))) throw new ApiError(409, "email_taken");
  const { fullName, email, status, reason, marketingOptIn, ...profile } = b;
  const after = await prisma.$transaction(async (t) => {
    const nu = await t.user.update({ where: { id }, data: { ...(fullName ? { fullName } : {}), ...(email ? { email, emailVerifiedAt: email === u.email ? u.emailVerifiedAt : null } : {}), ...(status ? { status } : {}), ...(marketingOptIn !== undefined ? { marketingOptIn } : {}) } });
    const np = await t.clientProfile.upsert({ where: { userId: id }, update: profile, create: { userId: id, ...profile } });
    await audit(ctx, { action: status && status !== u.status ? `client.${status === "SUSPENDED" ? "suspended" : "reactivated"}` : "client.updated", entityType: "User", entityId: id, before: { ...u, accounts: undefined }, after: { ...nu, profile: np }, reason }, t);
    return nu;
  });
  if (status === "SUSPENDED" && u.status !== "SUSPENDED") await revokeAllSessions(id);
  if (status && status !== u.status) {
    await notify(id, "ACCOUNT", status === "SUSPENDED" ? { ar: "تم إيقاف الدخول إلى حسابك", en: "Access to your account was suspended" } : { ar: "تمت إعادة تفعيل حسابك", en: "Your account was reactivated" },
      { ar: reason ?? "", en: reason ?? "" });
  }
  return json({ ok: true, status: after.status });
});

const Action = z.discriminatedUnion("action", [
  z.object({ action: z.literal("reset_password") }),
  z.object({ action: z.literal("notify"), titleAr: z.string().trim().min(1).max(160), titleEn: z.string().trim().min(1).max(160), bodyAr: z.string().trim().min(1).max(2000), bodyEn: z.string().trim().min(1).max(2000) }),
  z.object({ action: z.literal("add_account"), currency: z.string().length(3), accountNumber: z.string().trim().toUpperCase().max(24).optional().default(""), activate: z.boolean().optional().default(true) }),
  z.object({ action: z.literal("unlock") }),
  // Financial permissions & security controls (per account)
  z.object({ action: z.literal("set_account_flags"), accountId: z.string().max(40), depositEnabled: z.boolean().optional(), withdrawalEnabled: z.boolean().optional(), reason: z.string().trim().max(500).optional().default("") }),
  z.object({ action: z.literal("restrict_account"), accountId: z.string().max(40), reason: z.string().trim().min(3).max(500), untilDays: z.number().int().min(1).max(3650).optional(), reviewAt: z.string().max(40).optional(), documentIds: z.array(z.string().max(40)).max(10).optional().default([]) }),
  z.object({ action: z.literal("lift_restriction"), accountId: z.string().max(40), note: z.string().trim().max(500).optional().default("") }),
  z.object({ action: z.literal("suspend_account"), accountId: z.string().max(40), reason: z.string().trim().min(3).max(500) }),
  z.object({ action: z.literal("activate_account"), accountId: z.string().max(40), note: z.string().trim().max(500).optional().default("") }),
  z.object({ action: z.literal("set_security_review"), accountId: z.string().max(40), required: z.boolean().optional(), completed: z.boolean().optional(), note: z.string().trim().max(500).optional().default("") }),
  z.object({ action: z.literal("set_marketing"), enabled: z.boolean() }),
]);

/** Loads one of the client's accounts for a control action, or 404s. */
async function ownAccount(userId: string, accountId: string) {
  const a = await prisma.clientAccount.findFirst({ where: { id: accountId, userId } });
  if (!a) throw new ApiError(404, "account_not_found");
  return a;
}

export const POST = route<{ id: string }>(async (req: NextRequest, { id }) => {
  const b = await readJson(req, Action);
  const perm = {
    reset_password: "clients.reset_password", notify: "clients.notify", add_account: "accounts.create", unlock: "clients.status",
    set_account_flags: "clients.update", restrict_account: "clients.status", lift_restriction: "clients.status",
    suspend_account: "clients.status", activate_account: "clients.status", set_security_review: "clients.update",
    set_marketing: "clients.update",
  }[b.action];
  const ctx = await requireStaff(req, perm);
  const u = await client(id);
  switch (b.action) {
    case "reset_password":
      await sendPasswordReset(u, true);
      await audit(ctx, { action: "client.reset_link_sent", entityType: "User", entityId: id });
      return json({ ok: true });
    case "notify":
      await notify(id, "ADMIN_MESSAGE", { ar: b.titleAr, en: b.titleEn }, { ar: b.bodyAr, en: b.bodyEn });
      await audit(ctx, { action: "client.notified", entityType: "User", entityId: id, after: { title: b.titleEn } });
      return json({ ok: true });
    case "unlock":
      await prisma.user.update({ where: { id }, data: { failedLogins: 0, lockedUntil: null } });
      await audit(ctx, { action: "client.unlocked", entityType: "User", entityId: id });
      return json({ ok: true });
    case "add_account": {
      const acc = await createClientAccount(id, b.currency, b.accountNumber || null, b.activate ? "ACTIVE" : "PENDING");
      await audit(ctx, { action: "account.created", entityType: "ClientAccount", entityId: acc.id, after: acc, relatedIds: [id] });
      return json({ id: acc.id, accountNumber: acc.accountNumber }, 201);
    }
    case "set_account_flags": {
      const a = await ownAccount(id, b.accountId);
      const data: Record<string, boolean> = {};
      if (b.depositEnabled !== undefined) data.depositEnabled = b.depositEnabled;
      if (b.withdrawalEnabled !== undefined) data.withdrawalEnabled = b.withdrawalEnabled;
      if (Object.keys(data).length === 0) throw new ApiError(422, "nothing_to_update");
      const na = await prisma.clientAccount.update({ where: { id: a.id }, data });
      await audit(ctx, { action: "account.flags_updated", entityType: "ClientAccount", entityId: a.id, before: { depositEnabled: a.depositEnabled, withdrawalEnabled: a.withdrawalEnabled }, after: data, reason: b.reason || null, relatedIds: [id] });
      await notify(id, "ACCOUNT", { ar: "تحديث صلاحيات حسابك المالية", en: "Your account's financial permissions changed" },
        { ar: `الحساب ${a.accountNumber}: الإيداع ${na.depositEnabled ? "مُفعّل" : "موقوف"}، السحب ${na.withdrawalEnabled ? "مُفعّل" : "موقوف"}.`, en: `Account ${a.accountNumber}: deposits ${na.depositEnabled ? "enabled" : "disabled"}, withdrawals ${na.withdrawalEnabled ? "enabled" : "disabled"}.` });
      return json({ ok: true });
    }
    case "restrict_account": {
      const a = await ownAccount(id, b.accountId);
      const now = new Date();
      const until = b.untilDays ? new Date(now.getTime() + b.untilDays * 86_400_000) : null;
      const reviewAt = b.reviewAt ? new Date(b.reviewAt) : null;
      const docIds = b.documentIds ?? [];
      await prisma.$transaction(async (t) => {
        await t.clientAccount.update({ where: { id: a.id }, data: { status: "RESTRICTED", restrictionReason: b.reason, restrictedAt: now, restrictionUntil: until, restrictionReviewAt: reviewAt, restrictedById: ctx.user.id } });
        if (docIds.length) await t.financialDocument.updateMany({ where: { id: { in: docIds }, uploadedById: ctx.user.id }, data: {} });
        await audit(ctx, { action: "account.restricted", entityType: "ClientAccount", entityId: a.id, before: { status: a.status }, after: { status: "RESTRICTED", until, reviewAt }, reason: b.reason, relatedIds: [id, ...docIds] }, t);
      });
      await notify(id, "SECURITY", { ar: "تم تقييد عمليات حسابك مؤقتًا", en: "Your account operations are temporarily restricted" },
        { ar: `الحساب ${a.accountNumber} مقيد لأسباب تتعلق بالمراجعة. يمكنك تسجيل الدخول ومتابعة رصيدك وسجلك. للاستفسار أو الاعتراض تواصل مع الدعم.`, en: `Account ${a.accountNumber} is restricted pending review. You can still sign in and view your balance and history. To ask or appeal, contact support.` });
      return json({ ok: true });
    }
    case "lift_restriction": {
      const a = await ownAccount(id, b.accountId);
      await prisma.clientAccount.update({ where: { id: a.id }, data: { status: "ACTIVE", restrictionReason: null, restrictedAt: null, restrictionUntil: null, restrictionReviewAt: null, restrictedById: null } });
      await audit(ctx, { action: "account.restriction_lifted", entityType: "ClientAccount", entityId: a.id, before: { status: a.status, reason: a.restrictionReason }, after: { status: "ACTIVE" }, reason: b.note || null, relatedIds: [id] });
      await notify(id, "ACCOUNT", { ar: "تم رفع التقييد عن حسابك", en: "The restriction on your account was lifted" }, { ar: `الحساب ${a.accountNumber} عاد نشطًا.`, en: `Account ${a.accountNumber} is active again.` });
      return json({ ok: true });
    }
    case "suspend_account": {
      const a = await ownAccount(id, b.accountId);
      await prisma.clientAccount.update({ where: { id: a.id }, data: { status: "SUSPENDED", restrictionReason: b.reason, restrictedAt: new Date(), restrictedById: ctx.user.id } });
      await audit(ctx, { action: "account.suspended", entityType: "ClientAccount", entityId: a.id, before: { status: a.status }, after: { status: "SUSPENDED" }, reason: b.reason, relatedIds: [id] });
      await notify(id, "SECURITY", { ar: "تم إيقاف عمليات حسابك", en: "Your account operations are suspended" }, { ar: `الحساب ${a.accountNumber} موقوف. للاستفسار تواصل مع الدعم.`, en: `Account ${a.accountNumber} is suspended. Contact support for details.` });
      return json({ ok: true });
    }
    case "activate_account": {
      const a = await ownAccount(id, b.accountId);
      await prisma.clientAccount.update({ where: { id: a.id }, data: { status: "ACTIVE", restrictionReason: null, restrictedAt: null, restrictionUntil: null, restrictionReviewAt: null, restrictedById: null } });
      await audit(ctx, { action: "account.activated", entityType: "ClientAccount", entityId: a.id, before: { status: a.status }, after: { status: "ACTIVE" }, reason: b.note || null, relatedIds: [id] });
      return json({ ok: true });
    }
    case "set_security_review": {
      const a = await ownAccount(id, b.accountId);
      const data: Record<string, unknown> = {};
      if (b.required !== undefined) data.securityReviewRequired = b.required;
      if (b.completed !== undefined) data.securityReviewDoneAt = b.completed ? new Date() : null;
      if (Object.keys(data).length === 0) throw new ApiError(422, "nothing_to_update");
      await prisma.clientAccount.update({ where: { id: a.id }, data });
      await audit(ctx, { action: "account.security_review", entityType: "ClientAccount", entityId: a.id, after: data, reason: b.note || null, relatedIds: [id] });
      return json({ ok: true });
    }
    case "set_marketing": {
      // Marketing preference only. Security/verification e-mails are never governed by this flag.
      await prisma.user.update({ where: { id }, data: { marketingOptIn: b.enabled } });
      await audit(ctx, { action: "client.marketing", entityType: "User", entityId: id, after: { marketingOptIn: b.enabled } });
      return json({ ok: true });
    }
  }
});
