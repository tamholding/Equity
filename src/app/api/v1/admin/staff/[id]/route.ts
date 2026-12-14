import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { ApiError, json, readJson, route } from "@/lib/http";
import { requireStaff, requireStepUp } from "@/lib/auth/guard";
import { revokeAllSessions } from "@/lib/auth/session";
import { sendPasswordReset } from "@/lib/auth/tokens";
import { audit } from "@/lib/audit";

const Body = z.object({
  action: z.enum(["role", "suspend", "activate", "reset_2fa", "reset_password"]),
  roleKey: z.string().max(40).optional(),
  reason: z.string().trim().max(500).optional().default(""),
  stepUpCode: z.string().max(10).optional(),
});

export const POST = route<{ id: string }>(async (req: NextRequest, { id }) => {
  const ctx = await requireStaff(req, "staff.manage");
  const b = await readJson(req, Body);
  await requireStepUp(ctx, b.stepUpCode);
  const u = await prisma.user.findFirst({ where: { id, kind: "STAFF" }, include: { role: true } });
  if (!u) throw new ApiError(404, "not_found");
  if (u.id === ctx.user.id && b.action !== "reset_password") throw new ApiError(409, "cannot_change_self");
  if (u.role.key === "SUPER_ADMIN" && ctx.user.roleKey !== "SUPER_ADMIN") throw new ApiError(403, "only_super_admin");
  // Never leave the system without an active Super Admin.
  const lastSuper = async () => u.role.key === "SUPER_ADMIN" && (await prisma.user.count({ where: { kind: "STAFF", status: "ACTIVE", role: { key: "SUPER_ADMIN" } } })) <= 1;
  switch (b.action) {
    case "role": {
      const role = await prisma.role.findUnique({ where: { key: b.roleKey ?? "" } });
      if (!role || !role.isStaff) throw new ApiError(422, "invalid_role");
      if (role.key === "SUPER_ADMIN" && ctx.user.roleKey !== "SUPER_ADMIN") throw new ApiError(403, "only_super_admin");
      if (role.key !== "SUPER_ADMIN" && (await lastSuper())) throw new ApiError(409, "last_super_admin");
      await prisma.user.update({ where: { id }, data: { roleId: role.id } });
      await revokeAllSessions(id);
      await audit(ctx, { action: "staff.role_changed", entityType: "User", entityId: id, before: { role: u.role.key }, after: { role: role.key }, reason: b.reason });
      break;
    }
    case "suspend":
      if (await lastSuper()) throw new ApiError(409, "last_super_admin");
      await prisma.user.update({ where: { id }, data: { status: "SUSPENDED" } });
      await revokeAllSessions(id);
      await audit(ctx, { action: "staff.suspended", entityType: "User", entityId: id, reason: b.reason });
      break;
    case "activate":
      await prisma.user.update({ where: { id }, data: { status: "ACTIVE", failedLogins: 0, lockedUntil: null } });
      await audit(ctx, { action: "staff.activated", entityType: "User", entityId: id, reason: b.reason });
      break;
    case "reset_2fa":
      await prisma.user.update({ where: { id }, data: { totpEnabledAt: null, totpSecretEnc: null, recoveryCodes: [] } });
      await revokeAllSessions(id);
      await audit(ctx, { action: "staff.2fa_reset", entityType: "User", entityId: id, reason: b.reason });
      break;
    case "reset_password":
      await sendPasswordReset(u, true);
      await audit(ctx, { action: "staff.reset_link_sent", entityType: "User", entityId: id });
      break;
  }
  return json({ ok: true });
});
