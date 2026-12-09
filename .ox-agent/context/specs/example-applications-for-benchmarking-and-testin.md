# Spec — WI-0001: Example applications for benchmarking and testing

## Scope

Three example Ember apps under `examples/` exercising the ember-octanejs
bridge, plus an e2e harness with automated tests for each app, plus
additional QUnit tests for the addon covering reviewer-flagged gaps.
Everything must pass `npx pnpm lint` + `npx pnpm test` + `npx pnpm test:e2e`.

Out of scope: changes to the published API; SSR; workspace restructure;
real-browser perf gating (benchmarks are observational).

## Shared structure (per ADR-0001)

```
examples/<name>/
  index.html            # <script> import { App } from './app'; App.create({})
  app.ts                # EmberApp subclass; modules glob ./templates + ./services
  router inside app.ts  # location:'hash' (vite SPA fallback only serves /index.html)
  templates/*.gts
  services/*.ts
  octane/*.tsrx + *.d.tsrx.ts twins
  styles.css
```

## App 1 — `examples/benchmark`

Measures the boundary cost from the spec's tradeoff list.

- `templates/application.gts`: nav (hash links) + `{{outlet}}`.
- Routes: `index` (menu), `list`, `boundary`, `churn`.
- `list` page: renders N rows (default 500) TWO ways side by side —
  pure-Glimmer `{{#each}}` vs one Octane island receiving the same rows as a
  props snapshot. Buttons: render, re-render ×10 with timing, clear.
  Emits `data-bench-list` markers + timing JSON to console + DOM.
- `boundary` page: drives prop updates into an Octane counter at a fixed
  rate (rAF or 0ms interval) for a fixed window; counts completed renders.
  Variant: same updates via a `signal$` prop (documented mitigation) —
  proves signals bypass the snapshot path. `data-bench-boundary` markers.
- `churn` page: mount/unmount an island K times (toggle via tracked bool in
  a loop); measure total time + assert DOM settles.
- All benchmarks: "Run" button → `data-bench-status="running|done"`, results
  as JSON in `<pre data-bench-results>` + `console.log` — e2e asserts `done`
  + parseable JSON, never numeric thresholds.

## App 2 — `examples/dashboard`

Realistic mixed app exercising all three layers + all bridges.

- Routes: `index` (island grid), `feed`, `deep-dive`.
- Services: `metrics` (@tracked cpu/mem/net, ticking via interval),
  `session` (user name, editable), `feed` (tracked item list, prepend API).
- `index`: Glimmer shell + Octane islands —
  `StatCard.tsrx` ×3 (`useEmber(() => metrics.cpu)` — fine-grained reads),
  `UserPanel.tsrx` (`useService('session')`, edit form writing back),
  `QuickNav.tsrx` (`useRouter().transitionTo` buttons).
- `feed`: mixed list — Glimmer header + Octane `LiveFeed.tsrx` island
  (useService feed items; Octane-local "expand item" state proves local
  state survives Ember-driven updates).
- `deep-dive`: `octaneComponent(DeepDive)` exported as route template —
  whole-route Octane with @model/@controller props.
- Markers: `data-test-stat="cpu|mem|net"`, `data-test-feed-item`,
  `data-test-route-banner` on each page for e2e.

## App 3 — `examples/edge-cases`

Correctness stress surface (feeds QUnit-style scenarios through real pages).

- Sections on one route (no extra routes needed):
  - **siblings**: same `Counter.tsrx` mounted twice on the page — independent
    state (`data-test-twin="a|b"`).
  - **args-update**: `octaneComponent`-wrapped component whose named args
    change from Ember side (input → prop mirror).
  - **churn-toggle**: rapid mount/unmount toggle (button spam-safe) —
    unmount cleanup per spec.
  - **signal-prop**: `signal$` created in Ember template context, passed as
    prop — Octane subscribes; Ember-side writes update DOM WITHOUT
    subtree re-render (counter of renders shown in island proves it).
  - **error-boundary**: Octane component throwing on a flag prop inside
    `ErrorBoundary`; Ember chrome around it must survive; island recovers
    when flag clears.
- Markers per section; e2e asserts each case's invariant.

## Automated tests

1. `e2e/` — `@playwright/test`, `channel: 'chrome'`, `webServer` boots
   `vite dev` (port 4680, `strictPort`). Specs:
   - `dashboard.spec.ts` — markers, stat updates over time, session
     write-back both directions, router nav to deep-dive.
   - `benchmark.spec.ts` — each page runs → `data-bench-status=done`,
     JSON parses, expected keys present.
   - `edge-cases.spec.ts` — twin independence, arg mirror, churn settles,
     signal prop updates without re-render count bump, error boundary
     recovery.
   - `demo-app.spec.ts` — smoke: existing demo still renders (regression).
2. Root QUnit additions (tests/) — plugin-level gaps:
   - sibling islands independent state;
   - `octaneComponent` arg updates post-mount (currently only initial mount);
   - remount after unmount on same host;
   - Octane render throw → waiter released (no settled() hang) + Ember intact.
3. `pnpm test:e2e` script + README section; CI workflow optional.

## Acceptance criteria

- `npx pnpm test` — all QUnit green (existing 7 + new).
- `npx pnpm test:e2e` — all playwright specs green.
- `npx pnpm lint` clean incl. new files; every .tsrx has .d.tsrx.ts twin.
- Each example page loads at `/examples/<name>/` on `vite dev`.
- No changes to published API surface; spec of record
  (context/specs/bridge-architecture.md) stays truthful.

## As-shipped deltas (recorded 2026-12-09)

- Harness is a single `tests/e2e/examples.spec.mjs` using `playwright-core`
  + system Chrome (not `@playwright/test` + per-app spec files) — lighter
  dependency, no browser download.
- App scope trimmed: benchmark = mount/prop-push timing grid; dashboard =
  cards + ticker + report route; edge-cases = 8-slot churn. The richer
  sections (session/feed/deep-dive, signal-prop, error-boundary) remain
  future work.
- Edge-cases variant swaps use two real component types (ChurnCellA/B),
  exercising Octane's different-type remount, not a prop change.
- `pnpm test`/`pnpm test:e2e` run `pnpm build` first — self-imports
  resolve through dist/.
