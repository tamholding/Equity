import { NextRequest } from "next/server";
import { prisma } from "@/lib/db";
import { ApiError, json, route } from "@/lib/http";
import { requireStaff } from "@/lib/auth/guard";
import { filterFromQuery, listTransactions } from "@/lib/client-data";

export const GET = route<{ id: string }>(async (req: NextRequest, { id }) => {
  await requireStaff(req, "transactions.view");
  if (!(await prisma.clientAccount.findUnique({ where: { id }, select: { id: true } }))) throw new ApiError(404, "not_found");
  return json(await listTransactions(id, filterFromQuery(req.nextUrl.searchParams), { staff: true }));
});
