import { NextRequest } from "next/server";
import { prisma } from "@/lib/db";
import { ApiError, json, route } from "@/lib/http";
import { getAuth } from "@/lib/auth/session";
import { encryptSecret, newTotpSecret, totpQr } from "@/lib/auth/totp";
import { getSetting } from "@/lib/settings";
import { rateLimit } from "@/lib/rate-limit";

/** Starts enrolment: stores a new (not yet active) secret and returns its QR code. */
export const POST = route(async (_req: NextRequest) => {
  const auth = await getAuth();
  if (!auth || (auth.user.totpEnabled && !auth.twoFactorPassed)) throw new ApiError(401, "unauthenticated");
  if (auth.user.totpEnabled) throw new ApiError(409, "already_enabled");
  rateLimit(`2fa-setup:${auth.user.id}`, 10, 10 * 60_000);
  const secret = newTotpSecret();
  await prisma.user.update({ where: { id: auth.user.id }, data: { totpSecretEnc: encryptSecret(secret) } });
  const brand = await getSetting("brand");
  const { qrDataUrl } = await totpQr(auth.user.email, brand.siteNameEn || "Client Portal", secret);
  return json({ qrDataUrl, secret });
});
