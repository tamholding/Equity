import { NextRequest } from "next/server";
import { prisma } from "@/lib/db";
import { json, route } from "@/lib/http";
import { requireUser } from "@/lib/auth/guard";

const TYPES = ["LOGIN_SUCCESS", "LOGIN_FAILED", "TWO_FACTOR_FAILED", "LOGOUT", "ACCOUNT_LOCKED", "PASSWORD_CHANGED", "PASSWORD_RESET", "TWO_FACTOR_ENABLED", "TWO_FACTOR_DISABLED", "SESSION_REVOKED"];

export const GET = route(async (req: NextRequest) => {
  const ctx = await requireUser(req);
  const events = await prisma.securityEvent.findMany({
    where: { userId: ctx.user.id, type: { in: TYPES } },
    orderBy: { createdAt: "desc" }, take: 30,
    select: { id: true, type: true, ip: true, userAgent: true, createdAt: true },
  });
  return json({ events });
});
