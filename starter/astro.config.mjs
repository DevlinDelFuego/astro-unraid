// @ts-check
import { defineConfig } from 'astro/config';

// Settings read from the container's environment (see the Unraid template).
// ASTRO_SITE           Public URL of the site, e.g. https://example.com (used for canonical URLs/sitemaps)
// ASTRO_ALLOWED_HOSTS  Comma-separated hostnames allowed to reach the dev server through a
//                      reverse proxy, e.g. "astro.example.com". Use "all" to allow any host.
// ASTRO_WATCH_POLLING  "true" forces file-watch polling (use if edits over SMB don't hot-reload)
const env = process.env;
const hosts = (env.ASTRO_ALLOWED_HOSTS ?? '').split(',').map((h) => h.trim()).filter(Boolean);

// https://docs.astro.build/en/reference/configuration-reference/
export default defineConfig({
	site: env.ASTRO_SITE || undefined,
	server: {
		host: true,
		port: 4321,
		allowedHosts: hosts.includes('all') ? true : hosts,
	},
	vite: {
		server: {
			watch: { usePolling: env.ASTRO_WATCH_POLLING === 'true', interval: 500 },
		},
	},
});
