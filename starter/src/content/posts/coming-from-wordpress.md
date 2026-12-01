---
title: Coming from WordPress?
description: How posts and pages map from WordPress to Astro.
date: 2026-11-29
---

| WordPress | Astro |
| --- | --- |
| Post in the database | Markdown file in `src/content/posts/` |
| Page | `.astro` file in `src/pages/` |
| Theme | Layouts and components in `src/layouts/` and `src/components/` |
| Media Library | Files in `public/` (served as-is) or `src/assets/` (optimized) |
| Plugins | [Astro integrations](https://astro.build/integrations/) or your own components |

To move existing posts, export them from **Tools → Export** in WordPress and convert the XML with
[wordpress-export-to-markdown](https://github.com/lonekorean/wordpress-export-to-markdown).
Copy the resulting `.md` files into `src/content/posts/` and the images into `public/`.
