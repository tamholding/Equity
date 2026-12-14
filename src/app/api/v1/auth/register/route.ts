import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { ApiError, clientIp, json, readJson, route, userAgent } from "@/lib/http";
import { rateLimit } from "@/lib/rate-limit";
import { hashPassword, passwordProblems } from "@/lib/auth/crypto";
import { sendVerification } from "@/lib/auth/tokens";
import { getSetting } from "@/lib/settings";
import { audit, securityEvent } from "@/lib/audit";
import { createClientAccount } from "@/lib/accounts";
import { getLocale } from "@/lib/locale";

const Body = z.object({
  fullName: z.string().trim().min(2).max(120),
  email: z.string().trim().toLowerCase().email().max(200),
  phone: z.string().trim().max(40).optional().default(""),
  country: z.string().trim().max(60).optional().default(""),
  password: z.string().max(200),
  accept: z.literal(true),
  website: z.string().max(0).optional(), // honeypot
});

/** Public sign-up (when enabled). Creates a PENDING account that staff must activate. */
export const POST = route(async (req: NextRequest) => {
  const ip = clientIp(req);
  rateLimit(`register:${ip}`, 5, 60 * 60_000);
  const sys = await getSetting("system");
  if (!sys.publicRegistration) throw new ApiError(403, "registration_closed");
  const body = await readJson(req, Body);
  const problem = passwordProblems(body.password);
  if (problem) throw new ApiError(422, problem);
  if (await prisma.user.findUnique({ where: { email: body.email } })) throw new ApiError(409, "email_taken");

  const locale = await getLocale();
  const role = await prisma.role.findUniqueOrThrow({ where: { key: "CLIENT" } });
  const user = await prisma.user.create({
    data: {
      email: body.email, fullName: body.fullName, kind: "CLIENT", status: "ACTIVE", roleId: role.id, locale,
      passwordHash: await hashPassword(body.password),
      profile: { create: { phone: body.phone || null, country: body.country || null, kycStatus: "PENDING" } },
    },
  });
  await createClientAccount(user.id, sys.defaultCurrency, null, "PENDING");
  await audit(null, { action: "client.self_registered", entityType: "User", entityId: user.id, after: { email: user.email } });
  await securityEvent({ type: "REGISTERED", userId: user.id, email: user.email, ip, userAgent: userAgent(req) });
  await sendVerification(user);
  return json({ ok: true }, 201);
});
