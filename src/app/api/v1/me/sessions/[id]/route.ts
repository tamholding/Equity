import { NextRequest } from "next/server";
import { prisma } from "@/lib/db";
import { ApiError, json, route } from "@/lib/http";
import { requireUser } from "@/lib/auth/guard";
import { securityEvent } from "@/lib/audit";

export const DELETE = route<{ id: string }>(async (req: NextRequest, { id }) => {
  const ctx = await requireUser(req);
  const n = await prisma.loginSession.updateMany({ where: { id, userId: ctx.user.id, revokedAt: null }, data: { revokedAt: new Date() } });
  if (n.count === 0) throw new ApiError(404, "not_found");
  await securityEvent({ type: "SESSION_REVOKED", userId: ctx.user.id, email: ctx.user.email, ip: ctx.ip, userAgent: ctx.ua, meta: { sessionId: id } });
  return json({ ok: true, signedOutSelf: id === ctx.sessionId });
});
