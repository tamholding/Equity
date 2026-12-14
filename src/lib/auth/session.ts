import { cookies } from "next/headers";
import { prisma } from "../db";
import { env } from "../env";
import { randomToken, sha256 } from "./crypto";

export const SESSION_COOKIE = "fcp_session";

const HOUR = 3600_000;
const ABSOLUTE_MS = { short: 12 * HOUR, remember: 30 * 24 * HOUR };
/** Idle timeout: staff 30 min, clients 2 h (remembered client sessions only hit the absolute limit). */
const IDLE_MS = { STAFF: 30 * 60_000, CLIENT: 2 * HOUR };

export type AuthContext = {
  sessionId: string;
  twoFactorPassed: boolean;
  stepUpAt: Date | null;
  user: {
    id: string;
    email: string;
    fullName: string;
    kind: "STAFF" | "CLIENT";
    status: "PENDING" | "ACTIVE" | "SUSPENDED";
    locale: string;
    isDemo: boolean;
    totpEnabled: boolean;
    emailVerified: boolean;
    roleKey: string;
    roleNameEn: string;
    roleNameAr: string;
  };
  permissions: Set<string>;
};

export async function createSession(opts: {
  userId: string; ip: string; userAgent: string; rememberMe: boolean; twoFactorPassed: boolean;
}) {
  const token = randomToken(32);
  const ttl = opts.rememberMe ? ABSOLUTE_MS.remember : ABSOLUTE_MS.short;
  const session = await prisma.loginSession.create({
    data: {
      userId: opts.userId,
      tokenHash: sha256(token),
      ip: opts.ip,
      userAgent: opts.userAgent,
      rememberMe: opts.rememberMe,
      twoFactorPassed: opts.twoFactorPassed,
      expiresAt: new Date(Date.now() + ttl),
    },
  });
  const jar = await cookies();
  jar.set(SESSION_COOKIE, token, {
    httpOnly: true,
    secure: env.secureCookies,
    sameSite: "lax",
    path: "/",
    ...(opts.rememberMe ? { expires: session.expiresAt } : {}),
  });
  return session;
}

export async function clearSessionCookie() {
  const jar = await cookies();
  jar.set(SESSION_COOKIE, "", { httpOnly: true, secure: env.secureCookies, sameSite: "lax", path: "/", maxAge: 0 });
}

/** Loads the current session (or null). Expired or idle sessions are revoked. */
export async function getAuth(): Promise<AuthContext | null> {
  const jar = await cookies();
  const token = jar.get(SESSION_COOKIE)?.value;
  if (!token || token.length > 100) return null;
  const s = await prisma.loginSession.findUnique({
    where: { tokenHash: sha256(token) },
    include: {
      user: {
        include: { role: { include: { permissions: { include: { permission: true } } } } },
      },
    },
  });
  if (!s || s.revokedAt) return null;
  const now = Date.now();
  const idle = s.rememberMe && s.user.kind === "CLIENT" ? Infinity : IDLE_MS[s.user.kind];
  if (s.expiresAt.getTime() <= now || now - s.lastSeenAt.getTime() > idle || s.user.status === "SUSPENDED") {
    await prisma.loginSession.update({ where: { id: s.id }, data: { revokedAt: new Date() } });
    return null;
  }
  if (now - s.lastSeenAt.getTime() > 60_000) {
    await prisma.loginSession.update({ where: { id: s.id }, data: { lastSeenAt: new Date() } });
  }
  const u = s.user;
  return {
    sessionId: s.id,
    twoFactorPassed: s.twoFactorPassed,
    stepUpAt: s.stepUpAt,
    user: {
      id: u.id,
      email: u.email,
      fullName: u.fullName,
      kind: u.kind,
      status: u.status,
      locale: u.locale,
      isDemo: u.isDemo,
      totpEnabled: !!u.totpEnabledAt,
      emailVerified: !!u.emailVerifiedAt,
      roleKey: u.role.key,
      roleNameEn: u.role.nameEn,
      roleNameAr: u.role.nameAr,
    },
    permissions: new Set(u.role.permissions.map((rp) => rp.permission.key)),
  };
}

export async function revokeAllSessions(userId: string, exceptSessionId?: string) {
  await prisma.loginSession.updateMany({
    where: { userId, revokedAt: null, ...(exceptSessionId ? { id: { not: exceptSessionId } } : {}) },
    data: { revokedAt: new Date() },
  });
}
