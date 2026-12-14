import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { clientIp, json, readJson, route } from "@/lib/http";
import { rateLimit } from "@/lib/rate-limit";
import { sendVerification } from "@/lib/auth/tokens";

/** Always answers ok (no account enumeration). */
export const POST = route(async (req: NextRequest) => {
  rateLimit(`resend:${clientIp(req)}`, 5, 60 * 60_000);
  const { email } = await readJson(req, z.object({ email: z.string().trim().toLowerCase().email().max(200) }));
  rateLimit(`resend:${email}`, 3, 60 * 60_000);
  const user = await prisma.user.findUnique({ where: { email } });
  if (user && !user.emailVerifiedAt) await sendVerification(user);
  return json({ ok: true });
});
