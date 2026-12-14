// Small HTTP client for integration tests against the running local stack.
// Run with: node scripts/with-env.mjs npm run test:api   (DEMO_PASSWORD comes from .env, never printed)
import { execFileSync } from "node:child_process";
import { authenticator } from "otplib";
import { demoTotpSecret } from "../../src/lib/demo";

export const BASE = process.env.TEST_BASE_URL ?? "http://localhost:3480";
export const PW = process.env.DEMO_PASSWORD ?? "";
if (!PW) throw new Error("DEMO_PASSWORD missing — run through scripts/with-env.mjs");

export const totp = (email: string) => authenticator.generate(demoTotpSecret(email, PW));

export class Client {
  jar = new Map<string, string>();
  async raw(path: string, init: { method?: string; body?: unknown; csrf?: boolean; headers?: Record<string, string> } = {}) {
    const method = init.method ?? (init.body !== undefined ? "POST" : "GET");
    const h: Record<string, string> = { cookie: [...this.jar].map(([k, v]) => `${k}=${v}`).join("; "), ...init.headers };
    if (init.body !== undefined) h["content-type"] = "application/json";
    if (method !== "GET" && init.csrf !== false) h["x-csrf-token"] = this.jar.get("fcp_csrf") ?? "";
    const res = await fetch(BASE + path, { method, headers: h, body: init.body === undefined ? undefined : JSON.stringify(init.body), redirect: "manual" });
    for (const c of res.headers.getSetCookie()) {
      const [kv] = c.split(";");
      const i = kv.indexOf("=");
      const k = kv.slice(0, i), v = kv.slice(i + 1);
      if (/max-age=0|expires=thu, 01 jan 1970/i.test(c) || v === "") this.jar.delete(k); else this.jar.set(k, v);
    }
    return res;
  }
  async call<T = Record<string, unknown>>(path: string, init: Parameters<Client["raw"]>[1] = {}) {
    const res = await this.raw(path, init);
    const text = await res.text();
    let body: T;
    try { body = JSON.parse(text); } catch { body = { text } as T; }
    return { status: res.status, body };
  }
  async init() { await this.raw("/login"); if (!this.jar.get("fcp_csrf")) throw new Error("no csrf cookie"); return this; }
  async login(email: string, password = PW) {
    await this.init();
    const r = await this.call<{ next: string }>("/api/v1/auth/login", { body: { email, password } });
    if (r.status !== 200) throw new Error(`login ${email}: ${r.status} ${JSON.stringify(r.body)}`);
    if (r.body.next === "2fa") {
      const t = await this.call("/api/v1/auth/2fa", { body: { code: totp(email) } });
      if (t.status !== 200) throw new Error(`2fa ${email}: ${t.status} ${JSON.stringify(t.body)}`);
    }
    return this;
  }
}

/** Runs SQL inside the database container (local trust auth; no password leaves .env). */
export function sql(q: string) {
  try {
    return { ok: true, out: execFileSync("docker", ["compose", "exec", "-T", "db", "psql", "-U", "fcp", "-d", process.env.POSTGRES_DB ?? "fcp_demo", "-tAc", q], { encoding: "utf8", stdio: ["ignore", "pipe", "pipe"] }).trim() };
  } catch (e) {
    return { ok: false, out: String((e as { stderr?: string }).stderr ?? e) };
  }
}

/** Mailpit (dev SMTP sink) HTTP API — used to read the OTP a client would receive by e-mail. */
export const MAILPIT = process.env.MAILPIT_URL ?? "http://localhost:8481";
export async function clearMail() { await fetch(`${MAILPIT}/api/v1/messages`, { method: "DELETE" }).catch(() => {}); }
export async function latestOtp(toEmail: string): Promise<string> {
  const r = await fetch(`${MAILPIT}/api/v1/search?query=${encodeURIComponent("to:" + toEmail)}&limit=10`);
  const j = (await r.json()) as { messages?: { ID: string }[] };
  for (const m of j.messages ?? []) {
    const mr = await fetch(`${MAILPIT}/api/v1/message/${m.ID}`);
    const mj = (await mr.json()) as { Text?: string; HTML?: string };
    const code = `${mj.Text ?? ""}\n${mj.HTML ?? ""}`.match(/(?<!\d)(\d{4,8})(?!\d)/);
    if (code) return code[1];
  }
  throw new Error(`no OTP e-mail found for ${toEmail}`);
}

export const S = {
  super: "demo.superadmin@demo.local", admin: "demo.admin@demo.local", finance: "demo.finance@demo.local",
  support: "demo.support@demo.local", content: "demo.content@demo.local",
  c1: "demo.client1@demo.local", c2: "demo.client2@demo.local", c3: "demo.client3@demo.local",
};
