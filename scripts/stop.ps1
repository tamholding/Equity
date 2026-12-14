# Stops the stack. Data (database, uploads) stays in the Docker volumes.
Set-Location (Join-Path $PSScriptRoot "..")
docker compose stop
