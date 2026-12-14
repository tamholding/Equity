import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { clientIp, json, readJson, route } from "@/lib/http";
import { rateLimit } from "@/lib/rate-limit";

const Body = z.object({
  kind: z.enum(["SUPPORT", "PARTNER"]),
  name: z.string().trim().min(2).max(120),
  email: z.string().trim().toLowerCase().email().max(200),
  phone: z.string().trim().max(40).optional().default(""),
  company: z.string().trim().max(160).optional().default(""),
  subject: z.string().trim().max(160).optional().default(""),
  message: z.string().trim().min(5).max(4000),
  website: z.string().max(200).optional(), // honeypot: bots fill it, people never see it
});

export const POST = route(async (req: NextRequest) => {
  const ip = clientIp(req);
  rateLimit(`contact:${ip}`, 6, 60 * 60_000);
  const b = await readJson(req, Body);
  if (b.website) return json({ ok: true }, 201); // silently drop bot submissions
  await prisma.contactSubmission.create({
    data: {
      kind: b.kind, name: b.name, email: b.email, phone: b.phone || null, company: b.company || null,
      subject: b.subject || (b.kind === "PARTNER" ? "Partnership request" : "Support request"), message: b.message, ip,
    },
  });
  return json({ ok: true }, 201);
});
