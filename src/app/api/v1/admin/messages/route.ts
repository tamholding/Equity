import { NextRequest } from "next/server";
import { prisma } from "@/lib/db";
import { json, route } from "@/lib/http";
import { requireStaff } from "@/lib/auth/guard";

export const GET = route(async (req: NextRequest) => {
  await requireStaff(req, "messages.view");
  const sp = req.nextUrl.searchParams;
  const kind = sp.get("kind");
  const status = sp.get("status");
  const items = await prisma.contactSubmission.findMany({
    where: { ...(kind === "SUPPORT" || kind === "PARTNER" ? { kind } : {}), ...(status === "NEW" || status === "IN_PROGRESS" || status === "CLOSED" ? { status } : {}) },
    orderBy: { createdAt: "desc" }, take: 200,
  });
  return json({ items });
});
