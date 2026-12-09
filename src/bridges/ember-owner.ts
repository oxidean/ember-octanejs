import {
  createContext,
  useContext,
  useSyncExternalStore,
  useMemo,
} from 'octane';
// `runloop`'s `_backburner` export is underscore-private but long-stable —
// ember-inspector and ember-lifeline rely on it. Its 'end' event fires after
// every runloop flush, i.e. after any render/revalidation pass.
import { _backburner } from '@ember/runloop';
import type Owner from '@ember/owner';
import type RouterService from '@ember/routing/router-service';

/**
 * Carries the Ember `Owner` (the DI container) into the Octane subtree.
 * Seeded once at the mount point by the `octane-mount` modifier — Octane's
 * `Context` is itself the Provider component (`{ value, children }` props).
 */
export const EmberOwnerContext = createContext<Owner | null>(null);

/**
 * Bumped after every Ember runloop flush. Snapshot for `useService`, whose
 * whole purpose is "re-read this service's tracked state".
 */
let emberRenderEpoch = 0;

const renderSubscribers = new Set<() => void>();
let listening = false;

function onFlushEnd() {
  emberRenderEpoch++;
  // Isolate subscribers: one throwing `useEmber` getter must not starve the
  // rest of the fan-out. `import Ember from 'ember'` doesn't resolve under
  // Embroider, so errors are surfaced via console.error — rethrowing out of
  // backburner's 'end' event would only reach the global error handler.
  for (const cb of [...renderSubscribers]) {
    try {
      cb();
    } catch (e) {
      console.error('[ember-octanejs] useEmber subscriber failed:', e);
    }
  }
}

/**
 * `useSyncExternalStore` subscribe callback: fires `onStoreChange` after
 * each Ember run completes. Tracked writes dirty tags, which schedules an
 * Ember revalidation pass — piggybacking the runloop's 'end' event means
 * subscribers always re-read after the world has settled into a consistent
 * state (and covers writes that never schedule a visible render at all).
 */
export function onEmberRender(onStoreChange: () => void): () => void {
  renderSubscribers.add(onStoreChange);
  if (!listening) {
    listening = true;
    _backburner.on('end', onFlushEnd);
  }
  return () => {
    renderSubscribers.delete(onStoreChange);
    if (renderSubscribers.size === 0 && listening) {
      listening = false;
      _backburner.off('end', onFlushEnd);
    }
  };
}

/**
 * Read a derived value from Ember's tracked world, reactively.
 *
 * `getter` runs inside Octane's `useSyncExternalStore` snapshot contract:
 * it is called on every Ember flush end; when the returned value changes
 * (Object.is), the component re-renders. The getter must return a stable
 * value per state — returning a fresh object each call (`() => ({...})`)
 * will re-render on every flush; derive in Ember and return primitives
 * or stable references.
 *
 * Prefer this over `useService` when you only need a value — it re-renders
 * only when the value actually changes, not on every Ember flush.
 */
export function useEmber<T>(getter: () => T): T {
  return useSyncExternalStore(onEmberRender, getter);
}

/**
 * Look up an Ember service by name (`useService('session')`).
 *
 * The service object identity is stable, so reactivity here is coarse:
 * the component re-renders whenever Ember flushes. Keep derivation work
 * in Ember or pass derived values through props / `useEmber` for
 * finer-grained updates.
 */
export function useService<T = unknown>(name: string): T {
  const owner = useContext(EmberOwnerContext);
  if (!owner) {
    throw new Error(
      'ember-octanejs: useService() must be called inside a tree mounted by {{octane-mount}} / <Octane>',
    );
  }
  const service = useMemo(
    () => owner.lookup(`service:${name}`) as T,
    [owner, name],
  );
  useSyncExternalStore(onEmberRender, () => emberRenderEpoch);
  return service;
}

export function useRouter(): RouterService {
  return useService<RouterService>('router');
}
