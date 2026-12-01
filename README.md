# Astro for Unraid

<img src="assets/astro.png" width="96" align="right" alt="Astro logo">

A container that runs an [Astro](https://astro.build) website from your Unraid appdata folder. On first start it copies in a small demo site, so you get a working page at `http://SERVER:4321` before you change anything.

Unofficial. Astro is a trademark of The Astro Technology Company; this repo only packages it.

## What you get

- **Demo site**: home, about, and a blog backed by Markdown files (`src/content/posts/`). Its dependencies are pre-installed in the image, so the first start works offline.
- **Three run modes**, set with `ASTRO_MODE`:

  | Mode | What runs | Use it for |
  | --- | --- | --- |
  | `dev` (default) | `astro dev` with hot reload | Building the site. Save a file over SMB and the browser updates. |
  | `static` | `astro build`, then nginx serves `dist/` | Production. Fast and small. Rebuilds on every container start. |
  | `node` | `astro build`, then `node dist/server/entry.mjs` | Sites with on-demand (SSR) pages. Needs `npx astro add node` first. |

- **Other ways to start**: an official template (`ASTRO_TEMPLATE=blog`, `portfolio`, `starlight`, or any `user/repo`), or your own site cloned from Git (`GIT_REPO`, with optional `GIT_PULL=true` to update on each restart).
- Runs as `PUID`/`PGID` (99:100 by default), so files in appdata stay editable over SMB.

## Install on Unraid

From **Apps** (Community Applications), search for **Astro**.

Manual install: copy [`templates/astro.xml`](templates/astro.xml) to `/boot/config/plugins/dockerMan/templates-user/my-Astro.xml`, then pick it under **Docker → Add Container → Template**.

## Settings

| Variable | Default | Notes |
| --- | --- | --- |
| `ASTRO_MODE` | `dev` | `dev`, `static` or `node` |
| `ASTRO_TEMPLATE` | `demo` | Only used when `/app` is empty. Other values need internet. |
| `ASTRO_ALLOWED_HOSTS` | *(empty)* | dev mode: hostnames allowed through a reverse proxy, comma-separated, or `all`. Without it the dev server answers **403** to proxied requests. IP access always works. |
| `ASTRO_SITE` | *(empty)* | Public URL, used for canonical links and sitemaps. |
| `ASTRO_WATCH_POLLING` | `false` | Set `true` if saved files don't trigger a reload. |
| `GIT_REPO` / `GIT_BRANCH` / `GIT_TOKEN` | *(empty)* | Clone your site instead of the starter. The token is only used for clone/pull and is not saved in `.git/config`. |
| `GIT_PULL` | `false` | `true` = `git pull --ff-only` on every start. |
| `PUID` / `PGID` / `UMASK` | `99` / `100` / `002` | Owner and mask for files the container writes. |

Volume: `/app` is your project. Port: `4321`.

`ASTRO_ALLOWED_HOSTS`, `ASTRO_SITE` and `ASTRO_WATCH_POLLING` are read by the starter's `astro.config.mjs`. A project from another template or your own repo needs those lines copied into its config to use them.

## How start-up works

1. `/app` has no `package.json`:
   - folder not empty → stop with an error (your files are never overwritten)
   - `GIT_REPO` set → `git clone`
   - `ASTRO_TEMPLATE=demo` → copy the built-in demo
   - anything else → `npm create astro@latest -- --template <name>`
2. `package.json` or `package-lock.json` changed since the last install → `npm ci` (or `npm install` if there's no lockfile).
3. Start in the selected mode.

The first start copies about 200 MB of `node_modules` into appdata, which takes 20–30 s on the array/cache.

## Typical workflow

1. Install with `ASTRO_MODE=dev`. Open `\\SERVER\appdata\astro` in VS Code and edit.
2. Add integrations from the container console: `npx astro add sitemap`, `npx astro add mdx`, etc. Restart the container afterwards.
3. When the site is done, switch to `ASTRO_MODE=static` and put it behind your reverse proxy or Cloudflare tunnel.

### Moving from WordPress

Export posts in WordPress (**Tools → Export**) and convert them with [wordpress-export-to-markdown](https://github.com/lonekorean/wordpress-export-to-markdown). Put the `.md` files in `src/content/posts/` and images in `public/`. See Astro's [WordPress migration guide](https://docs.astro.build/en/guides/migrate-to-astro/from-wordpress/).

## Building the image

```sh
docker build -t astro-unraid .
docker run -p 4321:4321 -v "$PWD/site:/app" astro-unraid
```

GitHub Actions publishes `ghcr.io/devlindelfuego/astro-unraid` (amd64 + arm64) on every push to `main`, and rebuilds weekly to pick up base-image fixes. Dependabot keeps the starter's Astro version current.

## License

MIT for this repository (Dockerfile, scripts, starter site, template). Astro itself is MIT-licensed by its authors.
