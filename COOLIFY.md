# Running Craig on Coolify

Upstream's `dockerfile` + `docker-compose.yml` don't work as a Coolify resource
for three reasons:

1. **`install.sh` runs at build time and needs live services.** It calls
   `yarn prisma:deploy` (`prisma migrate deploy`, needs a reachable Postgres)
   and `yarn run sync` (needs the Discord API), neither of which exists during
   `docker build`.
2. **Secrets are baked into the image.** `install.sh` seds `DISCORD_BOT_TOKEN`
   into `apps/bot/config/default.js`, so the token has to be in the build
   context as `install.config`.
3. **Redis is unreachable.** `apps/bot/config/_default.js` and
   `apps/tasks/config/_default.js` both have `redis: {}`, which means
   `localhost:6379`. Upstream compose runs Redis as a separate `redis` service
   and nothing ever rewrites those configs, so the bot and tasks apps can't
   reach it.

This directory replaces that path. Nothing upstream is modified — the original
`install.sh` / `dockerfile` still work for bare-metal installs.

## What's here

| File | Purpose |
| --- | --- |
| `docker/Dockerfile` | Build-time only: apt deps, Node, `yarn install`, `prisma generate`, `yarn build`, `cook`. No DB, no Discord, no secrets. |
| `docker/entrypoint.sh` | Runtime: writes the `.env` files, waits for Postgres/Redis, `prisma migrate deploy`, syncs slash commands, starts pm2. |
| `docker/config/*.default.js` | Replace `install.sh`'s sed hacks — `require('./_default.js')` and override from env, including the Redis host. |
| `docker/ecosystem.config.js` | All four apps under one `pm2-runtime` as PID 1, instead of `pm2 start` + `sleep infinity`. |
| `docker-compose.coolify.yml` | `craig` + `db` (postgres:16) + `redis` (redis:7), with Coolify `SERVICE_FQDN_*` domains and named volumes. |

## Coolify setup

1. **New Resource → Docker Compose**, pointed at this repo, branch `coolify`.
2. Set **Docker Compose Location** to `/docker-compose.coolify.yml`.
3. On the **craig** service, set the **Domains** field to both hosts, each with
   its container port suffixed — one comma-separated string:
   ```
   https://craig.example.com:3000,https://craig-dl.example.com:5029
   ```
   Port `3000` is the dashboard, `5029` the download API. Without the `:port`
   suffix Traefik picks the wrong backend. (`SERVICE_FQDN_*` env vars do **not**
   work here — that mechanism applies to Coolify "Services", not to Docker
   Compose applications.)
4. Fill in the required environment variables (below), including `APP_URI` and
   `API_HOMEPAGE` — these are what Craig puts in user-facing download links, and
   nothing sets them automatically.
5. Deploy. The first build is slow (~10-20 min: apt, `yarn install`, `next build`,
   compiling `cook`). Later deploys reuse layers.

### Required environment variables

| Variable | Notes |
| --- | --- |
| `DISCORD_BOT_TOKEN` | Discord app → Bot → Token |
| `DISCORD_APP_ID` | Discord app → Application ID |
| `CLIENT_ID` | Discord app → OAuth2 → Client ID |
| `CLIENT_SECRET` | Discord app → OAuth2 → Client Secret |
| `JWT_SECRET` | Any long random string — dashboard session signing |
| `POSTGRESQL_PASSWORD` | Any long random string |
| `APP_URI` | Dashboard URL, e.g. `https://craig.example.com` |
| `API_HOMEPAGE` | Download URL, e.g. `https://craig-dl.example.com` |

Everything else has a default. Useful optional ones: `SHARD_COUNT` (default 1),
`DOWNLOAD_INSTANCES` (default 2 — upstream's 8 is sized for craig.chat),
`LOG_LEVEL`, `TZ`, and the `GOOGLE_*` / `MICROSOFT_*` / `DROPBOX_*` pairs if you
want cloud-drive upload.

### Discord app configuration

- OAuth2 redirect URI: `https://<dashboard-domain>/api/login`
- Gateway intents: **Server Members** is not needed; the bot uses `guilds`,
  `guildMessages`, `guildVoiceStates`.
- Invite URL:
  `https://discord.com/oauth2/authorize?client_id=<CLIENT_ID>&permissions=68176896&scope=bot%20applications.commands`

## Notes

- Recordings live on the `craig_rec` volume at `/app/rec`. They are raw
  multi-track audio and grow fast — watch disk.
- `webapp.on` is forced to `false`: the ennuizel shard websocket
  (`ws://localhost:9001/shard`) is not part of this deployment.
- The `refreshPatrons` task is disabled — there's no Patreon campaign behind a
  self-hosted instance.
- Slash commands are synced globally on every boot. Set `SKIP_COMMAND_SYNC=1`
  to skip it once they're registered.
