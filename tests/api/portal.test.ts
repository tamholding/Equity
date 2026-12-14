// Integration tests against the running local stack (demo environment).
import { before, describe, test } from "node:test";
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { BASE, Client, S, sql, totp, clearMail, latestOtp } from "./helpers";

type Acc = { id: string; accountNumber: string; currency: string };
type Sum = { cards: Record<string, string>; period: Record<string, string> };
const now = () => new Date().toISOString();

let c1: Client, c2: Client, sup: Client, fin: Client, supp: Client, cont: Client;
let a1: Acc, a2: Acc;
const balance = async (acc: Acc) => (await sup.call<Sum>(`/api/v1/admin/accounts/${acc.id}/summary?period=all`)).body.cards.totalBalance;

before(async () => {
  [c1, c2, sup, fin, supp, cont] = await Promise.all([S.c1, S.c2, S.super, S.finance, S.support, S.content].map((e) => new Client().login(e)));
  a1 = (await c1.call<{ accounts: Acc[] }>("/api/v1/me/accounts")).body.accounts[0];
  a2 = (await c2.call<{ accounts: Acc[] }>("/api/v1/me/accounts")).body.accounts[0];
});

describe("public site & platform security", () => {
  test("health, landing AR/EN and security headers", async () => {
    assert.equal((await fetch(`${BASE}/api/health`)).status, 200);
    for (const lang of ["ar", "en"]) {
      const r = await fetch(`${BASE}/`, { headers: { cookie: `fcp_lang=${lang}` } });
      assert.equal(r.status, 200);
      const html = await r.text();
      assert.match(html, new RegExp(`<html[^>]*lang="${lang}"`));
      assert.match(html, lang === "ar" ? /dir="rtl"/ : /dir="ltr"/);
      assert.match(r.headers.get("content-security-policy") ?? "", /nonce-/);
      assert.equal(r.headers.get("x-content-type-options"), "nosniff");
      assert.ok(r.headers.get("x-frame-options") || /frame-ancestors/.test(r.headers.get("content-security-policy") ?? ""));
    }
  });
  test("CSRF: POST without the token is refused", async () => {
    const c = await new Client().init();
    assert.equal((await c.call("/api/v1/auth/login", { body: { email: S.c1, password: "x" }, csrf: false })).status, 403);
    assert.equal((await c.call("/api/v1/auth/login", { body: { email: S.c1, password: "x" }, headers: { origin: "https://evil.example" } })).status, 403);
  });
  test("wrong password gives a generic error; unknown e-mail gives the same", async () => {
    const c = await new Client().init();
    const a = await c.call("/api/v1/auth/login", { body: { email: S.c2, password: "wrong-password-1" } });
    const b = await c.call("/api/v1/auth/login", { body: { email: "nobody@demo.local", password: "wrong-password-1" } });
    assert.equal(a.status, 401);
    assert.deepEqual(a.body, b.body);
  });
  test("unauthenticated API access is refused", async () => {
    const c = await new Client().init();
    assert.equal((await c.call("/api/v1/me/accounts")).status, 401);
    assert.equal((await c.call("/api/v1/admin/overview")).status, 401);
    assert.equal((await c.raw("/admin")).status, 307);
  });
  test("contact form: stored; honeypot silently dropped", async () => {
    const c = await new Client().init();
    const tag = randomUUID().slice(0, 8);
    assert.equal((await c.call("/api/v1/contact", { body: { kind: "SUPPORT", name: "API Test", email: "t@example.test", message: `hello ${tag}` } })).status, 201);
    assert.equal((await c.call("/api/v1/contact", { body: { kind: "SUPPORT", name: "Bot", email: "b@example.test", message: `bot ${tag}`, website: "x" } })).status, 201);
    assert.equal(sql(`SELECT count(*) FROM "ContactSubmission" WHERE message LIKE '%${tag}'`).out, "1");
  });
});

describe("staff authentication", () => {
  test("staff password alone does not open the admin API (2FA required)", async () => {
    const c = await new Client().init();
    const r = await c.call<{ next: string }>("/api/v1/auth/login", { body: { email: S.support, password: process.env.DEMO_PASSWORD } });
    assert.equal(r.body.next, "2fa");
    assert.ok([401, 403].includes((await c.call("/api/v1/admin/overview")).status));
    assert.equal((await c.call("/api/v1/auth/2fa", { body: { code: "000000" } })).status, 401);
  });
  test("lockout after 5 failures, unlock by staff", async () => {
    const c = await new Client().init();
    for (let i = 0; i < 5; i++) await c.call("/api/v1/auth/login", { body: { email: S.c3, password: `bad-password-${i}` } });
    const locked = await c.call("/api/v1/auth/login", { body: { email: S.c3, password: process.env.DEMO_PASSWORD } });
    assert.equal(locked.status, 423);
    const id = sql(`SELECT id FROM "User" WHERE email='${S.c3}'`).out;
    assert.equal((await sup.call(`/api/v1/admin/clients/${id}`, { body: { action: "unlock" } })).status, 200);
    assert.equal((await new Client().login(S.c3)) instanceof Client, true);
  });
});

