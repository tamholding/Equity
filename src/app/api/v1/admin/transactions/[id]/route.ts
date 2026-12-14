import { NextRequest } from "next/server";
import { z } from "zod";
import { json, readJson, route } from "@/lib/http";
import { requireStaff, requireStepUp } from "@/lib/auth/guard";
import { approveTransaction, rejectTransaction, reverseTransaction } from "@/lib/ledger-post";

const Body = z.object({
  action: z.enum(["approve", "reject", "reverse"]),
  reason: z.string().trim().max(1000).optional().default(""),
  stepUpCode: z.string().max(10).optional(),
});

export const POST = route<{ id: string }>(async (req: NextRequest, { id }) => {
  const b = await readJson(req, Body);
  const ctx = await requireStaff(req, b.action === "reverse" ? "transactions.reverse" : "transactions.approve");
  await requireStepUp(ctx, b.stepUpCode);
  const reason = b.reason ?? "";
  if (b.action !== "approve" && reason.length < 3) return json({ error: "reason_required" }, 422);
  const r = b.action === "approve" ? await approveTransaction(ctx, id)
    : b.action === "reject" ? await rejectTransaction(ctx, id, reason)
      : await reverseTransaction(ctx, id, reason);
  return json({ id: r.id, status: r.status, reference: r.reference });
});
