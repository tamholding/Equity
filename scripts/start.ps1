# Starts the local stack (creates .env with random secrets on first run).
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
node scripts/setup-env.mjs
docker compose up -d --build
Write-Host "Waiting for the app to become healthy..."
for ($i = 0; $i -lt 60; $i++) {
  try { if ((Invoke-WebRequest -UseBasicParsing http://localhost:3480/api/health -TimeoutSec 3).StatusCode -eq 200) { break } } catch {}
  Start-Sleep -Seconds 3
}
node scripts/with-env.mjs npx tsx scripts/demo-access.ts
Write-Host "Site:    http://localhost:3480"
Write-Host "Admin:   http://localhost:3480/admin"
Write-Host "Mailpit: http://localhost:8481"
Write-Host "Demo logins: demo-credentials.local.md"
