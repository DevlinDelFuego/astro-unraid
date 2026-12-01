# Astro on Unraid — starter site

This folder is your Astro project. The container copied it here on first start.

| Path | What it is |
| --- | --- |
| `src/pages/` | One file per page (`about.astro` → `/about/`) |
| `src/content/posts/` | Blog posts as Markdown |
| `src/layouts/Layout.astro` | Shared header, footer and styles |
| `public/` | Static files served as-is (images, favicon, robots.txt) |
| `astro.config.mjs` | Astro settings (reads `ASTRO_SITE`, `ASTRO_ALLOWED_HOSTS`, `ASTRO_WATCH_POLLING`) |

Commands run inside the container (Unraid → Docker → Astro → Console):

```sh
npm run build                 # build to dist/
npx astro add sitemap         # add an integration
npx astro add node            # needed for ASTRO_MODE=node
```

Docs: https://docs.astro.build
