// Browser checks of every interface at phone / tablet / desktop widths, in Arabic and English.
// Fails on: page errors, console errors, horizontal overflow, missing key content.
// Screenshots go to test-results/e2e/. Run: node scripts/with-env.mjs npm run test:e2e
import { mkdirSync } from "node:fs";
import { chromium, type Browser, type BrowserContext, type Page } from "playwright-core";
import { BASE, S, totp } from "../api/helpers";

const OUT = "test-results/e2e";
mkdirSync(OUT, { recursive: true });
const WIDTHS = [390, 768, 1440];
const results: { name: string; ok: boolean; note?: string }[] = [];

async function check(page: Page, name: string, expect: RegExp[], errors: string[]) {
  await page.waitForLoadState("networkidle").catch(() => {});
  await page.waitForTimeout(700);
  const problems: string[] = [];
  const overflow = await page.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth);
  if (overflow > 1) problems.push(`horizontal overflow ${overflow}px`);
  const text = await page.evaluate(() => document.body.innerText);
  for (const r of expect) if (!r.test(text)) problems.push(`missing ${r}`);
  if (errors.length) problems.push(...errors.splice(0));
  await page.screenshot({ path: `${OUT}/${name}.png`, fullPage: false });
  results.push({ name, ok: problems.length === 0, note: problems.join("; ") || undefined });
}

async function ctx(browser: Browser, width: number, lang: "ar" | "en") {
  const c = await browser.newContext({ viewport: { width, height: width < 500 ? 844 : 900 }, locale: lang });
  await c.addCookies([{ name: "fcp_lang", value: lang, url: BASE }]);
  return c;
}
function watch(page: Page) {
  const errors: string[] = [];
  page.on("pageerror", (e) => errors.push(`pageerror: ${e.message}`));
  page.on("console", (m) => { if (m.type() === "error" && !/favicon|401|403/.test(m.text())) errors.push(`console: ${m.text().slice(0, 160)}`); });
  return errors;
}
async function uiLogin(page: Page, email: string) {
  await page.goto(`${BASE}/login`);
  await page.fill('input[name="email"]', email);
  await page.fill('input[name="password"]', process.env.DEMO_PASSWORD ?? "");
  await page.locator('form button.btn-primary').click();
  const code = page.locator('input[name="code"]');
  if (await code.waitFor({ timeout: 4000 }).then(() => true).catch(() => false)) {
    await code.fill(totp(email));
    await page.locator('form button.btn-primary').click();
  }
  await page.waitForURL(/\/(dashboard|admin)/, { timeout: 15000 });
}

async function main() {
  const browser = await chromium.launch();
  try {
    for (const lang of ["ar", "en"] as const) {
      const AR = lang === "ar";
      for (const w of WIDTHS) {
        // Landing
        let c: BrowserContext = await ctx(browser, w, lang);
        let p = await c.newPage();
        let errs = watch(p);
        await p.goto(BASE);
        await check(p, `landing-${lang}-${w}`, [AR ? /فتح حساب/ : /Open account/i], errs);
        await p.evaluate(() => window.scrollTo(0, document.body.scrollHeight));
        await check(p, `landing-footer-${lang}-${w}`, [AR ? /تحذير/ : /risk/i], errs);
        await p.goto(`${BASE}/register`);
        await check(p, `register-${lang}-${w}`, [AR ? /حساب/ : /account/i], errs);
        await c.close();

        // Client dashboard
        c = await ctx(browser, w, lang);
        p = await c.newPage();
        errs = watch(p);
        await uiLogin(p, S.c1);
        await check(p, `client-overview-${lang}-${w}`, [AR ? /الرصيد/ : /balance/i, /DEMO-100001/], errs);
        const tabs = p.locator('[role="tablist"]').first().locator('[role="tab"]');
        const n = await tabs.count();
        for (let i = 1; i < n; i++) {
          await tabs.nth(i).click();
          await check(p, `client-tab${i}-${lang}-${w}`, [], errs);
        }
        await c.close();
      }

      // Admin (tablet + desktop + phone): every section
      for (const w of WIDTHS) {
        const c = await ctx(browser, w, lang);
        const p = await c.newPage();
        const errs = watch(p);
        await uiLogin(p, S.super);
        for (const sec of ["overview", "clients", "transactions", "approvals", "requests", "content", "messages", "staff", "audit", "security", "settings"]) {
          await p.goto(`${BASE}/admin#${sec}`);
          await check(p, `admin-${sec}-${lang}-${w}`, [], errs);
        }
        await p.goto(`${BASE}/admin#clients`);
        const first = p.locator('a[href^="#client/"]').first();
        await first.waitFor({ timeout: 10000 }).catch(() => {});
        if (await first.count()) {
          await first.click();
          await check(p, `admin-client-detail-${lang}-${w}`, [AR ? /الحسابات/ : /Accounts/i], errs);
        } else results.push({ name: `admin-client-detail-${lang}-${w}`, ok: false, note: "no client link found" });
        await c.close();
      }
    }
  } finally {
    await browser.close();
  }
  const bad = results.filter((r) => !r.ok);
  for (const r of results) console.log(`${r.ok ? "✔" : "✖"} ${r.name}${r.note ? ` — ${r.note}` : ""}`);
  console.log(`\n${results.length - bad.length}/${results.length} passed`);
  process.exit(bad.length ? 1 : 0);
}
main().catch((e) => { console.error(e); process.exit(1); });
