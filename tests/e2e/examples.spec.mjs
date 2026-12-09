// e2e checks for the example apps under examples/. Boots `vite dev`,
// drives each app in real Chrome, asserts DOM + console-error-free.
//
//   pnpm test:e2e   (builds dist/ first — self-imports resolve through it)
//
// CHROME_PATH env var overrides the browser binary; E2E_PORT the port.
/* global window, document */
import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { existsSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, join } from 'node:path';
import { chromium } from 'playwright-core';

const PORT = Number(process.env.E2E_PORT ?? 4619);
const BASE = `http://localhost:${PORT}`;
const CHROME_PATH = process.env.CHROME_PATH ?? '/opt/google/chrome/chrome';
// vite's exports map doesn't expose bin/vite.js — resolve via package.json
const viteBin = join(
  dirname(createRequire(import.meta.url).resolve('vite/package.json')),
  'bin/vite.js',
);

let passed = 0;
let failed = 0;
function check(name, cond, extra = '') {
  if (cond) {
    passed++;
    console.log(`  ok - ${name}`);
  } else {
    failed++;
    console.log(`  NOT OK - ${name} ${extra}`);
  }
}

// Run a named section; an exception fails that section without aborting
// the rest of the suite.
async function section(name, fn) {
  console.log(name);
  try {
    await fn();
  } catch (e) {
    check(`${name} section`, false, e?.message ?? e);
  }
}

if (!existsSync('dist/index.js')) {
  console.error(
    'dist/ missing — run `pnpm build` first (apps self-import ember-octanejs through it).',
  );
  process.exit(1);
}

// Spawn vite directly (no pnpm shim) so SIGTERM actually reaches vite and
// no orphaned server can poison a later run via --strictPort.
const server = spawn(
  process.execPath,
  [viteBin, 'dev', '--port', String(PORT), '--strictPort'],
  { stdio: ['ignore', 'pipe', 'pipe'] },
);
const serverTail = [];
for (const stream of [server.stdout, server.stderr]) {
  stream.on('data', (d) => {
    for (const line of String(d).split('\n')) {
      if (line.trim()) {
        serverTail.push(line);
        if (serverTail.length > 40) serverTail.shift();
      }
    }
  });
}

async function waitForServer(url, timeoutMs = 30000) {
  const t0 = Date.now();
  for (;;) {
    if (server.exitCode !== null) {
      throw new Error(
        `vite exited early (code ${server.exitCode})\n${serverTail.join('\n')}`,
      );
    }
    try {
      const res = await fetch(url);
      if (res.ok) return;
    } catch {
      // not up yet — keep polling
    }
    if (Date.now() - t0 > timeoutMs) {
      throw new Error(
        `server never came up at ${url}\n${serverTail.join('\n')}`,
      );
    }
    await new Promise((r) => setTimeout(r, 400));
  }
}

