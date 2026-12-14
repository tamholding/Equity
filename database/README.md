# Database — Financial Client Portal

`fcp_demo-final.sql` is a full PostgreSQL 16 dump of the demo database `fcp_demo`
(schema + demo data; no plaintext secrets — passwords are Argon2 hashes, 2FA secrets are encrypted).

## Fresh start (no restore needed)
`scripts/start.ps1` builds the stack and `prisma migrate deploy` creates the schema from
`prisma/migrations/`, then the demo data is seeded automatically. Use this for a clean install.

## Restore this dump into the running stack
```powershell
# stack running (scripts/start.ps1); DB container is fcp-portal-db-1
docker compose exec -T db psql -U fcp -d postgres -c "DROP DATABASE IF EXISTS fcp_demo;"
docker compose exec -T db psql -U fcp -d postgres -c "CREATE DATABASE fcp_demo;"
Get-Content database/fcp_demo-final.sql | docker compose exec -T db psql -U fcp -d fcp_demo
```
(Equivalent: `scripts/restore.ps1` restores the timestamped `.dump` backups produced by `scripts/backup.ps1`.)

Login credentials are NOT in this package. `scripts/start.ps1` writes `demo-credentials.local.md`
with the demo accounts and current 2FA codes on first run.
