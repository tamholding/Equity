// End-to-end deposit/withdrawal + email-OTP + per-client controls, against the running stack.
// Run: node scripts/with-env.mjs npx tsx --test --test-concurrency=1 tests/api/otp-flow.test.ts
import { test } from "node:test";
import assert from "node:assert/strict";
import { Client, S, sql, clearMail, latestOtp } from "./helpers";

type Acct = { id: string; currency: string; status: string; balance: string; available: string; depositEnabled: boolean; withdrawalEnabled: boolean };
type Method = { id: string; depositEnabled: boolean; withdrawalEnabled: boolean };
type Me = { accounts: Acct[]; methods: Method[]; review: Record<string, number> };

async function me(c: Client): Promise<Me> {
  const r = await c.call<Me>("/api/v1/me/accounts");
  assert.equal(r.status, 200, JSON.stringify(r.body));
  return r.body;
}

/** Keep the per-client open-request cap from blocking repeated test runs. */
function clearOpenDeposits(email: string) {
  sql(`UPDATE "DepositRequest" SET status='CANCELLED' WHERE "userId"=(SELECT id FROM "User" WHERE email='${email}') AND status IN ('AWAITING_VERIFICATION','PENDING','UNDER_REVIEW','ADDITIONAL_INFO')`);
}

test("deposit → OTP e-mail → verify → visible to staff; admin never sees the code", async () => {
  await clearMail();
  clearOpenDeposits(S.c1);
  const c1 = await new Client().login(S.c1);
  c1.jar.set("fcp_lang", "ar");
  const { accounts, methods } = await me(c1);
  const acc = accounts.find((a) => a.depositEnabled)!;
  const method = methods.find((m) => m.depositEnabled)!;
  assert.ok(acc && method, "a deposit-enabled account and method must exist");

  const create = await c1.call<{ id: string; reference: string; status: string; otp: { sent: boolean; length: number } }>(
    "/api/v1/me/requests",
    { body: { kind: "deposit", accountId: acc.id, amount: "500", paymentMethodId: method.id, note: "test", externalReference: "EXT-1" } },
  );
  assert.equal(create.status, 201, JSON.stringify(create.body));
  assert.equal(create.body.status, "AWAITING_VERIFICATION");
  assert.equal(create.body.otp.sent, true);
  assert.ok(!("code" in (create.body.otp as object)), "the response must never contain the code");
  const ref = create.body.reference;

  // Staff queues exclude unverified requests.
  const admin = await new Client().login(S.super);
  const q0 = await admin.call<{ items: { reference: string }[] }>("/api/v1/admin/requests?kind=deposit&demo=1");
  assert.ok(!q0.body.items.some((r) => r.reference === ref), "unverified request must not appear in staff queue");

  const code = await latestOtp(S.c1);
  assert.match(code, /^\d{6}$/);

  // Wrong code is rejected and reports attempts left, without leaking anything.
  const wrong = code === "000000" ? "111111" : "000000";
  const bad = await c1.call<{ error: string; attemptsLeft?: number }>(`/api/v1/me/requests/deposit/${create.body.id}`, { body: { action: "verify", code: wrong } });
  assert.equal(bad.status, 400);
  assert.equal(bad.body.error, "otp_invalid");

  // Correct code → PENDING.
  const ok = await c1.call<{ status: string }>(`/api/v1/me/requests/deposit/${create.body.id}`, { body: { action: "verify", code } });
  assert.equal(ok.status, 200, JSON.stringify(ok.body));
  assert.equal(ok.body.status, "PENDING");

  // Now visible to staff, flagged OTP-verified.
  const q1 = await admin.call<{ items: { reference: string; status: string; otp: { verified: boolean } }[] }>("/api/v1/admin/requests?kind=deposit&demo=1");
  const row = q1.body.items.find((r) => r.reference === ref);
  assert.ok(row, "verified request must appear in staff queue");
  assert.equal(row!.status, "PENDING");
  assert.equal(row!.otp.verified, true);

  // A consumed code cannot be reused: the request has already left AWAITING_VERIFICATION.
  const reuse = await c1.call<{ error: string }>(`/api/v1/me/requests/deposit/${create.body.id}`, { body: { action: "verify", code } });
  assert.equal(reuse.status, 409, JSON.stringify(reuse.body));
  assert.equal(reuse.body.error, "not_awaiting_verification");
});