let browser;
try {
  await waitForServer(BASE);

  browser = await chromium.launch(
    existsSync(CHROME_PATH)
      ? { executablePath: CHROME_PATH }
      : { channel: 'chrome' },
  );

  const page = await browser.newPage();
  const consoleErrors = [];
  page.on('pageerror', (e) => consoleErrors.push(`pageerror: ${e.message}`));
  page.on('console', (m) => {
    if (m.type() === 'error') consoleErrors.push(m.text());
  });

  await section('benchmark', async () => {
    await page.goto(`${BASE}/examples/benchmark/`);
    await page.click('[data-test-mount-50]');
    await page.waitForSelector('[data-test-bench-cell]');
    check(
      'mounts 50 islands',
      (await page.locator('[data-test-bench-cell]').count()) === 50,
    );
    await page.click('[data-test-push-100]');
    await page.waitForFunction(
      () =>
        document.querySelector('[data-test-bench-tick]')?.textContent ===
        'tick 100',
      undefined,
      { timeout: 15000 },
    );
    check('prop pushes reach islands (first cell at tick 100)', true);
    const lastCellTick = await page
      .locator('[data-test-bench-tick]')
      .last()
      .textContent();
    check('last island received the pushes', lastCellTick === 'tick 100');
    const renders = await page.evaluate(() => window.__benchRenders ?? 0);
    check(
      'octane render counter advanced',
      renders >= 150,
      `renders=${renders}`,
    );
    await page.waitForSelector(
      '[data-test-bench-result]:has-text("pushed 100")',
    );
    check('benchmark reported timings', true);
  });

  await section('dashboard', async () => {
    await page.goto(`${BASE}/examples/dashboard/`);
    await page.waitForSelector('[data-test-stat-card]');
    check(
      'renders 3 stat cards',
      (await page.locator('[data-test-stat-card]').count()) === 3,
    );
    const v0 = await page.locator('[data-test-ticker-visitors]').textContent();
    await page.waitForTimeout(1200);
    const v1 = await page.locator('[data-test-ticker-visitors]').textContent();
    check(
      'service bridge feeds live metrics into Octane',
      v0 !== v1,
      `${v0} vs ${v1}`,
    );
    const alerts0 = await page
      .locator('[data-test-ticker-alerts]')
      .textContent();
    await page.click('[data-test-ticker-panel] button');
    await page.waitForFunction(
      (prev) =>
        document.querySelector('[data-test-ticker-alerts]')?.textContent !==
        prev,
      alerts0,
      { timeout: 5000 },
    );
    check('octane-triggered service write updates the island', true);
    await page.click('[data-test-nav-report]');
    await page.waitForSelector('[data-test-report]');
    check(
      'whole route renders via octaneComponent()',
      (await page.locator('[data-test-report-row]').count()) === 7,
    );
    check(
      'route model arrived as Octane props',
      (await page.locator('[data-test-report] h2').textContent()) ===
        'Report: last 7 days',
    );
  });

  await section('edge-cases', async () => {
    await page.goto(`${BASE}/examples/edge-cases/`);
    await page.waitForSelector('[data-test-churn-cell]');
    const cells0 = await page.locator('[data-test-churn-cell]').count();
    check('8 initial islands mounted', cells0 === 8, `got ${cells0}`);
    await page.click('[data-test-toggle-churn]');
    await page.waitForTimeout(1500);
    const ops = await page.locator('[data-test-ops]').textContent();
    check('churn produced boundary ops', Number(ops) > 5, `ops=${ops}`);
    const mounts = await page.evaluate(() => window.__edgeMounts ?? 0);
    const cleanups = await page.evaluate(() => window.__edgeCleanups ?? 0);
    check(
      'real remounts happened (layout-effect mounts)',
      mounts > 8,
      `mounts=${mounts}`,
    );
    check(
      'Octane cleanups ran on teardown',
      cleanups > 0,
      `cleanups=${cleanups}`,
    );
    await page.click('[data-test-stop-churn]');
    const tickA = await page.locator('[data-test-tick]').textContent();
    await page.waitForTimeout(400);
    const tickB = await page.locator('[data-test-tick]').textContent();
    check('churn stops cleanly', tickA === tickB);
  });

  // 'Failed to load resource' has no URL in console text — resource 404s
  // (favicon) are tracked separately via response events if ever needed.
  const realErrors = consoleErrors.filter(
    (e) => !e.includes('favicon') && !e.includes('Failed to load resource'),
  );
  check(
    'no page errors / console errors across all apps',
    realErrors.length === 0,
    realErrors.slice(0, 3).join(' | '),
  );
} finally {
  await browser?.close();
  if (server.exitCode === null) {
    server.kill('SIGTERM');
    const exited = await Promise.race([
      once(server, 'exit').then(() => true),
      new Promise((r) => setTimeout(() => r(false), 5000)),
    ]);
    if (!exited && server.exitCode === null) server.kill('SIGKILL');
  }
}

if (failed) {
  console.log('\n--- vite server tail ---');
  console.log(serverTail.join('\n'));
}
console.log(`\n${passed} passed, ${failed} failed`);
process.exit(failed ? 1 : 0);
