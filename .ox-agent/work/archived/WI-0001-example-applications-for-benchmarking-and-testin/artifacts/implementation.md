# Implementation — WI-0001 example applications

All plan stages landed. Evidence: `pnpm lint` clean, `pnpm build && pnpm test`
→ 22/22 QUnit, `pnpm test:e2e` → 15/15 checks.

## Stage 1 — shared components: examples/shared/octane/
bench-cell, stat-card, ticker-panel, report-view, churn-cell (+ .d.tsrx.ts each)

## Stage 2 — benchmark: examples/benchmark/
BenchService + controls; mounts 50/200 islands, pushes 100 prop updates,
double-rAF timing, window.__benchRenders render counter.

## Stage 3 — dashboard: examples/dashboard/
MetricsService (800ms ticks), stat-card islands + TickerPanel (useService/
useEmber), `report` route via octaneComponent(ReportView) with route model.

## Stage 4 — edge-cases: examples/edge-cases/
ChurnService mutating 8 slots at 60ms — falsy @component unmount path,
variant-swap remounts, rapid prop pushes, sibling isolation.

## Stage 5 — e2e: tests/e2e/examples.spec.mjs
playwright-core + system Chrome; spawns `vite dev`; 15 checks covering all
three apps + zero console/page errors.

## Review-driven fixes folded in during implementation
- octane-mount.ts: falsy @component unmounts stale root; destructor try/catch;
  NOTE on tracked-frame tag consumption
- ember-owner.ts: per-subscriber try/catch; _backburner.off on empty;
  useEmber snapshot-contract docs
- octane-component.ts: @tracked state fields; Element in signature
- octane.gts: dropped unusable Blocks
- package.json: octane → peerDependencies; packageManager/engines/
  versionCompatibility/description/repository fixes
- README/CONTRIBUTING: vite resolve.extensions workaround, strict-mode
  modifier import, useService generic, Ember ≥5.8, build-before-test note
- tests: 15 new QUnit tests + fixtures; typed Window augmentation
