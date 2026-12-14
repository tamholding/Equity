import { test } from "node:test";
import assert from "node:assert/strict";
import { _hashCodeForTests as hashCode, resendWaitMs, otpStatus } from "../../src/lib/otp";

test("hashCode is deterministic and hides the code", () => {
  const h = hashCode("123456");
  assert.equal(h, hashCode("123456")); // same input → same hash
  assert.notEqual(h, "123456"); // never the plaintext
  assert.equal(h.length, 64); // sha256 hex
  assert.notEqual(h, hashCode("123457")); // different code → different hash
});

test("resendWaitMs counts down from the last send", () => {
  const now = Date.now();
  // sent just now → must wait ~60s
  const wait = resendWaitMs(new Date(now), 60);
  assert.ok(wait > 58_000 && wait <= 60_000, `expected ~60s, got ${wait}`);
  // sent 2 minutes ago → no wait
  assert.equal(resendWaitMs(new Date(now - 120_000), 60), 0);
});

test("otpStatus reports delivery, expiry and remaining attempts without the code", () => {
  const now = Date.now();
  const s = otpStatus(
    { expiresAt: new Date(now + 300_000), lastSentAt: new Date(now), maxAttempts: 5, attempts: 2 },
    { length: 6, resendSeconds: 60 },
    true,
  );
  assert.equal(s.sent, true);
  assert.equal(s.length, 6);
  assert.equal(s.maxAttempts, 5);
  assert.ok(!("code" in s), "status must never carry the code");
});
