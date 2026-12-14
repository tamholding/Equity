#!/bin/sh
# Automated backups: PostgreSQL custom-format dump + uploaded files archive.
#   sh backup.sh once   -> one backup now
#   sh backup.sh loop   -> one now, then every $BACKUP_INTERVAL_HOURS, keeping $BACKUP_KEEP of each
set -eu
OUT=/backups
mkdir -p "$OUT"

backup_once() {
  TS=$(date -u +%Y%m%dT%H%M%SZ)
  pg_dump -Fc -f "$OUT/db-$TS.dump.partial"
  pg_restore -l "$OUT/db-$TS.dump.partial" > /dev/null   # integrity check: the archive must list
  mv "$OUT/db-$TS.dump.partial" "$OUT/db-$TS.dump"
  tar -czf "$OUT/uploads-$TS.tar.gz.partial" -C /uploads .
  mv "$OUT/uploads-$TS.tar.gz.partial" "$OUT/uploads-$TS.tar.gz"
  (cd "$OUT" && sha256sum "db-$TS.dump" "uploads-$TS.tar.gz" > "SHA256SUMS-$TS.txt")
  echo "{\"msg\":\"backup_done\",\"ts\":\"$TS\"}"
  KEEP=${BACKUP_KEEP:-14}
  for pattern in 'db-*.dump' 'uploads-*.tar.gz' 'SHA256SUMS-*.txt'; do
    # shellcheck disable=SC2012
    ls -1t "$OUT"/$pattern 2>/dev/null | tail -n +$((KEEP + 1)) | while read -r old; do rm -f -- "$old"; done
  done
}

case "${1:-once}" in
  once) backup_once ;;
  loop)
    while true; do
      backup_once || echo '{"msg":"backup_failed","level":"error"}'
      sleep $(( ${BACKUP_INTERVAL_HOURS:-24} * 3600 ))
    done ;;
esac
