import { NextRequest } from "next/server";
import { prisma } from "@/lib/db";
import { json, route } from "@/lib/http";
import { requireUser } from "@/lib/auth/guard";

export const GET = route(async (req: NextRequest) => {
  const ctx = await requireUser(req);
  const sessions = await prisma.loginSession.findMany({
    where: { userId: ctx.user.id, revokedAt: null, expiresAt: { gt: new Date() } },
    orderBy: { lastSeenAt: "desc" },
    select: { id: true, ip: true, userAgent: true, createdAt: true, lastSeenAt: true, rememberMe: true },
  });
  return json({ sessions: sessions.map((s) => ({ ...s, current: s.id === ctx.sessionId })) });
});
