import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { clientIp, json, readJson, route, userAgent } from "@/lib/http";
import { rateLimit } from "@/lib/rate-limit";
import { sendPasswordReset } from "@/lib/auth/tokens";
import { securityEvent } from "@/lib/audit";

/** Always answers ok (no account enumeration). */
export const POST = route(async (req: NextRequest) => {
  const ip = clientIp(req);
  rateLimit(`forgot:${ip}`, 10, 60 * 60_000);
  const { email } = await readJson(req, z.object({ email: z.string().trim().toLowerCase().email().max(200) }));
  rateLimit(`forgot:${email}`, 3, 60 * 60_000);
  const user = await prisma.user.findUnique({ where: { email } });
  if (user && user.status !== "SUSPENDED") {
    await sendPasswordReset(user);
    await securityEvent({ type: "PASSWORD_RESET_REQUESTED", userId: user.id, email, ip, userAgent: userAgent(req) });
  }
  return json({ ok: true });
});
