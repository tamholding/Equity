import { NextRequest } from "next/server";
import { prisma } from "@/lib/db";
import { ApiError, json, route } from "@/lib/http";
import { can, requireUser } from "@/lib/auth/guard";
import { storeUpload } from "@/lib/files";
import { rateLimit } from "@/lib/rate-limit";
import { audit } from "@/lib/audit";

/** Image upload for website content (cms.edit) or a user's own profile picture (purpose=avatar, 2 MB). */
export const POST = route(async (req: NextRequest) => {
  const ctx = await requireUser(req);
  rateLimit(`media:${ctx.user.id}`, 40, 10 * 60_000);
  const form = await req.formData().catch(() => null);
  if (!form) throw new ApiError(400, "invalid_form");
  const avatar = form.get("purpose") === "avatar";
  if (!avatar && !(ctx.user.kind === "STAFF" && can(ctx, "cms.edit"))) throw new ApiError(403, "forbidden");
  const stored = await storeUpload(form.get("file"), { images: true, documents: false, maxBytes: (avatar ? 2 : 8) * 1024 * 1024 });
  const m = await prisma.mediaAsset.create({
    data: { storageKey: stored.storageKey, originalName: stored.originalName, mimeType: stored.mimeType, size: stored.size, uploadedById: ctx.user.id },
  });
  if (!avatar) await audit(ctx, { action: "media.uploaded", entityType: "MediaAsset", entityId: m.id, after: { name: m.originalName, size: m.size } });
  return json({ id: m.id, url: `/api/v1/media/${m.id}`, name: m.originalName }, 201);
});

export const GET = route(async (req: NextRequest) => {
  const ctx = await requireUser(req);
  if (!(ctx.user.kind === "STAFF" && can(ctx, "cms.view"))) throw new ApiError(403, "forbidden");
  const items = await prisma.mediaAsset.findMany({ orderBy: { createdAt: "desc" }, take: 200 });
  return json({ items: items.map((m) => ({ ...m, url: `/api/v1/media/${m.id}` })) });
});
