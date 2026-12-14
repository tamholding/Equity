# Takes one verified backup now (database dump + uploads + checksums) into .\backups
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
docker compose run --rm --entrypoint "sh /backup.sh once" backup
Get-ChildItem backups | Sort-Object LastWriteTime -Descending | Select-Object -First 3 Name, Length
