import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { ApiError, json, readJson, route } from "@/lib/http";
import { requireStaff } from "@/lib/auth/guard";
import { audit } from "@/lib/audit";

export const PATCH = route<{ id: string }>(async (req: NextRequest, { id }) => {
  const ctx = await requireStaff(req, "messages.manage");
  const { status } = await readJson(req, z.object({ status: z.enum(["NEW", "IN_PROGRESS", "CLOSED"]) }));
  const m = await prisma.contactSubmission.findUnique({ where: { id } });
  if (!m) throw new ApiError(404, "not_found");
  await prisma.contactSubmission.update({ where: { id }, data: { status, handledById: ctx.user.id } });
  await audit(ctx, { action: "message.status_changed", entityType: "ContactSubmission", entityId: id, before: { status: m.status }, after: { status } });
  return json({ ok: true });
});