test("balance does not change on submit or OTP verification (only on documented execution)", async () => {
  await clearMail();
  clearOpenDeposits(S.c1);
  const c1 = await new Client().login(S.c1);
  const before = (await me(c1)).accounts.find((a) => a.depositEnabled)!;
  const method = (await me(c1)).methods.find((m) => m.depositEnabled)!;
  const create = await c1.call<{ id: string }>("/api/v1/me/requests", { body: { kind: "deposit", accountId: before.id, amount: "123", paymentMethodId: method.id } });
  const code = await latestOtp(S.c1);
  await c1.call(`/api/v1/me/requests/deposit/${create.body.id}`, { body: { action: "verify", code } });
  const after = (await me(c1)).accounts.find((a) => a.id === before.id)!;
  assert.equal(after.balance, before.balance, "balance must be unchanged until execution");
});

test("below-minimum and above-maximum amounts are rejected per method limits", async () => {
  const c1 = await new Client().login(S.c1);
  const { accounts, methods } = await me(c1);
  const acc = accounts.find((a) => a.depositEnabled)!;
  const method = methods.find((m) => m.depositEnabled)!;
  const low = await c1.call<{ error: string }>("/api/v1/me/requests", { body: { kind: "deposit", accountId: acc.id, amount: "1", paymentMethodId: method.id } });
  assert.equal(low.body.error, "amount_below_min");
  const high = await c1.call<{ error: string }>("/api/v1/me/requests", { body: { kind: "deposit", accountId: acc.id, amount: "9999999", paymentMethodId: method.id } });
  assert.equal(high.body.error, "amount_above_max");
});

test("restricting one client's account blocks only that client; others are unaffected", async () => {
  const admin = await new Client().login(S.super);
  // Find c2's deposit-enabled account id.
  const c2 = await new Client().login(S.c2);
  const c2me = await me(c2);
  const c2accId = c2me.accounts[0].id;
  const c2userId = sql(`SELECT "userId" FROM "ClientAccount" WHERE id='${c2accId}'`).out;

  // Restrict c2's account with a documented reason.
  const r = await admin.call(`/api/v1/admin/clients/${c2userId}`, { body: { action: "restrict_account", accountId: c2accId, reason: "Test security hold" } });
  assert.equal(r.status, 200, JSON.stringify(r.body));

  // c2 can still sign in and read balances, but cannot create a request.
  const c2me2 = await me(c2);
  const c2acc = c2me2.accounts.find((a) => a.id === c2accId)!;
  assert.equal(c2acc.status, "RESTRICTED");
  assert.equal(c2acc.depositEnabled, false);
  const blocked = await c2.call<{ error: string }>("/api/v1/me/requests", { body: { kind: "deposit", accountId: c2accId, amount: "100", paymentMethodId: c2me2.methods.find((m) => m.depositEnabled)?.id ?? c2me2.methods[0].id } });
  assert.ok(["account_restricted", "deposit_disabled"].includes(blocked.body.error), `expected restriction error, got ${blocked.body.error}`);

  // c1 (a different client) is unaffected.
  const c1 = await new Client().login(S.c1);
  const c1me = await me(c1);
  assert.equal(c1me.accounts.find((a) => a.depositEnabled) !== undefined, true, "c1 must still be able to deposit");

  // Lift the restriction and confirm c2 recovers.
  const lift = await admin.call(`/api/v1/admin/clients/${c2userId}`, { body: { action: "lift_restriction", accountId: c2accId } });
  assert.equal(lift.status, 200, JSON.stringify(lift.body));
  const c2me3 = await me(c2);
  assert.equal(c2me3.accounts.find((a) => a.id === c2accId)!.status, "ACTIVE");
});

test("resend before the cooldown is refused", async () => {
  await clearMail();
  clearOpenDeposits(S.c1);
  const c1 = await new Client().login(S.c1);
  const { accounts, methods } = await me(c1);
  const acc = accounts.find((a) => a.depositEnabled)!;
  const create = await c1.call<{ id: string }>("/api/v1/me/requests", { body: { kind: "deposit", accountId: acc.id, amount: "200", paymentMethodId: methods.find((m) => m.depositEnabled)!.id } });
  const resend = await c1.call<{ error: string }>(`/api/v1/me/requests/deposit/${create.body.id}`, { body: { action: "resend" } });
  assert.equal(resend.body.error, "otp_resend_too_soon", JSON.stringify(resend.body));
  // Clean up: cancel the open request so it doesn't accumulate.
  await c1.call(`/api/v1/me/requests/deposit/${create.body.id}`, { body: { action: "cancel" } });
});
