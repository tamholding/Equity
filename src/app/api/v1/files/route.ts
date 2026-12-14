import { NextRequest } from "next/server";
import { prisma } from "@/lib/db";
import { ApiError, json, route } from "@/lib/http";
import { can, requireUser } from "@/lib/auth/guard";
import { storeUpload } from "@/lib/files";
import { rateLimit } from "@/lib/rate-limit";

/**
 * Uploads a supporting document (PDF/JPG/PNG/WEBP, max 10 MB). It starts unattached and is
 * linked when a transaction or request is created. Clients may upload proof for their own requests.
 */
export const POST = route(async (req: NextRequest) => {
  const ctx = await requireUser(req);
  if (ctx.user.kind === "STAFF" && !can(ctx, "transactions.create") && !can(ctx, "requests.complete")) throw new ApiError(403, "forbidden");
  rateLimit(`upload:${ctx.user.id}`, 30, 10 * 60_000);
  const form = await req.formData().catch(() => null);
  if (!form) throw new ApiError(400, "invalid_form");
  const stored = await storeUpload(form.get("file"), { images: true, documents: true, maxBytes: 10 * 1024 * 1024 });
  const doc = await prisma.financialDocument.create({ data: { ...stored, uploadedById: ctx.user.id } });
  return json({ id: doc.id, name: doc.originalName, size: doc.size, mimeType: doc.mimeType }, 201);
});
