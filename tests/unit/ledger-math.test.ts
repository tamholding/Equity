import { test } from "node:test";
import assert from "node:assert/strict";
import { D, parseAmount, performancePct, summarize, totalFromSummary } from "../../src/lib/ledger-math";

test("summarize folds categories and keeps deposits out of profit", () => {
  const s = summarize([
    { effectiveType: "OPENING_BALANCE", direction: "CREDIT", sum: D("1000") },
    { effectiveType: "DEPOSIT", direction: "CREDIT", sum: D("500") },
    { effectiveType: "WITHDRAWAL", direction: "DEBIT", sum: D("200") },
    { effectiveType: "TRADING_PROFIT", direction: "CREDIT", sum: D("120.5") },
    { effectiveType: "TRADING_LOSS", direction: "DEBIT", sum: D("20.25") },
    { effectiveType: "FEE", direction: "DEBIT", sum: D("15") },
    { effectiveType: "BONUS", direction: "CREDIT", sum: D("100") },
  ]);
  assert.equal(s.deposits.toFixed(2), "500.00");
  assert.equal(s.withdrawals.toFixed(2), "200.00");
  assert.equal(s.profit.toFixed(2), "120.50");
  assert.equal(s.loss.toFixed(2), "20.25");
  assert.equal(s.netProfit.toFixed(2), "100.25");
  assert.equal(s.debits.toFixed(2), "15.00");
  assert.equal(s.credits.toFixed(2), "100.00");
  assert.equal(s.netChange.toFixed(2), "1485.25");
  assert.equal(totalFromSummary(s).toFixed(2), s.netChange.toFixed(2));
});

test("a reversal of a profit reduces profit, not loss", () => {
  const s = summarize([
    { effectiveType: "TRADING_PROFIT", direction: "CREDIT", sum: D("300") },
    { effectiveType: "TRADING_PROFIT", direction: "DEBIT", sum: D("300") }, // reversal carries effectiveType
  ]);
  assert.equal(s.profit.toFixed(2), "0.00");
  assert.equal(s.loss.toFixed(2), "0.00");
  assert.equal(s.netChange.toFixed(2), "0.00");
});

test("decimal precision: 0.1 + 0.2 is exactly 0.3", () => {
  const s = summarize([
    { effectiveType: "DEPOSIT", direction: "CREDIT", sum: D("0.1") },
    { effectiveType: "DEPOSIT", direction: "CREDIT", sum: D("0.2") },
  ]);
  assert.equal(s.deposits.toString(), "0.3");
});

test("parseAmount accepts only positive amounts with ≤4 decimals", () => {
  assert.equal(parseAmount("10.1234")?.toString(), "10.1234");
  for (const bad of ["0", "-5", "1.23456", "abc", "1e5", "", "12345678901234567"]) assert.equal(parseAmount(bad), null, bad);
});

test("performance (Modified Dietz) and null when no capital", () => {
  const s = summarize([{ effectiveType: "TRADING_PROFIT", direction: "CREDIT", sum: D("100") }]);
  assert.equal(performancePct(D("1000"), s)?.toFixed(2), "10.00");
  assert.equal(performancePct(D("0"), s), null);
});
