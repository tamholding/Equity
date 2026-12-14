import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { json, readJson, route } from "@/lib/http";
import { requireUser } from "@/lib/auth/guard";

export const GET = route(async (req: NextRequest) => {
  const ctx = await requireUser(req);
  const [items, unread] = await Promise.all([
    prisma.notification.findMany({ where: { userId: ctx.user.id }, orderBy: { createdAt: "desc" }, take: 40 }),
    prisma.notification.count({ where: { userId: ctx.user.id, readAt: null } }),
  ]);
  return json({ items, unread });
});

/** Mark one (id) or all notifications as read. */
export const POST = route(async (req: NextRequest) => {
  const ctx = await requireUser(req);
  const { id } = await readJson(req, z.object({ id: z.string().max(40).optional() }));
  await prisma.notification.updateMany({ where: { userId: ctx.user.id, readAt: null, ...(id ? { id } : {}) }, data: { readAt: new Date() } });
  return json({ ok: true });
});
