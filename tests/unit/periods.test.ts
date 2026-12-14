import { test } from "node:test";
import assert from "node:assert/strict";
import { resolvePeriod, zonedMidnight, zonedYmd } from "../../src/lib/periods";

const TZ = "Asia/Qatar"; // UTC+3, no DST
const now = new Date("2026-03-15T22:30:00Z"); // 2026-03-16 01:30 in Doha

test("today follows the business time zone, not UTC", () => {
  assert.deepEqual(zonedYmd(now, TZ), { y: 2026, m: 3, d: 16 });
  const r = resolvePeriod("today", TZ, now);
  assert.equal(r.from?.toISOString(), "2026-03-15T21:00:00.000Z");
  assert.equal(r.to.toISOString(), "2026-03-16T21:00:00.000Z");
});

test("yesterday, 7d, 30d, this month, last month", () => {
  assert.equal(resolvePeriod("yesterday", TZ, now).from?.toISOString(), "2026-03-14T21:00:00.000Z");
  assert.equal(resolvePeriod("7d", TZ, now).from?.toISOString(), "2026-03-09T21:00:00.000Z");
  assert.equal(resolvePeriod("30d", TZ, now).from?.toISOString(), "2026-02-14T21:00:00.000Z");
  assert.equal(resolvePeriod("this_month", TZ, now).from?.toISOString(), "2026-02-28T21:00:00.000Z");
  const lm = resolvePeriod("last_month", TZ, now);
  assert.deepEqual([lm.fromYmd, lm.toYmd], [{ y: 2026, m: 2, d: 1 }, { y: 2026, m: 2, d: 28 }]);
});

test("custom range is inclusive, swapped if reversed, validated", () => {
  const r = resolvePeriod("custom", TZ, now, { from: "2026-03-10", to: "2026-03-01" });
  assert.deepEqual(r.fromYmd, { y: 2026, m: 3, d: 1 });
  assert.equal(r.to.toISOString(), zonedMidnight({ y: 2026, m: 3, d: 11 }, TZ).toISOString());
  assert.throws(() => resolvePeriod("custom", TZ, now, { from: "2026-02-30", to: "2026-03-01" }), RangeError);
  assert.throws(() => resolvePeriod("custom", TZ, now, { from: "2000-01-01", to: "2026-03-01" }), RangeError);
});

test("DST zone: midnight in London across the March change", () => {
  assert.equal(zonedMidnight({ y: 2026, m: 3, d: 29 }, "Europe/London").toISOString(), "2026-03-29T00:00:00.000Z");
  assert.equal(zonedMidnight({ y: 2026, m: 3, d: 30 }, "Europe/London").toISOString(), "2026-03-29T23:00:00.000Z");
});
