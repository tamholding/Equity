import { NextRequest } from "next/server";
import { prisma } from "@/lib/db";
import { json, route } from "@/lib/http";
import { requireStaff } from "@/lib/auth/guard";
import { PERMISSIONS } from "@/lib/permissions";

export const GET = route(async (req: NextRequest) => {
  await requireStaff(req, "staff.view");
  const roles = await prisma.role.findMany({ where: { isStaff: true }, orderBy: { key: "asc" }, include: { permissions: { include: { permission: { select: { key: true } } } }, _count: { select: { users: true } } } });
  return json({
    groups: PERMISSIONS,
    roles: roles.map((r) => ({ key: r.key, nameAr: r.nameAr, nameEn: r.nameEn, users: r._count.users, permissions: r.permissions.map((p) => p.permission.key) })),
  });
});
