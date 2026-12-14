import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { ApiError, clientIp, json, readJson, route, userAgent } from "@/lib/http";
import { rateLimit } from "@/lib/rate-limit";
import { consume } from "@/lib/auth/tokens";
import { securityEvent } from "@/lib/audit";

export const POST = route(async (req: NextRequest) => {
  rateLimit(`verify:${clientIp(req)}`, 20, 10 * 60_000);
  const { token } = await readJson(req, z.object({ token: z.string().max(100) }));
  const userId = await consume(token, "EMAIL_VERIFY");
  if (!userId) throw new ApiError(400, "token_invalid");
  const user = await prisma.user.update({ where: { id: userId }, data: { emailVerifiedAt: new Date() } });
  await securityEvent({ type: "EMAIL_VERIFIED", userId, email: user.email, ip: clientIp(req), userAgent: userAgent(req) });
  return json({ ok: true });
});
