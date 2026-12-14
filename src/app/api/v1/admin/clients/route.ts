import { NextRequest } from "next/server";
import { z } from "zod";
import { Prisma } from "@prisma/client";
import { prisma } from "@/lib/db";
import { ApiError, json, readJson, route } from "@/lib/http";
import { requireStaff } from "@/lib/auth/guard";
import { createClientAccount } from "@/lib/accounts";
import { hashPassword, randomToken } from "@/lib/auth/crypto";
import { sendPasswordReset } from "@/lib/auth/tokens";
import { audit } from "@/lib/audit";
import { getSetting } from "@/lib/settings";

export const GET = route(async (req: NextRequest) => {
  await requireStaff(req, "clients.view");
  const sp = req.nextUrl.searchParams;
  const q = sp.get("q")?.trim().slice(0, 100);
  const page = Math.max(1, Number(sp.get("page")) || 1);
  const where: Prisma.UserWhereInput = {
    kind: "CLIENT",
    ...(sp.get("demo") === "1" ? {} : sp.get("demo") === "only" ? { isDemo: true } : { isDemo: false }),
    ...(q ? { OR: [
      { fullName: { contains: q, mode: "insensitive" } }, { email: { contains: q, mode: "insensitive" } },
      { accounts: { some: { accountNumber: { contains: q, mode: "insensitive" } } } }, { profile: { phone: { contains: q } } },
    ] } : {}),
    ...(sp.get("status") ? { accounts: { some: { status: sp.get("status") as "ACTIVE" } } } : {}),
  };
  const [total, items] = await Promise.all([
    prisma.user.count({ where }),
    prisma.user.findMany({
      where, orderBy: { createdAt: "desc" }, take: 25, skip: (page - 1) * 25,
      select: { id: true, fullName: true, email: true, status: true, isDemo: true, createdAt: true, emailVerifiedAt: true,
        profile: { select: { phone: true, country: true, kycStatus: true } }, accounts: { select: { id: true, accountNumber: true, currency: true, status: true } } },
    }),
  ]);
  return json({ total, page, pageSize: 25, items });
});

const Body = z.object({
  fullName: z.string().trim().min(2).max(120),
  email: z.string().trim().toLowerCase().email().max(200),
  phone: z.string().trim().max(40).optional().default(""),
  country: z.string().trim().max(60).optional().default(""),
  city: z.string().trim().max(80).optional().default(""),
  address: z.string().trim().max(240).optional().default(""),
  nationality: z.string().trim().max(60).optional().default(""),
  dateOfBirth: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional().or(z.literal("")),
  currency: z.string().length(3),
  accountNumber: z.string().trim().toUpperCase().max(24).optional().default(""),
  activate: z.boolean().optional().default(true),
  notes: z.string().max(2000).optional().default(""),
});

/** Staff-created client: the client sets their own password from the e-mailed link. */
export const POST = route(async (req: NextRequest) => {
  const ctx = await requireStaff(req, "clients.create", "accounts.create");
  const b = await readJson(req, Body);
  if (await prisma.user.findUnique({ where: { email: b.email } })) throw new ApiError(409, "email_taken");
  const sys = await getSetting("system");
  if (!sys.currencies.includes(b.currency)) throw new ApiError(422, "currency_not_allowed");
  const role = await prisma.role.findUniqueOrThrow({ where: { key: "CLIENT" } });
  const user = await prisma.$transaction(async (t) => {
    const u = await t.user.create({
      data: {
        email: b.email, fullName: b.fullName, kind: "CLIENT", status: "ACTIVE", roleId: role.id, emailVerifiedAt: null,
        passwordHash: await hashPassword(randomToken(24)),
        profile: { create: { phone: b.phone || null, country: b.country || null, city: b.city || null, address: b.address || null, nationality: b.nationality || null,
          dateOfBirth: b.dateOfBirth ? new Date(`${b.dateOfBirth}T00:00:00Z`) : null, adminNotes: b.notes || null, kycStatus: "PENDING" } },
      },
    });
    const acc = await createClientAccount(u.id, b.currency, b.accountNumber || null, b.activate ? "ACTIVE" : "PENDING", t);
    await audit(ctx, { action: "client.created", entityType: "User", entityId: u.id, after: { email: u.email, fullName: u.fullName, account: acc.accountNumber }, relatedIds: [acc.id] }, t);
    return u;
  });
  await sendPasswordReset(user, true);
  return json({ id: user.id }, 201);
});
