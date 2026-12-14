import { NextRequest } from "next/server";
import { json, route } from "@/lib/http";
import { requireClient } from "@/lib/auth/guard";
import { accountSummary, ownAccount, rangeFromQuery } from "@/lib/client-data";
import { getSetting } from "@/lib/settings";

export const GET = route<{ id: string }>(async (req: NextRequest, { id }) => {
  const ctx = await requireClient(req);
  const acc = await ownAccount(ctx.user.id, id);
  const tz = (await getSetting("system")).timezone;
  return json({ account: acc, ...(await accountSummary(acc.id, rangeFromQuery(req.nextUrl.searchParams, tz))) });
});
