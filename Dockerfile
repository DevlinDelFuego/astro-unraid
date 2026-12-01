# syntax=docker/dockerfile:1
# Astro for Unraid — runs an Astro project from /app in dev, static or node mode.
FROM node:26-alpine

ARG BUILD_DATE
ARG VERSION=dev
LABEL org.opencontainers.image.title="astro-unraid" \
      org.opencontainers.image.description="Astro web framework in a container, with a demo starter site. Built for Unraid." \
      org.opencontainers.image.source="https://github.com/DevlinDelFuego/astro-unraid" \
      org.opencontainers.image.url="https://github.com/DevlinDelFuego/astro-unraid" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.created="${BUILD_DATE}"

RUN apk add --no-cache tini su-exec git nginx tzdata \
 && git config --system --add safe.directory '*' \
 && rm -f /etc/nginx/http.d/default.conf

ENV ASTRO_MODE=dev \
    ASTRO_TEMPLATE=demo \
    PUID=99 \
    PGID=100 \
    UMASK=002 \
    TZ=Etc/UTC \
    ASTRO_TELEMETRY_DISABLED=1 \
    NPM_CONFIG_UPDATE_NOTIFIER=false \
    NPM_CONFIG_FUND=false \
    NPM_CONFIG_AUDIT=false

# Demo project, pre-installed so the first start works offline and in seconds.
WORKDIR /opt/astro-starter
COPY starter/package.json starter/package-lock.json ./
RUN npm ci && npm cache clean --force
COPY starter/ ./
RUN cat package.json package-lock.json | sha1sum | cut -d' ' -f1 > node_modules/.astro-unraid-deps

COPY rootfs/ /
RUN chmod +x /usr/local/bin/entrypoint.sh

WORKDIR /app
VOLUME /app
EXPOSE 4321

HEALTHCHECK --interval=30s --timeout=5s --start-period=180s --retries=3 \
  CMD wget -q -O /dev/null http://127.0.0.1:4321/ || exit 1

ENTRYPOINT ["/sbin/tini", "--", "/usr/local/bin/entrypoint.sh"]
