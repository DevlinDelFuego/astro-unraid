// astro-unraid: keep the user's project on the Astro release bundled in this image.
// Runs as PUID/PGID inside /app after dependencies are installed.
// Same-major upgrades only; a failed upgrade is rolled back so the site keeps running.
import { readFileSync, writeFileSync, copyFileSync, existsSync, rmSync, mkdirSync } from 'node:fs';
import { execFileSync } from 'node:child_process';

const log = (m) => console.log(`[astro-unraid] ${m}`);
const read = (p) => JSON.parse(readFileSync(p, 'utf8'));
const run = (cmd, args) => execFileSync(cmd, args, { stdio: 'inherit' });
const ver = (v) => v.split('-')[0].split('.').map(Number);

const setting = (process.env.ASTRO_AUTO_UPGRADE || 'minor').toLowerCase();
if (['off', 'false', 'no', '0'].includes(setting)) process.exit(0);

const target = read('/opt/astro-starter/node_modules/astro/package.json').version;
if (!existsSync('node_modules/astro/package.json')) process.exit(0);
const current = read('node_modules/astro/package.json').version;
const pkg = read('package.json');
const section = pkg.dependencies?.astro ? 'dependencies' : pkg.devDependencies?.astro ? 'devDependencies' : null;
if (!section) process.exit(0);
const range = pkg[section].astro;

if (/^\d/.test(range) || current.includes('-')) {
	log(`auto-upgrade: astro is pinned (${range}) or a pre-release (${current}); leaving it alone`);
	process.exit(0);
}

const [cM, cm, cp] = ver(current);
const [tM, tm, tp] = ver(target);
if (tM !== cM) {
	if (tM > cM)
		log(`auto-upgrade: Astro ${target} is a new major version. Your site stays on ${current}. ` +
			`Upgrade by hand with 'npx @astrojs/upgrade' after reading https://docs.astro.build/en/guides/upgrade-to/v${tM}/`);
	process.exit(0);
}
if (!(tm > cm || (tm === cm && tp > cp))) process.exit(0);

log(`auto-upgrade: Astro ${current} -> ${target}`);
const backup = '.astro-unraid/backup';
mkdirSync(backup, { recursive: true });
const files = ['package.json', 'package-lock.json'].filter((f) => existsSync(f));
for (const f of files) copyFileSync(f, `${backup}/${f}`);

const integrations = Object.keys({ ...pkg.dependencies, ...pkg.devDependencies }).filter((n) => n.startsWith('@astrojs/'));
// The test build must live inside the project: SSR/prerender chunks import packages like
// `devalue` as externals, and Node only finds them by walking up to /app/node_modules.
// A build under /tmp fails with "Cannot find package" even when the upgrade is fine.
const checkDir = '.astro-unraid/upgrade-check';
rmSync(checkDir, { recursive: true, force: true });
try {
	run('npm', ['install', `astro@^${target}`, section === 'devDependencies' ? '--save-dev' : '--save']);
	// npm update stays inside the ranges in package.json, so integrations never jump a major
	if (integrations.length) run('npm', ['update', ...integrations]);
	log('auto-upgrade: test build');
	run('node_modules/.bin/astro', ['build', '--outDir', checkDir]);
	log(`auto-upgrade: done, now on Astro ${read('node_modules/astro/package.json').version}`);
	writeFileSync('.astro-unraid/last-upgrade', `${new Date().toISOString()} ${current} -> ${target}\n`, { flag: 'a' });
} catch {
	log(`auto-upgrade: FAILED, rolling back to Astro ${current}`);
	for (const f of files) copyFileSync(`${backup}/${f}`, f);
	run('npm', [existsSync('package-lock.json') ? 'ci' : 'install']);
} finally {
	rmSync(checkDir, { recursive: true, force: true });
}