describe("client isolation & RBAC", () => {
  test("a client cannot read another client's account", async () => {
    for (const p of ["summary", "transactions", "series", "statement?format=xlsx"]) {
      const r = await c1.call(`/api/v1/me/accounts/${a2.id}/${p}`);
      assert.equal(r.status, 404, p);
    }
  });
  test("a client cannot use the admin API", async () => {
    assert.equal((await c1.call("/api/v1/admin/clients")).status, 403);
    assert.equal((await c1.call("/api/v1/admin/transactions", { body: {} })).status, 403);
  });
  test("roles: support cannot record money; content cannot see clients; support cannot read audit", async () => {
    assert.equal((await supp.call("/api/v1/admin/transactions", { body: { accountId: a1.id, type: "DEPOSIT", amount: "1", occurredAt: now(), description: "nope" } })).status, 403);
    assert.equal((await cont.call("/api/v1/admin/clients")).status, 403);
    assert.equal((await supp.call("/api/v1/admin/audit")).status, 403);
    assert.equal((await fin.call("/api/v1/admin/staff", { body: { fullName: "X", email: "x@x.test", roleKey: "SUPER_ADMIN" } })).status, 403);
  });
});

describe("ledger", () => {
  test("client summary is internally consistent", async () => {
    const s = (await c1.call<Sum>(`/api/v1/me/accounts/${a1.id}/summary?period=all`)).body.cards;
    const total = +s.totalDeposits + +s.totalProfit + +s.totalCredits - +s.totalWithdrawals - +s.totalLoss - +s.totalDebits;
    assert.equal(total.toFixed(2), (+s.totalBalance).toFixed(2));
    assert.equal((+s.totalNet).toFixed(2), (+s.totalProfit - +s.totalLoss).toFixed(2));
    assert.ok(+s.available <= +s.totalBalance);
  });
  test("big deposit waits for a second approver (maker–checker), then posts exactly", async () => {
    const before = await balance(a1);
    const key = randomUUID();
    const body = { accountId: a1.id, type: "DEPOSIT", amount: "6000.1234", occurredAt: now(), description: "API test deposit", idempotencyKey: key };
    const r = await fin.call<{ id: string; status: string }>("/api/v1/admin/transactions", { body });
    assert.equal(r.status, 201, JSON.stringify(r.body));
    assert.equal(r.body.status, "PENDING_APPROVAL");
    assert.equal(await balance(a1), before, "pending entry does not move the balance");
    const dup = await fin.call<{ id: string; duplicate: boolean }>("/api/v1/admin/transactions", { body });
    assert.equal(dup.body.id, r.body.id);
    assert.equal(dup.body.duplicate, true);
    assert.equal((await fin.call(`/api/v1/admin/transactions/${r.body.id}`, { body: { action: "approve" } })).status, 403, "maker cannot approve");
    assert.equal((await sup.call(`/api/v1/admin/transactions/${r.body.id}`, { body: { action: "approve" } })).status, 200);
    assert.ok(Math.abs(+(await balance(a1)) - +before - 6000.1234) <= 0.01, "balance moved by the amount (display is rounded to 2 dp)");
    assert.equal(sql(`SELECT amount FROM "FinancialTransaction" WHERE id='${r.body.id}'`).out, "6000.1234", "stored with full precision");
  });
  test("reversal restores the balance and is linked; a reversal cannot be reversed", async () => {
    const before = await balance(a1);
    const r = await fin.call<{ id: string; status: string }>("/api/v1/admin/transactions", { body: { accountId: a1.id, type: "BALANCE_CREDIT", amount: "25", occurredAt: now(), description: "API test credit" } });
    assert.equal(r.body.status, "POSTED");
    assert.equal((+(await balance(a1)) - +before).toFixed(2), "25.00");
    assert.equal((await fin.call(`/api/v1/admin/transactions/${r.body.id}`, { body: { action: "reverse" } })).status, 422, "reason required");
    const rev = await fin.call<{ id: string }>(`/api/v1/admin/transactions/${r.body.id}`, { body: { action: "reverse", reason: "API test reversal" } });
    assert.equal(rev.status, 200);
    assert.equal(await balance(a1), before);
    assert.equal((await fin.call(`/api/v1/admin/transactions/${r.body.id}`, { body: { action: "reverse", reason: "again" } })).status, 409);
    assert.equal(sql(`SELECT "relatedId" FROM "FinancialTransaction" WHERE id='${rev.body.id}'`).out, r.body.id);
  });
  test("validation: negative / over-precise amounts and future dates are refused", async () => {
    for (const amount of ["-5", "1.23456", "0", "abc"]) {
      const r = await fin.call("/api/v1/admin/transactions", { body: { accountId: a1.id, type: "BALANCE_CREDIT", amount, occurredAt: now(), description: "bad amount" } });
      assert.equal(r.status, 422, amount);
    }
    const f = await fin.call("/api/v1/admin/transactions", { body: { accountId: a1.id, type: "BALANCE_CREDIT", amount: "1", occurredAt: new Date(Date.now() + 864e5).toISOString(), description: "future" } });
    assert.equal(f.status, 422);
  });
  test("database refuses edits of posted entries and of the audit log", () => {
    const id = sql(`SELECT id FROM "FinancialTransaction" WHERE status='POSTED' LIMIT 1`).out;
    assert.equal(sql(`UPDATE "FinancialTransaction" SET amount = amount + 1 WHERE id='${id}'`).ok, false);
    assert.equal(sql(`DELETE FROM "FinancialTransaction" WHERE id='${id}'`).ok, false);
    assert.equal(sql(`UPDATE "AuditLog" SET action='x' WHERE id IN (SELECT id FROM "AuditLog" LIMIT 1)`).ok, false);
    assert.equal(sql(`DELETE FROM "AuditLog" WHERE id IN (SELECT id FROM "AuditLog" LIMIT 1)`).ok, false);
  });
  test("real (non-demo) accounts need evidence for deposits", async () => {
    // One fixed test client is reused across runs, so repeated runs do not add new clients.
    const email = "api-test-real@example.test";
    let id = sql(`SELECT id FROM "User" WHERE email='${email}'`).out;
    if (!id) {
      const c = await sup.call<{ id: string }>("/api/v1/admin/clients", { body: { fullName: "API Test Client", email, currency: "USD", activate: true } });
      assert.equal(c.status, 201, JSON.stringify(c.body));
      id = c.body.id;
    }
    const acc = (await sup.call<{ accounts: Acc[] }>(`/api/v1/admin/clients/${id}`)).body.accounts[0];
    const base = { accountId: acc.id, type: "DEPOSIT", amount: "100", occurredAt: now(), description: "API test real deposit" };
    assert.equal((await fin.call("/api/v1/admin/transactions", { body: base })).status, 422);
    const ok = await fin.call<{ status: string }>("/api/v1/admin/transactions", { body: { ...base, externalReference: `BANK-REF-${randomUUID().slice(0, 8)}` } });
    assert.equal(ok.status, 201);
    assert.equal(ok.body.status, "POSTED");
  });
});

