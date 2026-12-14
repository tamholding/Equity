import { NextRequest } from "next/server";
import { prisma } from "@/lib/db";
import { ApiError, json, route } from "@/lib/http";
import { requireStaff } from "@/lib/auth/guard";
import { accountSummary, rangeFromQuery } from "@/lib/client-data";
import { getSetting } from "@/lib/settings";

export const GET = route<{ id: string }>(async (req: NextRequest, { id }) => {
  await requireStaff(req, "clients.view");
  const acc = await prisma.clientAccount.findUnique({ where: { id } });
  if (!acc) throw new ApiError(404, "not_found");
  const tz = (await getSetting("system")).timezone;
  return json({ account: acc, ...(await accountSummary(acc.id, rangeFromQuery(req.nextUrl.searchParams, tz))) });
});
