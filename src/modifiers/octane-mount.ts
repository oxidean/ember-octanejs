import Modifier from 'ember-modifier';
import { getOwner } from '@ember/owner';
import { registerDestructor } from '@ember/destroyable';
import { createRoot, createElement, flushSync } from 'octane';
import type { ComponentBody, Root } from 'octane';
import { EmberOwnerContext } from '../bridges/ember-owner.ts';
import { octaneWaiter } from '../-private/waiter.ts';

interface OctaneMountSignature {
  Args: {
    Positional: [component: unknown, props?: object];
    Named: Record<string, unknown>;
  };
  Element: HTMLElement;
}

/**
 * Mount an Octane (octanejs.dev) component into an element.
 *
 *   <div {{octane-mount Counter (hash start=5) onBump=this.save}} />
 *
 * positional[0] — the component (a compiled .tsrx component)
 * positional[1] — an optional props object (e.g. built with `hash`)
 * named         — merged into props as well, for one-off conveniences
 *
 * Whenever any argument's tracked value invalidates, `modify` re-runs and
 * the subtree re-renders with a fresh immutable props snapshot — the
 * pull→push translation point between Ember's autotracking and Octane's
 * scheduled re-renders.
 */
export default class OctaneMountModifier extends Modifier<OctaneMountSignature> {
  #root?: Root;
  #owns = false;

  modify(
    element: HTMLElement,
    [component, props]: [unknown, object | undefined],
    named: Record<string, unknown>,
  ) {
    if (!this.#owns) {
      this.#owns = true;
      registerDestructor(this, () => {
        try {
          this.#root?.unmount();
        } catch {
          // teardown must not break Ember's destroy chain
        }
      });
    }

    if (!component) {
      // A falsy component unmounts the island — a stale root would keep the
      // old subtree mounted, subscribed, and interactive.
      this.#root?.unmount();
      this.#root = undefined;
      return;
    }

    this.#root ??= createRoot(element);

    const allProps = { ...(props ?? {}), ...named };
    // NOTE: `modify` runs inside a tracked frame — Ember tags read during
    // the synchronous render (service state via useService/useEmber) are
    // consumed by that frame, so service writes also re-trigger `modify`
    // on top of the intended useSyncExternalStore path (harmless duplicate
    // update). An Octane component writing Ember tracked state *during
    // render* would trip the backtracking assertion.
    const token = octaneWaiter.beginAsync();
    try {
      // flushSync so the mount/update is in the DOM before `modify` returns
      // (tests measure/assert immediately after render).
      flushSync(() => {
        this.#root!.render(
          createElement(
            EmberOwnerContext,
            { value: getOwner(this) ?? null },
            createElement(component as ComponentBody, allProps),
          ),
        );
      });
    } finally {
      queueMicrotask(() => octaneWaiter.endAsync(token));
    }
  }
}
