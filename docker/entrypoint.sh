#!/bin/sh
# Applies migrations, runs the idempotent bootstrap seed, optionally the demo seed, then starts the app.
set -e
echo '{"msg":"migrate_deploy"}'
npx prisma migrate deploy
echo '{"msg":"bootstrap_seed"}'
npx tsx prisma/seed.ts
if [ "$APP_ENV" != "production" ] && [ "$SEED_DEMO" = "true" ]; then
  echo '{"msg":"demo_seed"}'
  npx tsx prisma/seed-demo.ts
fi
exec npx next start -p 3480 -H 0.0.0.0
