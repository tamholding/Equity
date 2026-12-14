# Restores a backup taken by backup.ps1. Overwrites the current database and uploads.
#   .\scripts\restore.ps1 -Stamp 20261209T120000Z
param([Parameter(Mandatory = $true)][string]$Stamp)
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
$db = "backups/db-$Stamp.dump"; $up = "backups/uploads-$Stamp.tar.gz"
if (-not (Test-Path $db) -or -not (Test-Path $up)) { throw "Backup $Stamp not found in .\backups" }
$answer = Read-Host "This replaces ALL current data with backup $Stamp. Type RESTORE to continue"
if ($answer -ne "RESTORE") { Write-Host "Cancelled."; exit 1 }
docker compose stop app
docker compose run --rm --entrypoint sh backup -c "cd /backups && sha256sum -c SHA256SUMS-$Stamp.txt && pg_restore --clean --if-exists --no-owner -d `$PGDATABASE db-$Stamp.dump"
docker compose run --rm -v fcp-portal_fcp_uploads:/u --entrypoint sh backup -c "find /u -mindepth 1 -delete && tar -xzf /backups/uploads-$Stamp.tar.gz -C /u"
docker compose start app
Write-Host "Restored $Stamp."
