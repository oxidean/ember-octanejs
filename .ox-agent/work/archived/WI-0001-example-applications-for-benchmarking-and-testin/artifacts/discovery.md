# Discovery — WI-0001: Example applications for benchmarking and testing

## Work item intent (from user)

Create 2–3 example applications usable for benchmarking and testing the
ember-octanejs bridge. Automated tests for the plugin AND the example apps.
Changes land on the `init` branch of PR #1 (oxidean/ember-octanejs).

## Repo state discovered

- Single-package v2 addon blueprint. `src/` = published addon (all bridge
  code), `demo-app/` = dev app (ember-strict-application-resolver), `tests/`
  = QUnit suite built via `tests/index.html` input in vite.config.mjs, run by
  testem + headless Chrome.
- `vite dev` serves `index.html` at root AND any nested `*/index.html` — an
  `examples/<name>/index.html` needs no new package, workspace entry, or
  install. Verified live: dev server serves app pages directly.
- Each example app boots via `import { App } from './app'; App.create({})` in
  its own index.html — same pattern as root index.html (see
  demo-app/app.gts).
- 7/7 tests currently green: leaf island, prop-push, octaneComponent(),
  whole-route, bidirectional service bridge, unmount.
- Known bridge constraint for benchmarks: every boundary crossing re-renders
  the whole Octane subtree (props snapshot). Fewer/larger islands + signal$
  props are the documented mitigation — good benchmark material.
- `resolve.extensions` must be explicit or dev resolution breaks (spec).

## Constraints for example apps

- Must be Ember apps (strict resolver) so the bridge is exercised end-to-end.
- Need .tsrx fixture components + sibling .d.tsrx.ts declarations
  (allowArbitraryExtensions is already on).
- Automated: QUnit acceptance tests can only boot ONE app per index.html —
  example apps need their own test entry OR a Playwright/e2e harness that
  drives `vite dev` pages. Playwright + `channel: 'chrome'` can reuse the
  installed /opt/google/chrome/chrome — no browser download.
- Benchmarks: in-page runner writing results to DOM/console + playwright
  spec asserting completion marker + sane output — avoids flaky timing
  thresholds in CI.

## Prior art / related specs of record

- `context/specs/bridge-architecture.md` — the boundary contract all
  examples must respect (props snapshots, no Glimmer-in-Octane, runloop-end
  bridge, .d.tsrx.ts convention).
- Plan file ~/.devin/plans/plan-2d907f66f5ad48c7.md — original architecture
  + tradeoffs (benchmarks should illuminate Q3's "subtree re-render per
  crossing" claim).

## Review streams in flight

Three independent code reviews (bridge correctness, packaging/conventions,
test-gap analysis) run concurrently; their findings feed specification.
