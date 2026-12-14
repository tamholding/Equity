import { test } from "node:test";
import assert from "node:assert/strict";
import { hasArabic, shapeText } from "../../src/lib/arabic-text";

const cp = (s: string) => [...s].map((c) => c.codePointAt(0)!.toString(16));

test("hasArabic detects Arabic script only", () => {
  assert.equal(hasArabic("كشف حساب"), true);
  assert.equal(hasArabic("Statement 2026"), false);
  assert.equal(hasArabic(""), false);
});

test("Latin-only text is returned unchanged (no reshaping, no reordering)", () => {
  assert.equal(shapeText("DEMO-100001 / USD 25,000.00"), "DEMO-100001 / USD 25,000.00");
});

test("Arabic is reshaped to joined forms and reordered to visual order", () => {
  // Logical "كشف" (0x643 0x634 0x641) becomes joined presentation forms, then bidi
  // reverses the run so a left-to-right renderer shows it reading right-to-left.
  const out = shapeText("كشف");
  assert.deepEqual(cp(out), ["fed2", "feb8", "fedb"]);
  // every output code point is an Arabic presentation form (U+FB50..U+FEFF)
  for (const c of out) assert.ok(c.codePointAt(0)! >= 0xfb50 && c.codePointAt(0)! <= 0xfeff);
});

test("embedded Western digits keep their order inside right-to-left text", () => {
  // The number must stay "25", never flip to "52", even surrounded by Arabic.
  const out = shapeText("مبلغ 25 ريال");
  assert.ok(out.includes("25"), `expected "25" to survive, got: ${out}`);
  assert.ok(!out.includes("52"), `digits were reversed: ${out}`);
});
