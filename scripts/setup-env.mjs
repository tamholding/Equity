// Creates .env with fresh random secrets if it does not exist. Never overwrites an existing .env.
//   node scripts/setup-env.mjs
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { randomBytes } from "node:crypto";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const target = join(root, ".env");
if (existsSync(target)) {
  console.log(".env already exists — left unchanged.");
  process.exit(0);
}
const pw = (n = 18) => randomBytes(n).toString("base64url");
const values = {
  POSTGRES_PASSWORD: pw(24),
  APP_ENCRYPTION_KEY: randomBytes(32).toString("base64"),
  BOOTSTRAP_ADMIN_PASSWORD: `Adm${pw(12)}9`,
  DEMO_PASSWORD: `Demo${pw(9)}7`,
};
let text = readFileSync(join(root, "config", "env.template"), "utf8");
for (const [k, v] of Object.entries(values)) text = text.replace(new RegExp(`^${k}=.*$`, "m"), `${k}=${v}`);
writeFileSync(target, text, { mode: 0o600 });
console.log(".env created with random secrets.");
