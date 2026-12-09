import Component from '@glimmer/component';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { hash } from '@ember/helper';
import { Octane } from 'ember-octanejs';
import { BenchCell } from '../../shared/octane/bench-cell.tsrx';
import type BenchService from '../services/bench.ts';

export default class ApplicationTemplate extends Component {
  @service declare bench: BenchService;

  mount50 = () => this.bench.mount(50);
  mount200 = () => this.bench.mount(200);
  push100 = () => this.bench.pushProps(100);

  <template>
    <h1>ember-octanejs benchmark</h1>

    <div>
      <button type="button" data-test-mount-50 {{on "click" this.mount50}}>
        Mount 50 islands
      </button>
      <button type="button" data-test-mount-200 {{on "click" this.mount200}}>
        Mount 200 islands
      </button>
      <button type="button" data-test-push-100 {{on "click" this.push100}}>
        Push 100 prop updates
      </button>
      <button type="button" data-test-clear {{on "click" this.bench.clear}}>
        Clear
      </button>
    </div>

    <p data-test-bench-result>{{this.bench.lastResult}}</p>
    <p>tick: {{this.bench.tick}} · islands: {{this.bench.ids.length}}</p>

    <div class="grid">
      {{#each this.bench.ids as |id|}}
        <Octane
          @component={{BenchCell}}
          @props={{hash id=id tick=this.bench.tick}}
        />
      {{/each}}
    </div>
  </template>
}
