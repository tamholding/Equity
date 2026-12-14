import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { ApiError, json, readJson, route } from "@/lib/http";
import { requireStaff } from "@/lib/auth/guard";
import { hashPassword, randomToken } from "@/lib/auth/crypto";
import { sendPasswordReset } from "@/lib/auth/tokens";
import { audit } from "@/lib/audit";

export const GET = route(async (req: NextRequest) => {
  await requireStaff(req, "staff.view");
  const [items, roles] = await Promise.all([
    prisma.user.findMany({
      where: { kind: "STAFF" }, orderBy: { createdAt: "asc" },
      select: { id: true, fullName: true, email: true, status: true, isDemo: true, totpEnabledAt: true, createdAt: true, lockedUntil: true, role: { select: { key: true, nameAr: true, nameEn: true } } },
    }),
    prisma.role.findMany({ where: { isStaff: true }, orderBy: { key: "asc" }, select: { id: true, key: true, nameAr: true, nameEn: true } }),
  ]);
  return json({ items, roles });
});

/** New staff member: they set their own password from the e-mailed link, then must enrol 2FA. */
export const POST = route(async (req: NextRequest) => {
  const ctx = await requireStaff(req, "staff.manage");
  const b = await readJson(req, z.object({ fullName: z.string().trim().min(2).max(120), email: z.string().trim().toLowerCase().email().max(200), roleKey: z.string().max(40) }));
  const role = await prisma.role.findUnique({ where: { key: b.roleKey } });
  if (!role || !role.isStaff) throw new ApiError(422, "invalid_role");
  if (role.key === "SUPER_ADMIN" && ctx.user.roleKey !== "SUPER_ADMIN") throw new ApiError(403, "only_super_admin");
  if (await prisma.user.findUnique({ where: { email: b.email } })) throw new ApiError(409, "email_taken");
  const u = await prisma.user.create({
    data: { email: b.email, fullName: b.fullName, kind: "STAFF", status: "ACTIVE", roleId: role.id, passwordHash: await hashPassword(randomToken(24)) },
  });
  await audit(ctx, { action: "staff.created", entityType: "User", entityId: u.id, after: { email: u.email, role: role.key } });
  await sendPasswordReset(u, true);
  return json({ id: u.id }, 201);
});
