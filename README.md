# ember-octanejs

Render [Octane](https://octanejs.dev) components inside an Ember app — as leaf islands in Glimmer templates, as invokable components, or as whole route templates. Ember keeps routing, DI/services, and the app shell; Octane owns the DOM inside its mounted subtree.

**Status:** experiment. Octane itself is beta (pin versions).

## Install

```bash
pnpm add ember-octanejs octane
pnpm add -D @octanejs/vite-plugin @tsrx/oxc@0.24.0
```

Requires the Vite/Embroider build pipeline (`@embroider/vite`). Classic ember-cli (broccoli) builds are not supported.

## Vite setup

```ts
// vite.config.ts
import { defineConfig } from 'vite';
import { extensions, ember } from '@embroider/vite';
import { babel } from '@rollup/plugin-babel';
import { octane } from '@octanejs/vite-plugin';

export default defineConfig({
  plugins: [
    ember(),
    // requireDirective: Octane claims `.tsrx` files by extension only;
    // your .ts/.js/.gts/.tsx files stay on Ember's pipeline.
    octane({ requireDirective: true }),
    babel({ babelHelpers: 'inline', extensions }),
  ],
  resolve: {
    // REQUIRED: the octane plugin seeds resolve.extensions (adding .tsrx)
    // before ember()'s "only if unset" config hook runs, which would drop
    // .gts/.gjs and break extensionless .gts imports. Declare the full
    // list explicitly instead.
    extensions: [...extensions, '.tsrx'],
  },
});
```

For TypeScript, enable `allowArbitraryExtensions` and give each `.tsrx` file a sibling `name.d.tsrx.ts` declaration (see `demo-app/octane/` for examples):

```jsonc
// tsconfig.json
{ "compilerOptions": { "allowArbitraryExtensions": true } }
```

## Usage

### 1. `{{octane-mount}}` — the primitive

```gjs
import octaneMount from 'ember-octanejs/modifiers/octane-mount';
import { Counter } from './counter.tsrx';

<template>
  <div {{octaneMount Counter (hash start=5) onBump=this.save}} />
</template>
```

(In loose-mode/hbs templates the dasherized `{{octane-mount}}` name also works.)

Positional args: `[component, propsObject]`. Named args merge into props. Whenever any argument's tracked value invalidates, the subtree re-renders with a fresh props snapshot — this is where Ember's pull-based invalidation is translated into Octane's push.

### 2. `<Octane>` — a host element + props

```gjs
<Octane @component={{Counter}} @props={{hash start=5}} class="island" />
```

### 3. `octaneComponent()` — first-class invocation

```ts
import { octaneComponent } from 'ember-octanejs';
import { FooPage } from '../octane/foo-page.tsrx';

const Foo = octaneComponent(FooPage);
<template><Foo @model={{@model}} /></template>
```

Or render a whole route in Octane — export the wrapped component as the route's template:

```gts
// app/templates/foo.gts
import { octaneComponent } from 'ember-octanejs';
import { FooPage } from '../octane/foo-page.tsrx';

export default octaneComponent(FooPage);
```

The route's `@model` and `@controller` arrive as Octane props. Constraints: named args only, no positional params, no blocks/children.

### 4. Bridges (import inside `.tsrx` files)

```tsrx
import { useService, useEmber, useRouter } from 'ember-octanejs';

export function SessionPanel() @{
  const session = useService<SessionService>('session');    // DI lookup (generic types it)
  const name = useEmber(() => session.currentUser.name);    // fine-grained reactive read
  const router = useRouter();                               // router service

  <p>{'Hello, ' + name}</p>
}
```

- `useService(name)` — `owner.lookup('service:name')`; re-renders on every Ember flush (coarse — prefer `useEmber` for values).
- `useEmber(getter)` — re-runs the getter after each Ember run completes; re-renders only when the result changes. Powered by `useSyncExternalStore` + the runloop's `end` event.
- `useRouter()` — the router service; wrap `transitionTo` for Octane event handlers.

## How updates cross the boundary

| Direction | Mechanism |
|---|---|
| Ember → Octane | tracked arg invalidates → `modify` re-runs → `root.render(Comp, freshProps)` (immutable snapshot) |
| Octane → Ember | callback props (`props.onSave(...)`), or mutate Ember tracked state directly — services' `@tracked` fields work |
| Ember services → Octane | `useService`/`useEmber` re-read after each Ember runloop flush |

## Tests

Every mount/update is wrapped in an `ember-test-waiters` waiter, so `settled()` accounts for subtree renders. Passive Octane `useEffect`s may still need an extra microtask to land — if a test asserts on effect-driven DOM, `await settled()` then check.

## FastBoot / SSR

Not supported in v1: element modifiers don't run under `env.isInteractive = false` (SSR), so Octane subtrees render as empty host elements server-side and mount client-side. A `renderToString` + `hydrateRoot` path (the `@octanejs/astro` islands approach) is the roadmap item.

## Tradeoffs (honest list)

1. **FastBoot gap** (above) — the biggest one.
2. **Whole-subtree re-render per boundary crossing** — an arg change re-renders the island root (Octane still patches only dirty DOM internally). Prefer fewer/larger islands; pass Octane `signal$`s as props for hot values.
3. **Ember primitives don't cross**: `{{yield}}`, contextual components, `{{on}}`/`{{did-insert}}`, helpers, `{{in-element}}`, splattributes onto Octane DOM, `{{component}}` dispatch, Glint checking inside `.tsrx` (which has its own TS plugin instead).
4. **Two mental models** — the debugger/component tree stops at the boundary. Keep islands self-contained.
5. **Octane is beta** — pin `octane`, `@octanejs/vite-plugin`, and `@tsrx/oxc` versions.
6. **Naming** — this is Octane the framework (octanejs.dev), not the Ember Octane edition. Sorry, the name was taken in both directions.

## FAQ

### How does Octane fit into Ember? There's a fundamental difference in how updates are propagated — Octane promotes `useEffect`; Ember discourages effects.

Octane fits as a **bounded island subsystem**, not a merged programming model. The addon defines a boundary protocol between two propagation styles: outside the boundary everything is normal Ember (tracked state, derivation during render's pull, resources, modifiers); at the boundary, Ember's pull is sampled into immutable props; inside, Octane's rules apply in full — including hooks and effects.

On effects specifically: Octane's own docs call them "escape hatches for things outside Octane's render flow" and it ships `derived$` for derivation — the gap is about *prominence*, not existence. And the documented idiom here keeps Ember's discipline anyway: derive in Ember, pass values down, reserve `useEffect` for genuinely external systems inside the subtree. An Octane component re-deriving props in an effect is a bug by Octane's standards too.

Also: Ember itself shipped the reverse treaty — `renderComponent` (RFC #1099) exists to embed Ember components as islands in foreign hosts, and the guides demonstrate it inside React. This addon is that sanctioned pattern in the other direction.

### "How do you mean? Both render to the browser."

Rendering to the browser is the destination, not the paradigm — like saying TCP and UDP "both send packets." The difference is the contract about when and why DOM gets written:

- **Ember is pull-based**: a tracked write dirties a tag; render pulls — stale reads recompute, once, consistently. No post-commit phase.
- **Octane is push-scheduled**: `setState`/signals schedule work; components re-run; effects synchronize external systems in a separate pass after commit.

Each runtime is blind to the other's invalidation — an Octane `setState` doesn't dirty an Ember tag; a tracked write doesn't schedule an Octane render. The addon's job is impedance-matching those two protocols. If "renders DOM" were sufficient, Ember wouldn't have needed `renderComponent` to carry `into`/`destroy`/`owner`/`env.isInteractive`/`renderSettled` — every one of which maps to a piece of this addon.

### What are the tradeoffs?

See [Tradeoffs](#tradeoffs-honest-list). Short version: FastBoot, boundary re-render granularity, lost Ember primitives inside subtrees, two mental models, beta dependencies.

## Examples

Three runnable apps ship in `examples/` and are served by the same dev server
(`pnpm start` → http://localhost:4200/examples/&lt;name&gt;/):

- `examples/benchmark/` — mount/prop-push timings across 50–200 islands
- `examples/dashboard/` — stat-card islands, a live service-bridge ticker,
  and a whole route rendered via `octaneComponent()`
- `examples/edge-cases/` — churn stress: mount/unmount, variant swaps,
  rapid prop pushes across sibling islands

`pnpm test:e2e` drives all three in Chrome (playwright-core; set
`CHROME_PATH` if Chrome isn't at `/opt/google/chrome/chrome`).

## Layout

```
src/
  modifiers/octane-mount.ts   # {{octane-mount}}
  components/octane.gts       # <Octane>
  octane-component.ts         # octaneComponent() — setComponentManager shim
  bridges/ember-owner.ts      # EmberOwnerContext, useService/useEmber/useRouter
  -private/waiter.ts          # ember-test-waiters integration
demo-app/                     # runnable demo (pnpm start)
examples/                     # benchmark / dashboard / edge-cases apps
tests/                        # qunit suite (pnpm test) + e2e harness (pnpm test:e2e)
```

## Compatibility

- Ember ≥ 5.8 (LTS tested via .try.mjs scenarios), Vite/Embroider build (`@embroider/vite`)
- `octane` ≥ 0.32 (beta — pin exact versions)
- Node ≥ 22.22.2

## License

MIT
