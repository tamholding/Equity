import { authenticator } from "otplib";
import QRCode from "qrcode";
import { decryptSecret, encryptSecret, randomToken, sha256 } from "./crypto";

authenticator.options = { window: 1, step: 30, digits: 6 };

export function newTotpSecret() {
  return authenticator.generateSecret(20);
}

export async function totpQr(email: string, issuer: string, secret: string) {
  const uri = authenticator.keyuri(email, issuer, secret);
  return { uri, qrDataUrl: await QRCode.toDataURL(uri, { margin: 1, width: 220 }) };
}

export function verifyTotp(secretEnc: string | null, code: unknown): boolean {
  if (!secretEnc || typeof code !== "string" || !/^\d{6}$/.test(code.trim())) return false;
  try {
    return authenticator.check(code.trim(), decryptSecret(secretEnc));
  } catch {
    return false;
  }
}

export { encryptSecret };

/** Ten single-use recovery codes; only their hashes are stored. */
export function newRecoveryCodes() {
  const codes = Array.from({ length: 10 }, () => randomToken(6).replace(/[-_]/g, "x").slice(0, 8).toUpperCase());
  return { codes, hashes: codes.map((c) => sha256(c)) };
}
