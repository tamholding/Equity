import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { json, readJson, route } from "@/lib/http";
import { requireUser } from "@/lib/auth/guard";
import { audit } from "@/lib/audit";

export const GET = route(async (req: NextRequest) => {
  const ctx = await requireUser(req);
  const user = await prisma.user.findUniqueOrThrow({
    where: { id: ctx.user.id },
    select: { id: true, email: true, fullName: true, locale: true, createdAt: true, totpEnabledAt: true, isDemo: true, profile: true },
  });
  return json({ user });
});

// Fields a client may edit; name and e-mail are changed by staff (identity data).
const Patch = z.object({
  phone: z.string().trim().max(40).optional(),
  city: z.string().trim().max(80).optional(),
  address: z.string().trim().max(240).optional(),
  locale: z.enum(["ar", "en"]).optional(),
  avatarId: z.string().max(40).nullable().optional(),
});

export const PATCH = route(async (req: NextRequest) => {
  const ctx = await requireUser(req);
  const body = await readJson(req, Patch);
  const before = await prisma.clientProfile.findUnique({ where: { userId: ctx.user.id } });
  if (body.avatarId) {
    const media = await prisma.mediaAsset.findFirst({ where: { id: body.avatarId, uploadedById: ctx.user.id } });
    if (!media) body.avatarId = before?.avatarId ?? null;
  }
  const { locale, ...profile } = body;
  if (locale) await prisma.user.update({ where: { id: ctx.user.id }, data: { locale } });
  const after = await prisma.clientProfile.upsert({ where: { userId: ctx.user.id }, update: profile, create: { userId: ctx.user.id, ...profile } });
  await audit(ctx, { action: "profile.updated_by_owner", entityType: "ClientProfile", entityId: after.id, before, after });
  return json({ profile: after });
});
