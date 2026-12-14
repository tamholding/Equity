// Demo-environment helpers. Never used when APP_ENV=production.
import { createHmac } from "node:crypto";

export const DEMO_STAFF = [
  { email: "demo.superadmin@demo.local", fullName: "Demo Super Admin", role: "SUPER_ADMIN" },
  { email: "demo.admin@demo.local", fullName: "Demo Admin", role: "ADMIN" },
  { email: "demo.finance@demo.local", fullName: "Demo Finance Manager", role: "FINANCE_MANAGER" },
  { email: "demo.support@demo.local", fullName: "Demo Support Agent", role: "SUPPORT_AGENT" },
  { email: "demo.content@demo.local", fullName: "Demo Content Manager", role: "CONTENT_MANAGER" },
] as const;

export const DEMO_CLIENTS = [
  { email: "demo.client1@demo.local", fullName: "Omar Haddad (Demo)", currency: "USD", opening: "25000", phone: "+974 5000 0001", country: "QA" },
  { email: "demo.client2@demo.local", fullName: "Lina Saleh (Demo)", currency: "EUR", opening: "12000", phone: "+962 7900 0002", country: "JO" },
  { email: "demo.client3@demo.local", fullName: "Karim Nasser (Demo)", currency: "USD", opening: "48000", phone: "+971 5000 0003", country: "AE" },
] as const;

const B32 = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567";

/** Deterministic base32 TOTP secret for a demo staff account (derived from DEMO_PASSWORD). */
export function demoTotpSecret(email: string, demoPassword: string): string {
  const bytes = createHmac("sha256", `fcp-demo-totp:${demoPassword}`).update(email).digest().subarray(0, 20);
  let bits = "";
  for (const b of bytes) bits += b.toString(2).padStart(8, "0");
  let out = "";
  for (let i = 0; i + 5 <= bits.length; i += 5) out += B32[parseInt(bits.slice(i, i + 5), 2)];
  return out;
}

/** Small deterministic PRNG so demo data is reproducible. */
export function prng(seed: number) {
  let s = seed >>> 0;
  return () => {
    s = (s + 0x6d2b79f5) >>> 0;
    let t = s;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
