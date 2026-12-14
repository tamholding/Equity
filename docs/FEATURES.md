# Features

## Website (single landing page, AR/EN)
- Header with top bar (support, language, sign in), sticky navigation, mobile menu, login modal.
- Sections, all editable, hideable and re-orderable from the CMS: Hero, Promotions (shown only when
  marked authorised and within dates, with terms), Why us, Markets news, Products (detail with availability),
  Open an account in 3 steps, Funding / payment methods (shows integration status), Platforms (tabs),
  Education (articles and youtube-nocookie videos), Security, About (company, contact, team), Contact form
  (spam honeypot, rate limited), Partners, Support (channels and FAQ), and custom sections.
- Footer: legal pages (modal), social links, language and country selectors, risk warning.
- Demo-environment banner. Draft preview for staff (`/?preview=1`) including draft colours and fonts.
- SEO: title/description/OG/Twitter, editable in the CMS. `noindex` while in the demo environment.

## Accounts and sign-in
- Registration (can be switched off), e-mail verification, forgot/reset password, remember me.
- 2FA (authenticator app + recovery codes): required for staff, optional for clients.
- Lockout, rate limits, sessions list with "sign out other devices", login history, notifications bell.

## Client dashboard
- One or more accounts (each with its own currency); account details and status; Demo label.
- **16 figures:** total and available balance; today's, yesterday's and all-time profit, loss and net;
  deposits, withdrawals, credits, debits; performance %. Periods: today, yesterday, 7 days, 30 days,
  this/last month, 3 months, this year, since opening, or custom dates.
- Chart: balance over time, or flows (profit/loss/deposits/withdrawals) per day/hour.
- Transaction history: search, type/direction/date/amount filters, sorting, running balance, detail view
  with documents, statement download (PDF / Excel), print.
- **Deposit / withdrawal requests:** shows balance (and available-for-withdrawal), amount, currency, registered
  method, min/max, the actual fee and resulting net, the expected review window, an external reference and a proof
  upload, with a live summary before "continue". Validates the amount against the available balance for withdrawals.
  Records a review request only — it never executes a real payment.
- **E-mail OTP confirmation:** after "continue" a 6-digit code is e-mailed to the registered address (5-minute
  validity, on-screen countdown, resend after 60 s, limited attempts, single-use, bound to the client + request +
  amount + operation). Only after the correct code does the request move to Pending review and appear in Admin.
  A send failure shows a clear message and is logged; the code is never shown to staff.
- Status timeline (nine statuses with colours/icons), submit date, expected duration and review date, elapsed time
  and last update; reply to an information request; cancel.
- Profile, password change, 2FA on/off, sessions, login history.

## Admin back office
- Overview: KPIs per currency (never mixing currencies), monthly deposits/withdrawals chart, new clients, latest entries.
- Clients: search, demo filter, create client (with account and set-password e-mail), profile/KYC/notes,
  suspend/activate with reason, unlock, send notification (AR+EN), password reset link, add accounts,
  suspend/close accounts, the client's figures and full history.
- Ledger: record entries (12 types) with date, description, external reference, documents and notes;
  dual approval; approve/reject; reversal; linked adjustment; idempotency. Approvals queue. Global
  transaction list.
- Requests: separate Deposit and Withdrawal queues (client, e-mail, account, reference, amount, currency, method,
  OTP-verification status, date, documents, review window, status, action log); unverified requests are never
  shown. Lifecycle: review → request info / security review / reject → approve → record execution. Approval and
  execution require a fresh TOTP step-up; the balance moves only on a verified, documented execution (idempotent,
  no double posting).
- **Per-client financial permissions & security controls:** allow deposit / allow withdrawal, account status
  (active / restricted / suspended), e-mail + OTP status, security-review flag, marketing opt-in; documented
  restrictions (reason, start, duration, next review, responsible staff, supporting documents) that notify the
  client and keep login/balance/history visible; search by e-mail / name / account number.
- **Email & OTP management:** registered e-mail, verification status, OTP send status, last send, attempt count,
  delivery failures and reason, provider status. Marketing e-mails can be disabled per client independently;
  security and verification e-mails can never be silently disabled.
- Website content (CMS): sections (edit AR/EN separately, show/hide, re-order, add custom, draft → preview
  → publish/discard); brand and colours (colour pickers, fonts, logo); contact and SEO; collections
  (products, platforms, payment methods, promotions, news & education, legal pages, FAQ, social links);
  media library (upload/pick images for every image field).
- Messages from the contact/partner forms, with status.
- Staff & roles: create staff, change role, suspend/activate, reset 2FA or password, permission matrix per role.
- Audit log (with before/after) and security events, searchable.
- System settings: registration on/off, time zone (rebuilds the daily history), currencies, default currency,
  account-number prefix, dual-approval threshold; OTP settings (length, validity, resend cooldown, max attempts,
  e-mail subject AR/EN) and review-duration windows (deposit 1–24 h, withdrawal 24–72 h); SMTP status.

## Operations
- Docker Compose stack bound to 127.0.0.1 only; health checks; memory limits.
- Automatic verified backups (DB dump + uploads + SHA256, every 24 h, 14 kept), restore script, optional local HTTPS.
- Demo / production separation (`APP_ENV`, separate database name, demo seed refused in production).