describe("deposit / withdrawal requests", () => {
  test("withdrawal above the available balance is refused", async () => {
    const body = (await c1.call<{ accounts: { id: string; available: string }[]; methods: { id: string }[] }>("/api/v1/me/accounts")).body;
    const acc = body.accounts.find((x) => x.id === a1.id)!;
    const m = body.methods;
    // Just over what is available (and within the method limit) → affordability refusal, not a limit refusal.
    const amount = (Number(acc.available) + 1000).toFixed(2);
    const r = await c1.call("/api/v1/me/requests", { body: { kind: "withdrawal", accountId: a1.id, amount, paymentMethodId: m[0].id, destination: "IBAN test" } });
    assert.equal(r.status, 409, JSON.stringify(r.body));
  });
  test("deposit request: review → approve → execute posts once to the ledger", async () => {
    // keep the open-request cap from blocking repeated test runs
    sql(`UPDATE "DepositRequest" SET status='CANCELLED' WHERE "accountId"='${a1.id}' AND status IN ('AWAITING_VERIFICATION','PENDING','UNDER_REVIEW') AND "clientNote"='api-test'`);
    await clearMail();
    const m = (await c1.call<{ methods: { id: string }[] }>("/api/v1/me/accounts")).body.methods;
    const before = await balance(a1);
    const r = await c1.call<{ id: string }>("/api/v1/me/requests", { body: { kind: "deposit", accountId: a1.id, amount: "300", paymentMethodId: m[0].id, note: "api-test" } });
    assert.equal(r.status, 201, JSON.stringify(r.body));
    assert.equal(await balance(a1), before, "a request never moves money");
    // The client confirms with the e-mailed OTP before staff can act on the request.
    const code = await latestOtp(S.c1);
    assert.equal((await c1.call(`/api/v1/me/requests/deposit/${r.body.id}`, { body: { action: "verify", code } })).status, 200);
    assert.equal(await balance(a1), before, "OTP verification never moves money");
    const act = (action: string, extra = {}) => fin.call(`/api/v1/admin/requests/deposit/${r.body.id}`, { body: { action, ...extra } });
    // Approve and execute are step-up protected (fresh TOTP). A valid code passes the
    // step-up, so the first execute is refused on state (not yet approved), not on auth.
    assert.equal((await act("execute", { stepUpCode: totp(S.finance) })).status, 409, "cannot execute before approval");
    assert.equal((await act("review")).status, 200);
    assert.equal((await act("approve", { stepUpCode: totp(S.finance) })).status, 200);
    const ref = `DEMO-BANK-${randomUUID().slice(0, 8)}`;
    assert.equal((await act("execute", { externalReference: ref, stepUpCode: totp(S.finance) })).status, 200);
    assert.equal((await act("execute", { externalReference: ref, stepUpCode: totp(S.finance) })).status, 409, "no double execution");
    assert.equal((+(await balance(a1)) - +before).toFixed(2), "300.00");
    const mine = (await c1.call<{ items: { id: string; status: string }[] }>("/api/v1/me/requests")).body.items.find((x) => x.id === r.body.id);
    assert.equal(mine?.status, "COMPLETED");
  });
});

