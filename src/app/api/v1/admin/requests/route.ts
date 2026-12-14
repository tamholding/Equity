import { NextRequest } from "next/server";
import { RequestStatus } from "@prisma/client";
import { json, route } from "@/lib/http";
import { requireStaff } from "@/lib/auth/guard";
import { listRequests } from "@/lib/requests";

export const GET = route(async (req: NextRequest) => {
  await requireStaff(req, "requests.view");
  const sp = req.nextUrl.searchParams;
  const s = sp.get("status");
  const status = s && (Object.values(RequestStatus) as string[]).includes(s) ? (s as RequestStatus) : undefined;
  const k = sp.get("kind");
  const kind = k === "deposit" || k === "withdrawal" ? k : undefined;
  // Staff see a request only once the client has verified it (it left AWAITING_VERIFICATION).
  return json({ items: await listRequests({ status, kind, excludeAwaiting: true, isDemo: sp.get("demo") === "1" ? undefined : false }, 100) });
});
