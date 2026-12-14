// Writes demo-credentials.local.md (git-ignored) with the demo logins and the
// authenticator setup keys of the demo staff, plus the current 6-digit codes.
//   node scripts/with-env.mjs npx tsx scripts/demo-access.ts
import { writeFileSync } from "node:fs";
import { authenticator } from "otplib";
import { DEMO_CLIENTS, DEMO_STAFF, demoTotpSecret } from "../src/lib/demo";

const pw = process.env.DEMO_PASSWORD ?? "";
const url = process.env.APP_URL ?? "http://localhost:3480";
if (!pw) throw new Error("DEMO_PASSWORD missing");
const lines = [
  "# Demo access (local only — do not share or commit)", "",
  `Site: ${url}  ·  Login: ${url}/login  ·  Admin: ${url}/admin  ·  Mailpit: http://localhost:${process.env.MAIL_UI_PORT ?? 8481}`, "",
  `Password for every demo account: \`${pw}\``, "",
  "## Staff (2FA required — add the key to an authenticator app, or use the code below; codes change every 30 s)", "",
  "| Role | E-mail | Authenticator key | Code now |", "|---|---|---|---|",
  ...DEMO_STAFF.map((s) => { const k = demoTotpSecret(s.email, pw); return `| ${s.role} | ${s.email} | \`${k}\` | ${authenticator.generate(k)} |`; }),
  "", "## Clients (no 2FA until the client enables it)", "", "| Name | E-mail | Currency |", "|---|---|---|",
  ...DEMO_CLIENTS.map((c) => `| ${c.fullName} | ${c.email} | ${c.currency} |`),
  "", `Generated ${new Date().toISOString()}. Re-run for fresh codes.`,
];
writeFileSync("demo-credentials.local.md", lines.join("\n") + "\n", { mode: 0o600 });
console.log("Wrote demo-credentials.local.md");
