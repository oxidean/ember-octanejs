import Component from '@glimmer/component';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { hash } from '@ember/helper';
import { Octane } from 'ember-octanejs';
import { ChurnCell } from '../../shared/octane/churn-cell.tsrx';
import type ChurnService from '../services/churn.ts';

export default class ApplicationTemplate extends Component {
  @service declare churn: ChurnService;

  <template>
    <h1>ember-octanejs edge cases</h1>

    <p>
      Rapid mount/unmount churn, component-variant swaps (Octane remounts on
      type change), sibling isolation, and a fast prop-push tick.
    </p>

    <button
      type="button"
      data-test-toggle-churn
      {{on "click" this.churn.start}}
    >
      Start churn
    </button>
    <button type="button" data-test-stop-churn {{on "click" this.churn.stop}}>
      Stop
    </button>

    <p>
      tick:
      <span data-test-tick>{{this.churn.tick}}</span>
      · boundary ops:
      <span data-test-ops>{{this.churn.ops}}</span>
      · running:
      {{this.churn.running}}
    </p>

    <div class="slots">
      {{#each this.churn.slots as |slot index|}}
        <div class="slot" data-test-slot={{index}}>
          {{#if slot.on}}
            <Octane
              @component={{ChurnCell}}
              @props={{hash
                variant=slot.variant
                tick=this.churn.tick
                slot=index
              }}
            />
          {{else}}
            <span class="empty">unmounted</span>
          {{/if}}
        </div>
      {{/each}}
    </div>
  </template>
}
