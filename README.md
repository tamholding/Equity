# Financial Client Portal

A bilingual (Arabic RTL / English) financial information website with a client-accounts portal and an
admin back office with a full CMS. **It is not a trading platform**: it shows each client's account,
balances and history, which staff record in a documented, auditable ledger.

Local only. Nothing is deployed, no domain is connected, and no real money is collected.

## Interfaces

| Interface | URL | Who |
|---|---|---|
| Website (single landing page) | http://localhost:3480 | Public |
| Sign in / register | http://localhost:3480/login · /register | Clients and staff |
| Client dashboard | http://localhost:3480/dashboard | Clients |
| Admin back office + CMS | http://localhost:3480/admin | Staff (2FA required) |
| Draft preview of the website | http://localhost:3480/?preview=1 | Staff with `cms.view` |
| Test mailbox (Mailpit) | http://localhost:8481 | All e-mails sent locally |

## Run

Needs Docker Desktop and Node 22+.

```powershell
.\scripts\start.ps1      # first run creates .env with random secrets, builds and starts everything
.\scripts\stop.ps1       # stops it; data stays in Docker volumes
.\scripts\backup.ps1     # one verified backup now (also automatic every 24 h, 14 kept) -> .\backups
.\scripts\restore.ps1 -Stamp 20261209T131440Z   # restore a backup (asks you to type RESTORE)
```

`start.ps1` writes **`demo-credentials.local.md`**, which lists the demo accounts, their password, and the
authenticator keys and current codes for the demo staff. That file is git-ignored; do not share it.
To get fresh 6-digit codes:

```powershell
node scripts/with-env.mjs npx tsx scripts/demo-access.ts
```

### Demo accounts (demo environment only)

| Role | E-mail |
|---|---|
| Super Admin | demo.superadmin@demo.local |
| Admin | demo.admin@demo.local |
| Finance Manager | demo.finance@demo.local |
| Support Agent | demo.support@demo.local |
| Content Manager | demo.content@demo.local |
| Client (USD) | demo.client1@demo.local |
| Client (EUR) | demo.client2@demo.local |
| Client (USD) | demo.client3@demo.local |

Every demo record is flagged `isDemo`, shown with a "Demo" badge, and excluded from admin totals
unless "Include demo accounts" is ticked. The demo seed refuses to run when `APP_ENV=production`.
The first real Super Admin is created from `BOOTSTRAP_ADMIN_EMAIL` / `BOOTSTRAP_ADMIN_PASSWORD` in `.env`,
and must enrol 2FA at first sign-in.

## Stack

Next.js 15 (App Router, route handlers under `/api/v1`), React 19, TypeScript (strict), Tailwind CSS 4,
Framer Motion, Recharts, Prisma 6 + PostgreSQL 16, Docker Compose (app, db, Mailpit, backup, and an
optional Caddy HTTPS front: `docker compose --profile https up -d` → https://localhost:8443).

## How money is handled

- Amounts are `NUMERIC(20,4)` in the database and `Decimal` in code. Floats are never used for money.
- **The balance is never stored or edited.** It is the sum of POSTED ledger entries. A daily
  `AccountBalanceHistory` table is a cache that is rebuilt from the ledger.
- Database triggers make posted entries immutable and undeletable, and make the audit log, the request
  events and the adjustments table append-only.
- Corrections are made only by a **reversal** or an **adjustment** linked to the original entry, with a reason.
- Entries above the dual-approval threshold (default 5,000) wait for a **second** staff member
  (maker–checker). The creator cannot approve their own entry.
- On real (non-demo) accounts, deposits, withdrawals and trading profit/loss need evidence: an external
  reference or an attached document.
- Sensitive actions (recording, approving, reversing, executing requests, staff/role/system changes) ask
  for a fresh authenticator code. One code covers 5 minutes.
- Available balance = balance − open withdrawal requests. Withdrawals above it are refused.
- Client deposit and withdrawal **requests** never move money. The client confirms each request with a 6-digit
  code e-mailed to their registered address (5-minute, single-use, attempt-limited, bound to the request/amount);
  only then does it reach staff. A staff member reviews, approves and then executes the request — which creates one
  ledger entry, linked to the request and idempotent. The OTP code is never shown to staff (only its HMAC hash is stored).
- Per client, Admin can allow/deny deposit and withdrawal, set the account status (active/restricted/suspended)
  with a documented reason, manage the security-review flag and marketing opt-in, and see e-mail/OTP delivery
  status — while keeping the client's login, balance and history visible. Security/verification e-mails can never
  be silently disabled. Review windows (deposit 1–24 h, withdrawal 24–72 h) and OTP settings are configurable.
- Periods (today, yesterday, 7/30 days, months, year, custom) use the business time zone
  (default `Asia/Qatar`, changeable in System settings).

## Security

- Argon2id passwords. Lockout for 15 min after 5 failures. Login and contact rate limits.
- Opaque session cookies (httpOnly, SameSite=Lax, Secure under HTTPS). Sessions are revoked on
  password reset, suspension and password change.
- TOTP 2FA: **mandatory for all staff**, optional for clients. Secrets are AES-GCM encrypted.
  Recovery codes are hashed.
- CSRF double-submit token plus an Origin check on every write. CSP with a per-request nonce;
  `nosniff`, `frame-ancestors 'none'`, and a strict referrer policy.
- Uploads are checked by content (PDF/PNG/JPG/WEBP only, never SVG), stored outside the web root, and
  served with a sandbox CSP. Clients can only read their own files.
- CMS content is rendered as text. `javascript:`, `data:` and similar links are refused on save.
- RBAC: 6 roles (Super Admin, Admin, Finance Manager, Support Agent, Content Manager, Client) and
  28 permissions, editable in Admin → Staff & roles.
- An immutable audit log records who did what, with before/after values, IP and reason.

## Images, logos and banners

All artwork lives in `public/assets/` (logo, hero, products, platforms, payments, steps, sections,
education, icons). It is **original** art drawn in the reference site's visual style
(`scripts/generate-assets.mjs`). The reference company's logo, banners and renders were deliberately
**not** copied. Every image, logo and banner can be replaced from **Admin → Website content**:
pick from the media library or upload PNG/JPG/WEBP. Uploads are stored locally in the `fcp_uploads` volume.

## Tests

```powershell
npm run test:unit                                   # ledger maths, periods/time zones
node scripts/with-env.mjs npm run test:api          # API + database integration (stack must be running)
node scripts/with-env.mjs npm run test:e2e          # browser checks, 390/768/1440 px, AR + EN
```

Restart the app (`docker compose restart app`) between back-to-back API/e2e runs. The login rate limit
(10 attempts per e-mail per 10 min) is in memory and blocks repeated runs.
Results: [docs/TEST_REPORT.md](docs/TEST_REPORT.md). Features: [docs/FEATURES.md](docs/FEATURES.md).
What still needs real accounts and keys: [docs/INTEGRATIONS.md](docs/INTEGRATIONS.md).
