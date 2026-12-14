import { NextRequest } from "next/server";
import { route } from "@/lib/http";
import { requireClient } from "@/lib/auth/guard";
import { filterFromQuery, ownAccount, statementData } from "@/lib/client-data";
import { statementResponse } from "@/lib/statement";
import { rateLimit } from "@/lib/rate-limit";
import { getLocale } from "@/lib/locale";

export const GET = route<{ id: string }>(async (req: NextRequest, { id }) => {
  const ctx = await requireClient(req);
  rateLimit(`statement:${ctx.user.id}`, 30, 10 * 60_000);
  const acc = await ownAccount(ctx.user.id, id);
  const format = req.nextUrl.searchParams.get("format");
  const data = await statementData(acc.id, filterFromQuery(req.nextUrl.searchParams));
  return statementResponse(data, format, await getLocale());
});
