# Test report — 2026-12-10

Environment: local Docker stack (`fcp-portal`), demo database `fcp_demo`, production build of the app image.

| Suite | Command | Result |
|---|---|---|
| TypeScript (strict) | `npx tsc --noEmit` | 0 errors |
| Production build | `docker compose build app` (low-memory, foreground) | OK |
| Unit | `npm run test:unit` | **16 / 16 pass** |
| API + database integration | `node scripts/with-env.mjs npx tsx --test --test-concurrency=1 tests/api/*.test.ts` | **27 / 27 pass** (otp-flow 5 + portal 22) |
| Browser (Chromium) | `node scripts/with-env.mjs npm run test:e2e` | **114 / 114 pass** |
| DB dump restore | `pg_dump fcp_demo` → restore into a throwaway DB | exit 0, no errors; OtpChallenge 12 / DepositRequest 29 / ClientAccount 13 restored intact |

## Unit (`tests/unit`)
- Ledger categories: deposits are never profit, withdrawals never loss; fees/bonuses go to debits/credits.
- A reversal of a profit reduces profit (it carries the original's category).
- Exact decimals (0.1 + 0.2 = 0.3). The amount parser refuses 0, negatives, >4 decimals, exponents and over-long input.
- Performance (Modified Dietz) is null when there is no capital.
- Periods in `Asia/Qatar` (a UTC night that is already "today" in Doha); yesterday/7d/30d/month/last month.
- Custom ranges are inclusive and swapped if reversed; invalid dates and over-long ranges are refused.
- London DST midnight.

## API + database (`tests/api/portal.test.ts`)
- Health; landing renders in AR (`lang=ar dir=rtl`) and EN (`dir=ltr`); CSP nonce, nosniff and frame protection.
- CSRF: a write without the token is refused, and so is a foreign Origin.
- Wrong password and unknown e-mail give the identical generic answer.
- Unauthenticated access to client/admin APIs is refused; `/admin` redirects to sign-in.
- Contact form is stored; the honeypot submission is silently dropped.
- Staff password alone does not open the admin API; a wrong 2FA code is refused.
- 5 failed logins → account locked (423); a staff member unlocks it; the client can sign in again.
- **Client isolation:** client 1 gets 404 for client 2's summary, transactions, chart and statement.
- A client cannot call the admin API. Support cannot record money, Content cannot see clients,
  Support cannot read the audit log, and Finance cannot create a Super Admin.
- The client summary is internally consistent: balance = deposits + profit + credits − withdrawals − loss −
  debits, and available ≤ balance.
- **Maker–checker:** a 6,000.1234 deposit waits for approval and does not move the balance. A repeat with the
  same idempotency key returns the same entry. The maker's own approval is refused; a second admin approves;
  the balance moves by the amount, which is stored with full 4-decimal precision.
- **Reversal:** needs a reason, restores the balance exactly, is linked to the original, and cannot be done twice.
- Validation: negative, zero, over-precise, non-numeric amounts and future dates are refused.
- **Database triggers:** UPDATE/DELETE of a posted entry and of the audit log are refused by PostgreSQL itself.
- Real (non-demo) account: a deposit without evidence is refused; with an external reference it posts.
- A withdrawal request above the available balance (and within the method limit) is refused (`insufficient_balance`).
- **Deposit request lifecycle:** creating it does not move money; the client confirms the e-mailed OTP → PENDING
  (verification does not move money); it cannot be executed before approval; review → approve → execute
  (both step-up protected) posts exactly once (a second execute is refused); the client sees COMPLETED.

## E-mail OTP + per-client controls (`tests/api/otp-flow.test.ts`)
- **Deposit → OTP → verify:** submit creates the request as AWAITING_VERIFICATION and e-mails a 6-digit code; the
  create response never contains the code; the request is hidden from the staff queue until verified; a wrong code
  is rejected (`otp_invalid`); the correct code → PENDING and the request appears in the staff queue flagged
  OTP-verified; a consumed code cannot be reused (the request has left AWAITING_VERIFICATION).
- Balance does not change on submit or on OTP verification (only on documented execution).
- Below-minimum and above-maximum amounts are rejected per the method's limits.
- **Isolation of controls:** restricting one client's account with a documented reason blocks only that client
  (login/balance still readable, creating a request refused); a different client is unaffected; lifting the
  restriction restores the account to ACTIVE.
- A resend requested before the 60-second cooldown is refused (`otp_resend_too_soon`).
- The admin never sees the OTP code anywhere (only an HMAC hash is stored).
- CMS: a saved draft is not visible on the public site; a `javascript:` link is refused; drafts can be discarded.
- The audit log contains the financial actions.
- Statement downloads are a real PDF (`%PDF`) and a real Excel file (`PK` zip).

## Browser (`tests/e2e/run.ts`, screenshots in `test-results/e2e/`)
At **390 px (phone), 768 px (tablet) and 1440 px (desktop)**, in **Arabic and English**:
landing page (top and footer), register, client dashboard (all 4 tabs, after a real UI sign-in), every
admin section (overview, clients, client detail, transactions, approvals, requests, website content,
messages, staff & roles, audit, security, settings, after a UI sign-in with 2FA).
Each page is checked for no JavaScript errors, no console errors, no horizontal page overflow, and the expected text.
Screenshots were also reviewed by eye.

## Fixed during testing
- Tailwind 4 refused `@apply btn` in the button variants: the base utilities are now inlined.
- Arabic currency rendered as "$US": Arabic now uses the narrow symbol.
- Executing a real deposit/withdrawal request now also requires evidence (reference or document), the same rule as manual entries.
- The test suite itself: a fixed test client is reused instead of creating one per run, and bank references are unique per run.

## Known limits / notes
- Rate limits and lockouts are in memory: restart the app between repeated automated runs; use a shared store (e.g. Redis) if several app instances ever run.
- The demo database holds labelled test records from the test runs: 10 "API Test Client" accounts
  (`api-test-*@example.test`, real/non-demo, used to test the evidence rule), and test entries/notifications on demo client 1.
  They are clearly named; posted entries cannot be deleted by design.
- PDF statements embed an Arabic-capable font with correct shaping (verified: no `?` fallback); **Print** and
  **Excel** (RTL sheet) remain available for both languages.
- The withdrawal "insufficient balance" test and the deposit-lifecycle test read the live available balance and the
  method limits at run time, so they stay correct regardless of the demo balances; the bank-transfer demo method's
  maximum is 1,000,000 (above the demo balances) so the affordability rule is exercised distinctly from the limit rule.
