#!/bin/sh
# astro-unraid entrypoint
#   1. put a project in /app (demo starter, official template, or git clone) if it is empty
#   2. install npm dependencies when package.json / package-lock.json change
#   3. upgrade Astro to the image's version (same major, rolled back on failure)
#   4. run in ASTRO_MODE: dev | static | node
set -eu

APP=/app
PORT=4321
PUID="${PUID:-99}"
PGID="${PGID:-100}"
MODE="${ASTRO_MODE:-dev}"
TEMPLATE="${ASTRO_TEMPLATE:-demo}"
GIT_REPO="${GIT_REPO:-}"
GIT_BRANCH="${GIT_BRANCH:-}"
GIT_TOKEN="${GIT_TOKEN:-}"
GIT_PULL="${GIT_PULL:-false}"

log() { echo "[astro-unraid] $*"; }
die() { echo "[astro-unraid] ERROR: $*" >&2; exit 1; }

umask "${UMASK:-002}"
export HOME=/tmp/astro-home NPM_CONFIG_CACHE=/tmp/npm-cache HOST=0.0.0.0 PORT
mkdir -p "$HOME" "$NPM_CONFIG_CACHE"
chown "$PUID:$PGID" "$HOME" "$NPM_CONFIG_CACHE"

# su-exec resets HOME from /etc/passwd (often "/" for uid 99), so pass it explicitly
as_user() { su-exec "$PUID:$PGID" env HOME="$HOME" XDG_CACHE_HOME="$HOME/.cache" "$@"; }

git_url() {
  if [ -n "$GIT_TOKEN" ]; then
    echo "$GIT_REPO" | sed "s#^https://#https://oauth2:${GIT_TOKEN}@#"
  else
    echo "$GIT_REPO"
  fi
}

case "$MODE" in dev|static|node) ;; *) die "ASTRO_MODE must be dev, static or node (got '$MODE')" ;; esac
IMAGE_ASTRO=$(node -p "require('/opt/astro-starter/node_modules/astro/package.json').version")
log "mode=$MODE uid=$PUID gid=$PGID node=$(node -v) astro(image)=$IMAGE_ASTRO"

# ---------------------------------------------------------------- 1. project
mkdir -p "$APP"
if [ ! -f "$APP/package.json" ]; then
  if [ -n "$(ls -A "$APP" 2>/dev/null)" ]; then
    die "$APP is not empty but has no package.json. Empty the appdata folder or put an Astro project in it."
  fi
  if [ -n "$GIT_REPO" ]; then
    log "cloning $GIT_REPO ${GIT_BRANCH:+(branch $GIT_BRANCH)}"
    git clone --depth 1 ${GIT_BRANCH:+--branch "$GIT_BRANCH"} "$(git_url)" "$APP" \
      || die "git clone failed. Check GIT_REPO / GIT_BRANCH / GIT_TOKEN."
    git -C "$APP" remote set-url origin "$GIT_REPO"
  elif [ "$TEMPLATE" = "demo" ]; then
    log "first start: copying the demo site into $APP"
    cp -a /opt/astro-starter/. "$APP/"
  else
    log "first start: creating a project from template '$TEMPLATE' (needs internet)"
    tmp=$(mktemp -d)
    chown "$PUID:$PGID" "$tmp"
    # run as the target user so the npm cache never gets root-owned files
    as_user npm create astro@latest "$tmp/site" -- --template "$TEMPLATE" --no-install --no-git --yes --skip-houston \
      || die "npm create astro failed for template '$TEMPLATE'."
    cp -a "$tmp/site/." "$APP/"
    rm -rf "$tmp"
  fi
  chown -R "$PUID:$PGID" "$APP"
  [ -f "$APP/package.json" ] || die "no package.json after project setup."
elif [ -n "$GIT_REPO" ] && [ "$GIT_PULL" = "true" ] && [ -d "$APP/.git" ]; then
  log "pulling latest changes"
  as_user git -C "$APP" pull --ff-only "$(git_url)" ${GIT_BRANCH:+"$GIT_BRANCH"} || log "WARNING: git pull failed, using the files on disk"
fi

cd "$APP"

# ---------------------------------------------------------------- 2. dependencies
deps_hash=$(cat package.json package-lock.json 2>/dev/null | sha1sum | cut -d' ' -f1)
marker=node_modules/.astro-unraid-deps
if [ ! -x node_modules/.bin/astro ] || [ "$(cat "$marker" 2>/dev/null)" != "$deps_hash" ]; then
  log "installing npm dependencies"
  if [ -f package-lock.json ]; then as_user npm ci; else as_user npm install; fi
fi

# ---------------------------------------------------------------- 3. keep Astro current
# Default: upgrade within the same major to the Astro version bundled in this image.
# Projects cloned from git default to off, because the repo should own its versions.
case "${ASTRO_AUTO_UPGRADE:-auto}" in auto|"") [ -d .git ] && ASTRO_AUTO_UPGRADE=off || ASTRO_AUTO_UPGRADE=minor ;; esac
export ASTRO_AUTO_UPGRADE
as_user node /usr/local/lib/astro-unraid/upgrade.mjs || log "WARNING: auto-upgrade step failed, continuing"
cat package.json package-lock.json 2>/dev/null | sha1sum | cut -d' ' -f1 | as_user tee "$marker" >/dev/null

# ---------------------------------------------------------------- 4. run
case "$MODE" in
  dev)
    log "starting dev server with hot reload on :$PORT"
    exec su-exec "$PUID:$PGID" env HOME="$HOME" XDG_CACHE_HOME="$HOME/.cache" node_modules/.bin/astro dev --host 0.0.0.0 --port "$PORT"
    ;;
  static)
    log "building site (astro build)"
    as_user node_modules/.bin/astro build || die "astro build failed — see the errors above."
    [ -f dist/index.html ] || [ -d dist ] || die "build produced no dist/ folder."
    [ -d dist/client ] && root=$APP/dist/client || root=$APP/dist
    sed "s#__ROOT__#$root#" /etc/nginx/astro.conf.tpl > /tmp/nginx.conf
    log "serving $root with nginx on :$PORT"
    exec nginx -c /tmp/nginx.conf -g 'daemon off;'
    ;;
  node)
    log "building site (astro build)"
    as_user node_modules/.bin/astro build || die "astro build failed — see the errors above."
    [ -f dist/server/entry.mjs ] || die "dist/server/entry.mjs not found. node mode needs the Node adapter: run 'npx astro add node' in the container console, then restart."
    log "starting Node SSR server on :$PORT"
    exec su-exec "$PUID:$PGID" env HOME="$HOME" XDG_CACHE_HOME="$HOME/.cache" node dist/server/entry.mjs
    ;;
esac
