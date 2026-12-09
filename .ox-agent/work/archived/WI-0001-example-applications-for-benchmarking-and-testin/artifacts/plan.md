# Plan — WI-0001 example applications

## Stage 1: shared Octane components (examples/shared/octane/)
- `bench-cell.tsrx` — render-counted cell for perf measurement
- `stat-card.tsrx` — prop-driven stat card (label/value/trend)
- `ticker-panel.tsrx` — useService + useEmber bridge consumer
- `report-view.tsrx` — whole-route component (receives @model prop)
- `churn-cell.tsrx` — variant-swapped cell for mount/unmount stress
- sibling `.d.tsrx.ts` declarations for each (allowArbitraryExtensions)

## Stage 2: benchmark app (examples/benchmark/)
- hash-router Ember app; `BenchService` tracks `ids`, `tick`, `lastResult`
- controls: mount 50 / mount 200 / push 100 prop updates / clear
- timings measured via double-rAF after render; `window.__benchRenders`
  counts real Octane renders per Ember push
- e2e asserts: 50 cells mount, tick 100 reaches every island, timings reported

## Stage 3: dashboard app (examples/dashboard/)
- Glimmer sidebar + `MetricsService` ticking tracked state every 800ms
- `<Octane>` stat-card islands fed by tracked props; `TickerPanel` island
  consuming the same service via useService/useEmber (live feed)
- `report` route rendered entirely via `octaneComponent(ReportView)`;
  route model arrives as Octane props
- e2e asserts: 3 cards, live metric changes, Octane→service write, route render

## Stage 4: edge-cases app (examples/edge-cases/)
- `ChurnService` mutates 8 slots on a 60ms interval: toggles on/off
  (falsy @component unmount path) and swaps component variants
  (Octane remount on type change); fast prop-push tick
- e2e asserts: initial mount, ops accumulate, remounts occur, clean stop

## Stage 5: e2e harness (tests/e2e/examples.spec.mjs)
- `pnpm test:e2e`: spawns `vite dev --strictPort`, drives apps with
  playwright-core + system Chrome (CHROME_PATH override), TAP-lite output
- asserts DOM contracts + zero page/console errors across all three apps

## Stage 6: verification
- `pnpm lint` (eslint + ember-tsc + prettier + publint)
- `pnpm build && pnpm test` (22 QUnit tests)
- `pnpm test:e2e` (15 e2e checks)
