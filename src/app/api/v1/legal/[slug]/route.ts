import { NextRequest } from "next/server";
import { prisma } from "@/lib/db";
import { ApiError, json, route } from "@/lib/http";

export const GET = route<{ slug: string }>(async (_req: NextRequest, { slug }) => {
  const doc = await prisma.legalDocument.findUnique({ where: { slug } });
  if (!doc || !doc.isPublished) throw new ApiError(404, "not_found");
  return json({ titleAr: doc.titleAr, titleEn: doc.titleEn, bodyAr: doc.bodyAr, bodyEn: doc.bodyEn, version: doc.version, updatedAt: doc.updatedAt });
}, { csrf: false });
