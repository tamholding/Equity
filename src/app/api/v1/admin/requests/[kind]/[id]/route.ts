import { NextRequest } from "next/server";
import { z } from "zod";
import { ApiError, json, readJson, route } from "@/lib/http";
import { requireStaff, requireStepUp } from "@/lib/auth/guard";
import { staffAction } from "@/lib/requests";

const Body = z.object({
  action: z.enum(["review", "info", "security", "approve", "reject", "execute"]),
  note: z.string().trim().max(2000).optional().default(""),
  externalReference: z.string().trim().max(120).optional().default(""),
  occurredAt: z.string().max(40).optional(),
  documentIds: z.array(z.string().max(40)).max(10).optional().default([]),
  stepUpCode: z.string().max(10).optional(),
});

export const POST = route<{ kind: string; id: string }>(async (req: NextRequest, { kind, id }) => {
  if (kind !== "deposit" && kind !== "withdrawal") throw new ApiError(404, "not_found");
  const b = await readJson(req, Body);
  const ctx = await requireStaff(req, b.action === "execute" || b.action === "approve" ? "requests.complete" : "requests.review");
  // Approving a payout and recording its execution both move/authorise real money,
  // so both carry the extra step-up (a fresh TOTP, valid for a short window).
  if (b.action === "execute" || b.action === "approve") await requireStepUp(ctx, b.stepUpCode);
  const occurredAt = b.occurredAt ? new Date(b.occurredAt) : undefined;
  if (occurredAt && Number.isNaN(+occurredAt)) throw new ApiError(422, "invalid_date");
  const r = await staffAction(ctx, kind, id, b.action, { note: b.note, externalReference: b.externalReference, occurredAt, documentIds: b.documentIds });
  return json(r);
});
