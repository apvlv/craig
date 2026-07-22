#!/bin/bash
# Runtime setup for the containerised Craig. Everything here needs live
# services (Postgres, Redis, the Discord API) and so cannot run at build time.
set -e

cd /app

info() { echo "[craig-entrypoint] $1"; }

: "${API_PORT:=5029}"
: "${API_HOST:=0.0.0.0}"
: "${DB_HOST:=db}"
: "${DB_PORT:=5432}"
: "${REDIS_HOST:=redis}"
: "${REDIS_PORT:=6379}"
: "${POSTGRESQL_USER:=craig}"
: "${WAIT_TIMEOUT_S:=60}"

###################################################
# .env files
###################################################

write_env() {
  local output_file="$1"
  local variable_names=("${@:2}")

  : > "$output_file"
  for var_name in "${variable_names[@]}"; do
    printf '%s=%s\n' "$var_name" "${!var_name}" >> "$output_file"
  done
}

info "Writing environment files..."

write_env /app/.env \
  DISCORD_BOT_TOKEN DISCORD_APP_ID DEVELOPMENT_GUILD_ID

write_env /app/prisma/.env \
  DATABASE_URL

write_env /app/apps/bot/.env \
  DISCORD_BOT_TOKEN DISCORD_APP_ID DEVELOPMENT_GUILD_ID DATABASE_URL

write_env /app/apps/tasks/.env \
  DATABASE_URL

write_env /app/apps/dashboard/.env \
  CLIENT_ID CLIENT_SECRET \
  PATREON_CLIENT_ID PATREON_CLIENT_SECRET PATREON_WEBHOOK_SECRET \
  GOOGLE_CLIENT_ID GOOGLE_CLIENT_SECRET \
  MICROSOFT_CLIENT_ID MICROSOFT_CLIENT_SECRET \
  DROPBOX_CLIENT_ID DROPBOX_CLIENT_SECRET \
  APP_URI JWT_SECRET DATABASE_URL

write_env /app/apps/download/.env \
  API_PORT API_HOST API_HOMEPAGE ENNUIZEL_BASE TRUST_PROXY \
  SENTRY_DSN SENTRY_HOST SENTRY_SAMPLE_RATE SENTRY_DSN_API SENTRY_ENV SENTRY_SAMPLE_RATE_API \
  INFLUX_URL INFLUX_TOKEN INFLUX_ORG INFLUX_BUCKET \
  SERVER_NAME REDIS_HOST REDIS_PORT DATABASE_URL

###################################################
# App configs
###################################################

info "Writing app configs..."
cp /app/docker/config/bot.default.js /app/apps/bot/config/default.js
cp /app/docker/config/tasks.default.js /app/apps/tasks/config/default.js

###################################################
# Wait for dependencies
###################################################

wait_for() {
  local label="$1"; shift
  local waited=0

  info "Waiting for $label..."
  until "$@" > /dev/null 2>&1; do
    waited=$((waited + 1))
    if [[ $waited -ge $WAIT_TIMEOUT_S ]]; then
      echo "[craig-entrypoint] $label did not become ready in ${WAIT_TIMEOUT_S}s" >&2
      exit 1
    fi
    sleep 1
  done
  info "$label is ready."
}

wait_for "PostgreSQL at $DB_HOST:$DB_PORT" pg_isready -h "$DB_HOST" -p "$DB_PORT" -U "$POSTGRESQL_USER"
wait_for "Redis at $REDIS_HOST:$REDIS_PORT" redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" ping

###################################################
# Migrate, sync, run
###################################################

info "Applying database migrations..."
yarn prisma:deploy

if [[ "${SKIP_COMMAND_SYNC:-0}" != "1" ]]; then
  info "Syncing Discord slash commands..."
  yarn run sync
else
  info "Skipping Discord command sync (SKIP_COMMAND_SYNC=1)."
fi

mkdir -p /app/rec

info "Starting Craig..."
exec pm2-runtime start /app/docker/ecosystem.config.js
