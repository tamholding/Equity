import { NextRequest } from "next/server";
import { prisma } from "@/lib/db";
import { ApiError, route } from "@/lib/http";
import { fileResponse, readStored } from "@/lib/files";

/** Public website images (content-type checked at upload; never SVG). Cached by browsers and next/image. */
export const GET = route<{ id: string }>(async (_req: NextRequest, { id }) => {
  const m = await prisma.mediaAsset.findUnique({ where: { id } });
  if (!m || !m.mimeType.startsWith("image/")) throw new ApiError(404, "not_found");
  const buf = await readStored(m.storageKey);
  return fileResponse(buf, m.mimeType, m.originalName, true, "public, max-age=604800, immutable");
}, { csrf: false });
