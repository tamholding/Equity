import { NextRequest } from "next/server";
import { json, route } from "@/lib/http";
import { requireClient } from "@/lib/auth/guard";
import { chartStart, ownAccount, rangeFromQuery } from "@/lib/client-data";
import { seriesFor } from "@/lib/ledger-query";
import { getSetting } from "@/lib/settings";

export const GET = route<{ id: string }>(async (req: NextRequest, { id }) => {
  const ctx = await requireClient(req);
  const acc = await ownAccount(ctx.user.id, id);
  const tz = (await getSetting("system")).timezone;
  const range = rangeFromQuery(req.nextUrl.searchParams, tz);
  const points = await seriesFor(acc.id, tz, range, await chartStart(acc.id, acc.createdAt, tz));
  return json({ bucket: range.bucket, points });
});
