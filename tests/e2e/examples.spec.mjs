// e2e checks for the example apps under examples/. Boots `vite dev`,
// drives each app in real Chrome, asserts DOM + console-error-free.
//
//   pnpm test:e2e
//
// CHROME_PATH env var overrides the browser binary.
/* global window, document */
import { spawn } from 'node:child_process';
import { existsSync } from 'node:fs';
import { chromium } from 'playwright-core';

const PORT = Number(process.env.E2E_PORT ?? 4619);
const BASE = `http://localhost:${PORT}`;
const CHROME_PATH = process.env.CHROME_PATH ?? '/opt/google/chrome/chrome';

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

async function waitForServer(url, timeoutMs = 30000) {
  const t0 = Date.now();
  for (;;) {
    try {
      const res = await fetch(url);
      if (res.ok) return;
    } catch {
      // not up yet — keep polling
    }
    if (Date.now() - t0 > timeoutMs)
      throw new Error(`server never came up at ${url}`);
    await new Promise((r) => setTimeout(r, 400));
  }
}

const server = spawn(
  'pnpm',
  ['exec', 'vite', 'dev', '--port', String(PORT), '--strictPort'],
  { stdio: ['ignore', 'pipe', 'inherit'] },
);
server.stdout.resume();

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

  // ---------- benchmark ----------
  console.log('benchmark');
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
  check('prop pushes reach all islands (first cell at tick 100)', true);
  const lastCellTick = await page
    .locator('[data-test-bench-tick]')
    .last()
    .textContent();
  check('last island received the pushes', lastCellTick === 'tick 100');
  const renders = await page.evaluate(() => window.__benchRenders ?? 0);
  check('octane render counter advanced', renders >= 150, `renders=${renders}`);
  await page.waitForSelector('[data-test-bench-result]:has-text("pushed 100")');
  check('benchmark reported timings', true);

  // ---------- dashboard ----------
  console.log('dashboard');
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
  await page.click('[data-test-ticker-panel] button');
  await page.waitForSelector('[data-test-ticker-alerts]:has-text("alerts: ")');
  check('octane-triggered service write accepted', true);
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

  // ---------- edge cases ----------
  console.log('edge-cases');
  await page.goto(`${BASE}/examples/edge-cases/`);
  await page.waitForSelector('[data-test-churn-cell]');
  const cells0 = await page.locator('[data-test-churn-cell]').count();
  check('8 initial islands mounted', cells0 === 8, `got ${cells0}`);
  await page.click('[data-test-toggle-churn]');
  await page.waitForTimeout(1500);
  const ops = await page.locator('[data-test-ops]').textContent();
  check('churn produced boundary ops', Number(ops) > 5, `ops=${ops}`);
  const mounts = await page.evaluate(() => window.__edgeMounts ?? 0);
  check('islands remounted during churn', mounts > 8, `mounts=${mounts}`);
  await page.click('[data-test-stop-churn]');
  const tickA = await page.locator('[data-test-tick]').textContent();
  await page.waitForTimeout(400);
  const tickB = await page.locator('[data-test-tick]').textContent();
  check('churn stops cleanly', tickA === tickB);

  // ---------- console hygiene ----------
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
  server.kill('SIGTERM');
}

console.log(`\n${passed} passed, ${failed} failed`);
process.exit(failed ? 1 : 0);
