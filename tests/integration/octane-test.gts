import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { click, render, settled } from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import { Octane, octaneComponent } from 'ember-octanejs';
import {
  Counter,
  Mirror,
  SessionPanel,
} from '../fixtures/octane-components.tsrx';
import type DemoCounterService from '../services/demo-counter.ts';

class State {
  @tracked value = 0;
}

module('Integration | octane', function (hooks) {
  setupRenderingTest(hooks);

  test('<Octane> mounts a .tsrx component and Octane state updates it', async function (assert) {
    await render(
      <template>
        <Octane @component={{Counter}} @props={{hash label="Octane count: "}} />
      </template>,
    );

    assert.dom('[data-test-octane-counter] span').hasText('Octane count: 0');

    await click('[data-test-octane-counter] button');

    assert.dom('[data-test-octane-counter] span').hasText('Octane count: 1');
  });

  test('Ember tracked arg changes push fresh props into the subtree', async function (assert) {
    const state = new State();

    await render(
      <template>
        <Octane @component={{Mirror}} @props={{hash value=state.value}} />
      </template>,
    );

    assert.dom('[data-test-octane-mirror]').hasText('Mirror: 0');

    state.value = 42;
    await settled();

    assert.dom('[data-test-octane-mirror]').hasText('Mirror: 42');
  });

  test('octaneComponent() wraps a .tsrx as an invokable component', async function (assert) {
    const WrappedMirror = octaneComponent<{ value: number }>(Mirror);
    const state = new State();

    await render(<template><WrappedMirror @value={{state.value}} /></template>);

    assert.dom('[data-test-octane-mirror]').hasText('Mirror: 0');

    state.value = 7;
    await settled();

    assert.dom('[data-test-octane-mirror]').hasText('Mirror: 7');
  });

  test('service bridge: Octane reads and mutates an Ember service', async function (assert) {
    const counter = this.owner.lookup(
      'service:demo-counter',
    ) as DemoCounterService;

    await render(<template><Octane @component={{SessionPanel}} /></template>);

    assert
      .dom('[data-test-session-panel] p')
      .hasText('Octane sees service clicks: 0');

    // Ember-side mutation propagates into the Octane subtree
    counter.increment();
    await settled();
    assert
      .dom('[data-test-session-panel] p')
      .hasText('Octane sees service clicks: 1');

    // Octane-side mutation propagates back to Ember
    await click('[data-test-session-panel] button');
    assert.strictEqual(counter.clicks, 2);
    assert
      .dom('[data-test-session-panel] p')
      .hasText('Octane sees service clicks: 2');
  });

  test('unmounting cleans up the Octane subtree', async function (assert) {
    const state = new State();

    await render(
      <template>
        {{#if state.value}}
          <Octane @component={{Mirror}} @props={{hash value=1}} />
        {{/if}}
      </template>,
    );
    assert.dom('[data-test-octane-mirror]').doesNotExist();

    state.value = 1;
    await settled();
    assert.dom('[data-test-octane-mirror]').exists();

    state.value = 0;
    await settled();
    assert.dom('[data-test-octane-mirror]').doesNotExist();
  });
});
