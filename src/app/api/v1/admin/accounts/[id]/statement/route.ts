import { NextRequest } from "next/server";
import { prisma } from "@/lib/db";
import { ApiError, route } from "@/lib/http";
import { requireStaff } from "@/lib/auth/guard";
import { filterFromQuery, statementData } from "@/lib/client-data";
import { statementResponse } from "@/lib/statement";
import { audit } from "@/lib/audit";
import { getLocale } from "@/lib/locale";

export const GET = route<{ id: string }>(async (req: NextRequest, { id }) => {
  const ctx = await requireStaff(req, "statements.export");
  if (!(await prisma.clientAccount.findUnique({ where: { id }, select: { id: true } }))) throw new ApiError(404, "not_found");
  const format = req.nextUrl.searchParams.get("format");
  await audit(ctx, { action: "statement.exported", entityType: "ClientAccount", entityId: id, after: { format } });
  return statementResponse(await statementData(id, filterFromQuery(req.nextUrl.searchParams)), format, await getLocale());
});
