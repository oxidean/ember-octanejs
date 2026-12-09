import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { hash } from '@ember/helper';
import { pageTitle } from 'ember-page-title';
import { LinkTo } from '@ember/routing';
import { Octane } from 'ember-octanejs';
import { Counter, Mirror } from '../octane/counter.tsrx';
import { SessionPanel } from '../octane/session-panel.tsrx';
import type DemoCounterService from '../services/demo-counter.ts';

export default class ApplicationTemplate extends Component {
  @service declare demoCounter: DemoCounterService;

  @tracked emberCount = 0;
  bump = () => this.emberCount++;

  <template>
    {{pageTitle "ember-octanejs demo"}}

    <h1>ember-octanejs demo</h1>
    <nav>
      <LinkTo @route="octane-page">Route rendered by Octane →</LinkTo>
    </nav>

    <section>
      <h2>Leaf island: Octane-local state</h2>
      <Octane @component={{Counter}} @props={{hash label="Octane count: "}} />
    </section>

    <section>
      <h2>Props: Ember tracked → Octane</h2>
      <button type="button" {{on "click" this.bump}}>
        Ember increment ({{this.emberCount}})
      </button>
      <Octane @component={{Mirror}} @props={{hash value=this.emberCount}} />
    </section>

    <section>
      <h2>Service bridge</h2>
      <p>Ember sees service clicks: {{this.demoCounter.clicks}}</p>
      <Octane @component={{SessionPanel}} />
    </section>

    {{outlet}}
  </template>
}
