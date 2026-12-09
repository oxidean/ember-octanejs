import Component from '@glimmer/component';
import { service } from '@ember/service';
import { hash } from '@ember/helper';
import { LinkTo } from '@ember/routing';
import { Octane } from 'ember-octanejs';
import { StatCard } from '../../shared/octane/stat-card.tsrx';
import { TickerPanel } from '../../shared/octane/ticker-panel.tsrx';
import type Owner from '@ember/owner';
import type MetricsService from '../services/metrics.ts';

export default class ApplicationTemplate extends Component {
  @service declare metrics: MetricsService;

  constructor(owner: Owner, args: object) {
    super(owner, args);
    this.metrics.start();
  }

  <template>
    <nav data-test-sidebar>
      <strong>dashboard</strong>
      <LinkTo @route="index">Overview</LinkTo>
      <LinkTo @route="report" data-test-nav-report>Report (Octane route)</LinkTo>
      <aside>
        Ember sidebar · alerts in service:
        <span data-test-ember-alert-count>{{this.metrics.alerts.length}}</span>
      </aside>
    </nav>

    <main>
      <h1>Overview</h1>

      <div class="cards">
        <Octane
          @component={{StatCard}}
          @props={{hash
            label="Visitors"
            value=this.metrics.visitors
            trend="up"
          }}
        />
        <Octane
          @component={{StatCard}}
          @props={{hash label="Revenue" value=this.metrics.revenue trend="up"}}
        />
        <Octane
          @component={{StatCard}}
          @props={{hash
            label="Alerts"
            value=this.metrics.alerts.length
            trend="flat"
          }}
        />
      </div>

      <h2>Live feed (service bridge)</h2>
      <Octane @component={{TickerPanel}} />

      {{outlet}}
    </main>
  </template>
}
