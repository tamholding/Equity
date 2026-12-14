# Integrations that still need setup

Nothing below is connected. Each one needs an account, keys and a decision from the owner. Keys go only in
`.env` on the server, never in the code.

| Item | What is ready | What is needed |
|---|---|---|
| **E-mail (SMTP)** | All e-mails (verification, reset, staff invitations, notifications) work and go to the local Mailpit. | A real SMTP provider: set `SMTP_HOST/PORT/SECURE/USER/PASS`, `MAIL_FROM`, plus SPF/DKIM/DMARC on the domain. |
| **Payment gateways** (cards, wallets, crypto) | Payment methods are managed in the CMS with an "integrated" flag. Clients can only raise **manual** requests that staff process. All gateways are disabled. | A licensed payment provider, contract, keys, webhook endpoint and a reconciliation design. Not to be enabled before licensing (see below). |
| **Bank transfer** | Enabled as a manual method in the demo environment only. | Real bank details (CMS → Payment methods) and an internal procedure for matching incoming transfers. |
| **Trading platform / market data** | Platforms are shown as information; profit/loss is recorded by staff with evidence. | If an automatic feed from a trading platform (e.g. MT4/MT5 manager API) is wanted: the provider's API access and a mapping design. Live prices need a licensed market-data provider. |
| **KYC / identity checks** | KYC status is tracked manually per client; documents can be uploaded. | A KYC provider (API keys) if automatic checks are wanted. |
| **Domain + HTTPS** | Local HTTPS profile (Caddy, self-signed). Secure cookies switch on automatically under HTTPS. | A domain, a server, and a real certificate. **Not done — local only, per instruction.** |
| **Off-site backups** | Verified local backups every 24 h with a restore script. | A remote/off-site target (e.g. object storage) and encryption keys. |
| **Shared rate limiting** | In-memory limits (enough for one app instance). | Redis or similar if more than one app instance runs. |
| **Error monitoring / uptime alerts** | Structured JSON logs and a `/api/health` endpoint. | A monitoring service, if wanted. |
| **Legal texts** | Legal pages (terms, privacy, risk disclosure) exist as editable placeholders. | Texts reviewed by a lawyer for the company's jurisdiction, then published from the CMS. |
| **Licensing / regulation** | — | Offering financial or investment services needs the relevant licence in each target country. The site must not collect real funds before that. |
