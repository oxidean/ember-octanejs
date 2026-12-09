---
covers:
  - src/**
  - tests/**
  - demo-app/**
  - vite.config.mjs
---

# ember-octanejs bridge architecture (spec of record)

## Intent

Render Octane (octanejs.dev — compiled React-API framework) inside an Ember
app as a bounded island subsystem. Ember keeps routing, DI/services, and the
app shell; Octane owns the DOM inside mounted subtrees. Octane-in-Ember only
(no Glimmer children inside Octane in v1).

## Paradigm contract

- Ember = pull-based autotracking; Octane = push-scheduled + post-commit
  effects. Each runtime is blind to the other's invalidation. The addon is an
  impedance-matching boundary, not a merged programming model.
- Boundary protocol:
  - Ember → Octane: tracked arg invalidates → modifier `modify` re-runs →
    `root.render(Comp, freshPropsSnapshot)` (immutable snapshot down).
  - Octane → Ember: callback props, or mutate Ember tracked state (service
    `@tracked` fields work directly).
  - Ember services → Octane: `useService`/`useEmber` re-read after each Ember
    runloop completes (`_backburner.on('end')`, NOT a re-arming
    `scheduleOnce('afterRender')` — that deadlocks `settled()`).

## API layers

1. `{{octane-mount}}` element modifier — createRoot + flushSync(render) on
   every modify; unmount via registerDestructor; every render wrapped in an
   ember-test-waiters token.
2. `<Octane @component @props ...attributes>` — wrapper component.
3. `octaneComponent(tsrxFn)` — `setComponentManager` + `setComponentTemplate`
   shim → invocable `<Foo @arg/>`, incl. whole route templates (export the
   wrapped component as the route's default). Manager `factory` may be the
   class itself OR `{class}` — handle both. Named args only; no positional
   params, no blocks.

## Bridges (inside .tsrx)

`EmberOwnerContext` (Octane Context — callable, `{value, children}` props, NO
`.Provider`), `useService(name)`, `useEmber(getter)` (useSyncExternalStore +
backburner 'end'), `useRouter()`.

## Build contract

- Requires Vite/Embroider build (`@embroider/vite`). No classic broccoli.
- `@octanejs/vite-plugin` with `requireDirective: true` — claims `.tsrx` by
  extension only; Ember pipeline keeps `.ts/.js/.gts`.
- MUST set `resolve.extensions` explicitly in vite.config to
  `[...extensions, '.tsrx']` — the octane plugin seeds the list in an early
  config hook before `ember()`'s only-if-unset hook runs, which otherwise
  drops `.gts`/`.gjs` and breaks extensionless app imports in dev.
- TypeScript: `allowArbitraryExtensions: true` + sibling `name.d.tsrx.ts`
  declarations (`ComponentBody<P>` type) for each `.tsrx` file.

## Known limits

- No SSR/FastBoot: modifiers don't run under `env.isInteractive:false`;
  subtrees render empty server-side, mount client-side.
- Whole-subtree re-render per boundary crossing (prefer fewer/larger islands;
  pass `signal$` props for hot values).
- Ember primitives don't cross the boundary (yield, modifiers, helpers,
  splattributes onto Octane DOM, `{{component}}` dispatch).
- Octane is beta — pin `octane`, `@octanejs/vite-plugin`, `@tsrx/oxc`.
