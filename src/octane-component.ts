import {
  capabilities,
  setComponentManager,
  setComponentTemplate,
} from '@ember/component';
import { precompileTemplate } from '@ember/template-compilation';
import { tracked } from '@glimmer/tracking';
import type Owner from '@ember/owner';
import type { ComponentLike } from '@glint/template';
import OctaneMountModifier from './modifiers/octane-mount.ts';

class OctaneComponentState {
  // @tracked so updateComponent()'s write actually invalidates the
  // {{octaneMount}} arg references in MOUNT_TEMPLATE — plain fields would
  // produce const-tagged references and rely on incidental re-validation.
  @tracked componentDef: unknown;
  @tracked namedArgs: object;

  constructor(componentDef: unknown, namedArgs: object) {
    this.componentDef = componentDef;
    this.namedArgs = namedArgs;
  }
}

/**
 * Drives `octaneComponent()`-wrapped classes through the Ember component
 * lifecycle. Ember owns the boundaries (creation, arg updates, teardown);
 * Octane owns everything inside the mounted element.
 */
class OctaneComponentManager {
  static create(owner: Owner) {
    return new this(owner);
  }

  capabilities = capabilities('3.13', {
    destructor: true,
    updateHook: true,
  });

  owner: Owner;

  constructor(owner: Owner) {
    this.owner = owner;
  }

  createComponent(factory: unknown, args: { named: object }) {
    // For strict-mode-invoked classes the factory is the class itself;
    // for DI-registered ones it is `{ class, create }`.
    const record = factory as {
      class?: { componentDef?: unknown };
      componentDef?: unknown;
    };
    const componentDef =
      record.class?.componentDef ?? record.componentDef ?? factory;
    return new OctaneComponentState(componentDef, args.named);
  }

  getContext(state: OctaneComponentState) {
    return state;
  }

  getSelf(state: OctaneComponentState) {
    return state;
  }

  updateComponent(state: OctaneComponentState, args: { named: object }) {
    state.namedArgs = args.named;
  }

  destroyComponent() {
    // The {{octane-mount}} modifier owns the Octane root and unmounts it
    // via its own destructor when the host element is torn down.
  }
}

const MOUNT_TEMPLATE = precompileTemplate(
  '<div ...attributes {{octaneMount this.componentDef this.namedArgs}}></div>',
  {
    scope: () => ({ octaneMount: OctaneMountModifier }),
  },
);

const OctaneShimBase = setComponentManager(
  (owner: Owner) => OctaneComponentManager.create(owner),
  class {},
);
setComponentTemplate(MOUNT_TEMPLATE, OctaneShimBase);

/**
 * Wrap a compiled .tsrx component so it can be invoked like a Glimmer
 * component — angle-bracket syntax, named args forwarded as Octane props:
 *
 *   import { octaneComponent } from 'ember-octanejs';
 *   import { FooPage } from '../octane/foo-page.tsrx';
 *
 *   const Foo = octaneComponent(FooPage);
 *   <template><Foo @model={{@model}} /></template>
 *
 * Or make an entire route render in Octane by exporting the wrapped
 * component as the route's template:
 *
 *   // app/templates/foo.gts
 *   import { octaneComponent } from 'ember-octanejs';
 *   import { FooPage } from '../octane/foo-page.tsrx';
 *   export default octaneComponent(FooPage);
 *
 * The route's `@model` and `@controller` arrive as Octane props.
 * Constraints: named args only (no positional params, no blocks/children).
 */
export function octaneComponent<P = object>(componentDef: unknown) {
  return class OctaneComponent extends OctaneShimBase {
    static componentDef = componentDef;
  } as unknown as ComponentLike<{
    Element: HTMLDivElement;
    Args: { Named: P };
  }>;
}
