# ADR-0001: Example apps hosted as nested index.html apps on the root vite server

Status: accepted (WI-0001)
Date: 2026-12-09

## Context

Need 2–3 example applications for benchmarking + testing the bridge, with
automated tests, without destabilizing the addon package.

## Decision

- Three apps under `examples/`: `benchmark` (perf), `dashboard`
  (integration), `edge-cases` (correctness stress).
- Hosted as `examples/<name>/index.html` + `examples/<name>/app.{gts,ts}`
  booted by `App.create()` — vite dev serves them at `/examples/<name>/`;
  no workspace packages, no extra installs, shared `ember-octanejs` imports.
- E2E via `@playwright/test` + `channel:'chrome'` (system Chrome at
  /opt/google/chrome/chrome — no browser download), `webServer` = `vite dev`
  on a dedicated port; specs assert DOM markers + benchmark completion —
  never wall-clock thresholds.
- Benchmarks record timings to DOM/console for humans + artifacts; CI
  asserts structure (rows rendered, rounds completed, JSON parseable).

## Consequences

+ One install, one lockfile, examples always compile against the in-repo
  addon — they ARE the dogfood.
+ Adding an example = one directory; `pnpm test:e2e` covers all.
- Playwright spec timing is environment-bound; keep assertions structural.
- Each example .tsrx still needs a .d.tsrx.ts twin.

## Alternatives rejected

- Separate workspace packages (install/config weight, no new coverage).
- Per-app QUnit index.html + testem (heavier harness, QUnit already covers
  the addon API).
- Wall-clock perf gates in CI (flake source; keep benchmarks observational).
