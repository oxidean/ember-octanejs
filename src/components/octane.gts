import type { TOC } from '@ember/component/template-only';
import octaneMount from '../modifiers/octane-mount.ts';

export interface OctaneSignature {
  Args: {
    /** A compiled .tsrx component */
    component: unknown;
    /** Props object for the Octane component (e.g. `(hash a=1 b=2)`) */
    props?: object;
  };
  Element: HTMLDivElement;
  Blocks: { default: [] };
}

/**
 * Mount an Octane component inside a Glimmer template.
 *
 *   <Octane @component={{Counter}} @props={{hash start=5}} class="island" />
 */
const Octane: TOC<OctaneSignature> = <template>
  <div ...attributes {{octaneMount @component @props}}></div>
</template>;

export default Octane;
