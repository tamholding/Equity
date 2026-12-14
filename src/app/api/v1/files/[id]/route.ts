import { NextRequest } from "next/server";
import { prisma } from "@/lib/db";
import { ApiError, route } from "@/lib/http";
import { can, requireUser } from "@/lib/auth/guard";
import { fileResponse, readStored } from "@/lib/files";
import { audit } from "@/lib/audit";

/** Serves a financial document to staff with documents.view, or to the client who owns the linked request. */
export const GET = route<{ id: string }>(async (req: NextRequest, { id }) => {
  const ctx = await requireUser(req);
  const doc = await prisma.financialDocument.findUnique({
    where: { id },
    include: { depositRequest: { select: { userId: true } }, withdrawalRequest: { select: { userId: true } } },
  });
  if (!doc) throw new ApiError(404, "not_found");
  let allowed = false;
  if (ctx.user.kind === "STAFF") allowed = can(ctx, "documents.view") || doc.uploadedById === ctx.user.id;
  else allowed = doc.uploadedById === ctx.user.id || doc.depositRequest?.userId === ctx.user.id || doc.withdrawalRequest?.userId === ctx.user.id;
  if (!allowed) throw new ApiError(404, "not_found");
  if (ctx.user.kind === "STAFF") await audit(ctx, { action: "document.viewed", entityType: "FinancialDocument", entityId: doc.id });
  const buf = await readStored(doc.storageKey);
  return fileResponse(buf, doc.mimeType, doc.originalName, req.nextUrl.searchParams.get("download") !== "1");
});
