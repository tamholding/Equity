// Runs a command with variables from .env loaded, and DATABASE_URL pointed at the
// local database port. Secrets are passed through the environment, never printed.
//   node scripts/with-env.mjs npx prisma migrate dev
import { readFileSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const vars = {};
for (const line of readFileSync(join(root, ".env"), "utf8").split(/\r?\n/)) {
  const m = /^([A-Z0-9_]+)=(.*)$/.exec(line);
  if (m) vars[m[1]] = m[2];
}
vars.DATABASE_URL ??= `postgresql://fcp:${encodeURIComponent(vars.POSTGRES_PASSWORD)}@127.0.0.1:${vars.DB_PORT || 5481}/${vars.POSTGRES_DB || "fcp_demo"}?schema=public`;
const [cmd, ...args] = process.argv.slice(2);
const r = spawnSync(cmd, args, { stdio: "inherit", cwd: root, shell: process.platform === "win32", env: { ...process.env, ...vars } });
process.exit(r.status ?? 1);