describe("CMS & audit", () => {
  test("drafts are invisible until published; unsafe links refused", async () => {
    const list = (await cont.call<{ items: { key: string; type: string; content: { ar: Record<string, unknown>; en: Record<string, unknown> } }[] }>("/api/v1/admin/cms/sections")).body.items;
    const hero = list.find((s) => s.type === "hero")!;
    const marker = `Draft ${randomUUID().slice(0, 6)}`;
    const draft = { ar: { ...hero.content.ar, title: marker }, en: hero.content.en };
    assert.equal((await cont.call(`/api/v1/admin/cms/sections/${hero.key}`, { method: "PUT", body: draft })).status, 200);
    assert.doesNotMatch(await (await fetch(`${BASE}/`, { headers: { cookie: "fcp_lang=ar" } })).text(), new RegExp(marker));
    const bad = { ar: { ...hero.content.ar, ctaHref: "javascript:alert(1)" }, en: hero.content.en };
    assert.equal((await cont.call(`/api/v1/admin/cms/sections/${hero.key}`, { method: "PUT", body: bad })).status, 422);
    assert.equal((await cont.call(`/api/v1/admin/cms/sections/${hero.key}`, { body: { action: "discard" } })).status, 200);
  });
  test("financial actions are in the audit log", async () => {
    const r = await sup.call<{ items: { action: string }[] }>("/api/v1/admin/audit?q=transaction");
    assert.equal(r.status, 200);
    assert.ok(r.body.items.length > 0);
  });
  test("statement downloads: PDF and Excel", async () => {
    const pdf = await c1.raw(`/api/v1/me/accounts/${a1.id}/statement?format=pdf&period=30d`);
    assert.equal(pdf.status, 200);
    assert.equal(Buffer.from(await pdf.arrayBuffer()).subarray(0, 4).toString(), "%PDF");
    const xlsx = await c1.raw(`/api/v1/me/accounts/${a1.id}/statement?format=xlsx&period=30d`);
    assert.equal(xlsx.status, 200);
    assert.equal(Buffer.from(await xlsx.arrayBuffer()).subarray(0, 2).toString(), "PK");
  });
  test("Arabic statement PDF embeds the Arabic font (no '?' fallback)", async () => {
    c1.jar.set("fcp_lang", "ar");
    try {
      const res = await c1.raw(`/api/v1/me/accounts/${a1.id}/statement?format=pdf&period=all`);
      assert.equal(res.status, 200);
      const buf = Buffer.from(await res.arrayBuffer());
      assert.equal(buf.subarray(0, 4).toString(), "%PDF");
      // Embedding the Arabic font subset makes the file far larger than the old Latin-only
      // export (which was a few KB); this confirms a real font is embedded, not a "?" fallback.
      assert.ok(buf.length > 40_000, `expected an embedded-font PDF, got ${buf.length} bytes`);
    } finally {
      c1.jar.delete("fcp_lang");
    }
  });
});
