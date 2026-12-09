# Repo conventions

## Commands

- Always `npx pnpm` — the `pnpm` shim is a broken corepack stub under volta.
- `npx pnpm build` — rollup publish build; `npx pnpm test` — vite build
  `--mode=development` + testem headless Chrome; `npx pnpm lint` —
  concurrently eslint + `ember-tsc --noEmit` + prettier check.
- `npx pnpm start` — vite dev server (index.html at root; any nested
  `*/index.html` is also served — e.g. /examples/<app>/).

## Code style

- TypeScript everywhere; `erasableSyntaxOnly` is on — no parameter
  properties, no enums; use `as const` objects.
- `.gts`/`precompileTemplate` for Ember-side templates; `.tsrx` for Octane
  components. Every `.tsrx` needs a sibling `name.d.tsrx.ts` with
  `ComponentBody<P>` declarations until upstream ships typings.
- eslint ignores `**/*.tsrx`; prettier ignores `*.tsrx` (see .prettierignore /
  eslint.config.mjs) — keep ignores when adding new extensions.
- Never re-arm `scheduleOnce('afterRender')` loops for reactivity — they
  deadlock `settled()`; use `_backburner.on('end')`.

## Testing

- QUnit + testem headless Chrome; acceptance + integration tests under
  tests/; waiters already cover Octane renders — always `await settled()`
  before asserting, and give passive Octane effects a microtask if needed.
- Demo/test fixtures live in demo-app/ + tests/fixtures/; fixture .tsrx
  files need their .d.tsrx.ts twins or ember-tsc fails.
