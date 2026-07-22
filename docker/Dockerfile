FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive
ENV LANG=en_US.UTF-8

RUN apt-get update && apt-get -y upgrade && apt-get install -y \
      # base
      wget curl ca-certificates gnupg xz-utils git locales \
      # build
      make build-essential python3-setuptools \
      # cook (icon rendering)
      inkscape dbus-x11 \
      # cook (audio)
      ffmpeg flac fdkaac vorbis-tools opus-tools lame at zip unzip \
      # clients only -- the servers live in their own containers
      postgresql-client redis-tools \
    && locale-gen en_US.UTF-8 \
    && apt-get -y autoremove && rm -rf /var/lib/apt/lists/*

ARG NODE_VERSION=18.18.2
RUN wget --tries=5 --retry-connrefused --timeout=30 \
      -O /tmp/node.tar.xz "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-x64.tar.xz" \
 && tar -xJf /tmp/node.tar.xz -C /usr/local --strip-components=1 --no-same-owner \
 && rm /tmp/node.tar.xz \
 && npm install -g yarn pm2

WORKDIR /app
COPY . .

# Prisma requires DATABASE_URL to be set for `generate`, but never opens a
# connection at build time. `migrate deploy` runs from the entrypoint instead.
ENV DATABASE_URL="postgresql://craig:craig@db:5432/craig?schema=public"

RUN yarn install --frozen-lockfile \
 && yarn prisma:generate

# apps/dashboard/utils/config.ts throws on these at import time, and `next build`
# imports it. It reads process.env dynamically, so nothing is inlined into the
# bundle -- the real values are picked up at runtime. Passed per-RUN rather than
# via ENV so no placeholder lingers in the image environment.
RUN CLIENT_ID=build CLIENT_SECRET=build \
    PATREON_CLIENT_ID=build PATREON_CLIENT_SECRET=build PATREON_WEBHOOK_SECRET=build \
    GOOGLE_CLIENT_ID=build GOOGLE_CLIENT_SECRET=build \
    MICROSOFT_CLIENT_ID=build MICROSOFT_CLIENT_SECRET=build \
    DROPBOX_CLIENT_ID=build DROPBOX_CLIENT_SECRET=build \
    yarn run build

RUN mkdir -p rec \
 && ./scripts/buildCook.sh \
 && ./scripts/downloadCookBuilds.sh

RUN chmod +x docker/entrypoint.sh

# dashboard
EXPOSE 3000
# download api
EXPOSE 5029

ENTRYPOINT ["/app/docker/entrypoint.sh"]
