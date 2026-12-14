import { NextRequest } from "next/server";
import { Prisma } from "@prisma/client";
import { prisma } from "@/lib/db";
import { json, route } from "@/lib/http";
import { requireStaff } from "@/lib/auth/guard";

export const GET = route(async (req: NextRequest) => {
  await requireStaff(req, "security.view");
  const sp = req.nextUrl.searchParams;
  const q = sp.get("q")?.trim().slice(0, 100);
  const page = Math.max(1, Number(sp.get("page")) || 1);
  const where: Prisma.SecurityEventWhereInput = q ? { OR: [{ type: { contains: q, mode: "insensitive" } }, { email: { contains: q, mode: "insensitive" } }, { ip: { contains: q } }] } : {};
  const [total, items] = await Promise.all([
    prisma.securityEvent.count({ where }),
    prisma.securityEvent.findMany({ where, orderBy: { createdAt: "desc" }, take: 40, skip: (page - 1) * 40 }),
  ]);
  return json({ total, page, pageSize: 40, items });
});
