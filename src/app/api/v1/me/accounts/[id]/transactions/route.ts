import { NextRequest } from "next/server";
import { json, route } from "@/lib/http";
import { requireClient } from "@/lib/auth/guard";
import { filterFromQuery, listTransactions, ownAccount } from "@/lib/client-data";

export const GET = route<{ id: string }>(async (req: NextRequest, { id }) => {
  const ctx = await requireClient(req);
  const acc = await ownAccount(ctx.user.id, id);
  return json(await listTransactions(acc.id, filterFromQuery(req.nextUrl.searchParams)));
});
