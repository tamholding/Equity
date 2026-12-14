import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { ApiError, json, readJson, route } from "@/lib/http";
import { requireStaff, requireStepUp } from "@/lib/auth/guard";
import { audit } from "@/lib/audit";
import { ALL_PERMISSIONS } from "@/lib/permissions";

/** Replaces a role's permissions. Super Admin always keeps everything; clients have none. */
export const PUT = route<{ key: string }>(async (req: NextRequest, { key }) => {
  const ctx = await requireStaff(req, "roles.manage");
  const b = await readJson(req, z.object({ permissions: z.array(z.string().max(60)).max(100), stepUpCode: z.string().max(10).optional() }));
  await requireStepUp(ctx, b.stepUpCode);
  if (key === "SUPER_ADMIN" || key === "CLIENT") throw new ApiError(409, "role_locked");
  const role = await prisma.role.findUnique({ where: { key }, include: { permissions: { include: { permission: true } } } });
  if (!role || !role.isStaff) throw new ApiError(404, "not_found");
  const wanted = [...new Set(b.permissions)];
  if (wanted.some((p) => !ALL_PERMISSIONS.includes(p))) throw new ApiError(422, "invalid_permission");
  const perms = await prisma.permission.findMany({ where: { key: { in: wanted } } });
  await prisma.$transaction([
    prisma.rolePermission.deleteMany({ where: { roleId: role.id } }),
    prisma.rolePermission.createMany({ data: perms.map((p) => ({ roleId: role.id, permissionId: p.id })) }),
  ]);
  await audit(ctx, { action: "role.permissions_changed", entityType: "Role", entityId: role.id, before: role.permissions.map((p) => p.permission.key), after: wanted });
  return json({ ok: true });
});
