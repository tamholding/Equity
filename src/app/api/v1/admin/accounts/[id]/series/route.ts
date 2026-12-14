import { NextRequest } from "next/server";
import { prisma } from "@/lib/db";
import { ApiError, json, route } from "@/lib/http";
import { requireStaff } from "@/lib/auth/guard";
import { chartStart, rangeFromQuery } from "@/lib/client-data";
import { seriesFor } from "@/lib/ledger-query";
import { getSetting } from "@/lib/settings";

export const GET = route<{ id: string }>(async (req: NextRequest, { id }) => {
  await requireStaff(req, "clients.view");
  const acc = await prisma.clientAccount.findUnique({ where: { id } });
  if (!acc) throw new ApiError(404, "not_found");
  const tz = (await getSetting("system")).timezone;
  const range = rangeFromQuery(req.nextUrl.searchParams, tz);
  return json({ bucket: range.bucket, points: await seriesFor(acc.id, tz, range, await chartStart(acc.id, acc.createdAt, tz)) });
});
