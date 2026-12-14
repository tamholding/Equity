import { NextRequest } from "next/server";
import { prisma } from "@/lib/db";
import { clientIp, json, route, userAgent } from "@/lib/http";
import { clearSessionCookie, getAuth } from "@/lib/auth/session";
import { securityEvent } from "@/lib/audit";

export const POST = route(async (req: NextRequest) => {
  const auth = await getAuth();
  if (auth) {
    await prisma.loginSession.update({ where: { id: auth.sessionId }, data: { revokedAt: new Date() } });
    await securityEvent({ type: "LOGOUT", userId: auth.user.id, email: auth.user.email, ip: clientIp(req), userAgent: userAgent(req) });
  }
  await clearSessionCookie();
  return json({ ok: true });
});
