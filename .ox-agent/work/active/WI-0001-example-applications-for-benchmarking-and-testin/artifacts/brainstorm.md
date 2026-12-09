# Brainstorm — WI-0001: Example applications for benchmarking and testing

## Divergent: candidate app set (user asked 2–3)

| Option | What it is | Exercises | Verdict |
|---|---|---|---|
| A. `benchmark` | perf pages: N-row list in Octane vs identical Glimmer; boundary-prop-update throughput; mount/unmount churn | the props-snapshot boundary cost — the spec's key perf claim | IN |
| B. `dashboard` | realistic mixed app: Glimmer shell + nav; Octane islands (stat cards, live feed, chart-ish grid); whole-route Octane page; service bridge | all 3 API layers + useService/useEmber/useRouter + routing | IN |
| C. `edge-cases` | stress/correctness pages: sibling islands, same component twice, rapid toggle mount/unmount, signal props, error boundary | correctness gaps reviewers flagged; regression surface | IN |
| D. `todo` | canonical whole-app Octane | overlap with B's whole-route page; less new surface | OUT |

Three apps (A+B+C) satisfy "two or three" with disjoint coverage:
benchmark=perf, dashboard=integration, edge-cases=correctness/regression.

## Divergent: hosting model

- **Nested `examples/<name>/index.html` under the same vite root** — zero new
  packages, shared node_modules, `vite dev` serves `/examples/<name>/`.
  Chosen.
- Separate workspace packages — rejected: install weight, config dup, no new
  coverage; revisit if examples need isolation.

## Divergent: test harness for example apps

- **Playwright e2e** (`@playwright/test`, `channel:'chrome'` → installed
  Chrome, no browser download): dev-server pages, real navigation, reads
  benchmark output from DOM. Chosen — matches how apps are actually consumed.
- Per-app QUnit `index.html` + extra testem configs: heavier, duplicates
  harness; QUnit already covers the addon API via demo-app.
- Extend root QUnit: can't — one app per test page.

## Convergent decisions (feed ADR/spec)

1. Three apps under `examples/`: `benchmark`, `dashboard`, `edge-cases`.
2. Each: own `index.html` + `app.{gts,ts}` + templates + `.tsrx` components
   with `.d.tsrx.ts` twins; share demo-app's service patterns.
3. Playwright e2e suite at `e2e/`, `channel:'chrome'`, `webServer` reuses
   `vite dev` on a fixed port; spec per app asserting rendered markers +
   interactions + benchmark completion (no timing thresholds — record only).
4. Wire `pnpm test:e2e` script; document in README.
5. Any review-agent findings land as spec constraints before planning.

## Risks / open questions

- Playwright deps install size — mitigated by channel:'chrome' (system
  binary) but @playwright/test npm package still needed (devDep).
- Benchmark numbers are environment-dependent → assert structure not values.
- Examples add .tsrx surface — every file needs its .d.tsrx.ts twin.
