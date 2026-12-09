import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import {
  click,
  render,
  settled,
  setupOnerror,
  waitUntil,
} from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import { Octane, octaneComponent, octaneMount } from 'ember-octanejs';
import {
  Boom,
  CallbackPanel,
  CoarsePanel,
  Counter,
  EffectProbe,
  Mirror,
  SessionPanel,
  ThrowingMirror,
} from '../fixtures/octane-components.tsrx';
import type DemoCounterService from '../services/demo-counter.ts';

declare global {
  interface Window {
    __octaneMounts?: number;
    __octaneCleanups?: number;
    __throwNextGetter?: boolean;
    __emberErrors?: unknown[];
  }
}

class State {
  @tracked value = 0;
  @tracked shown = true;
  @tracked component: unknown = null;
  @tracked saved = 0;
}

module('Integration | octane bridge', function (hooks) {
  setupRenderingTest(hooks);

  test('a falsy @component unmounts the island and remounts cleanly', async function (assert) {
    window.__octaneMounts = 0;
    window.__octaneCleanups = 0;
    const state = new State();
    state.component = EffectProbe;

    await render(
      <template><Octane @component={{state.component}} /></template>,
    );
    assert.dom('[data-test-effect-probe]').exists();
    await waitUntil(() => window.__octaneMounts === 1);

    state.component = null;
    await settled();
    await waitUntil(() => window.__octaneCleanups === 1);
    assert
      .dom('[data-test-effect-probe]')
      .doesNotExist('the stale subtree is gone, not left mounted');

    state.component = Counter;
    await settled();
    assert.dom('[data-test-octane-counter] span').hasText('Octane count: 0');
  });

  test('sibling islands keep independent Octane state', async function (assert) {
    await render(
      <template>
        <div data-test-twin="a"><Octane @component={{Counter}} /></div>
        <div data-test-twin="b"><Octane @component={{Counter}} /></div>
      </template>,
    );

    await click('[data-test-twin="a"] button');

    assert.dom('[data-test-twin="a"] span').hasText('Octane count: 1');
    assert.dom('[data-test-twin="b"] span').hasText('Octane count: 0');
  });

  test('multiple useService subscribers all receive Ember updates', async function (assert) {
    const counter = this.owner.lookup(
      'service:demo-counter',
    ) as DemoCounterService;

    await render(
      <template>
        <div data-test-first><Octane @component={{SessionPanel}} /></div>
        <div data-test-second><Octane @component={{SessionPanel}} /></div>
      </template>,
    );

    counter.increment();
    await settled();

    assert
      .dom('[data-test-first] [data-test-session-panel] p')
      .hasText('Octane sees service clicks: 1');
    assert
      .dom('[data-test-second] [data-test-session-panel] p')
      .hasText('Octane sees service clicks: 1');
  });

  test('useService alone re-renders on Ember flushes (coarse path)', async function (assert) {
    const counter = this.owner.lookup(
      'service:demo-counter',
    ) as DemoCounterService;

    await render(<template><Octane @component={{CoarsePanel}} /></template>);
    assert.dom('[data-test-coarse-panel]').hasText('Coarse clicks: 0');

    counter.increment();
    await settled();

    assert.dom('[data-test-coarse-panel]').hasText('Coarse clicks: 1');
  });

  test('a throwing useEmber getter does not starve sibling subscribers', async function (assert) {
    const counter = this.owner.lookup(
      'service:demo-counter',
    ) as DemoCounterService;

    await render(
      <template>
        <div data-test-good><Octane @component={{SessionPanel}} /></div>
        <div data-test-bad><Octane @component={{ThrowingMirror}} /></div>
      </template>,
    );

    window.__throwNextGetter = true;
    counter.increment();
    // settled() resolving here is itself part of the contract: the throwing
    // snapshot read is contained by Octane and must not wedge the runloop.
    await settled();

    assert
      .dom('[data-test-throwing-mirror]')
      .hasText(
        'Throwing clicks: 1',
        'the failed island recovered on a later flush',
      );
    assert
      .dom('[data-test-good] [data-test-session-panel] p')
      .hasText(
        'Octane sees service clicks: 1',
        'the healthy subscriber still got its update',
      );
  });

  test('unmounting runs Octane effect cleanup', async function (assert) {
    window.__octaneMounts = 0;
    window.__octaneCleanups = 0;
    const state = new State();

    await render(
      <template>
        {{#if state.shown}}
          <Octane @component={{EffectProbe}} />
        {{/if}}
      </template>,
    );
    assert.strictEqual(window.__octaneMounts, 1);

    state.shown = false;
    await settled();
    await waitUntil(() => window.__octaneCleanups === 1);

    assert.strictEqual(
      window.__octaneCleanups,
      1,
      'root.unmount() ran the effect cleanup',
    );
  });

  test('an Octane render error releases the waiter and Ember survives', async function (assert) {
    const errors: Error[] = [];
    setupOnerror((error: Error) => {
      errors.push(error);
    });
    const state = new State();
    state.shown = false;

    await render(
      <template>
        <Octane @component={{Boom}} @props={{hash when=state.shown}} />
        <p data-test-ember-side>Ember side: {{state.value}}</p>
      </template>,
    );
    assert.dom('[data-test-boom]').hasText('still alive');

    state.shown = true;
    await settled();

    assert.true(
      errors.some((e) => e.message === 'octane fixture boom'),
      'the render error surfaced through Ember.onerror',
    );

    // the render transaction aborted, but Ember itself still responds to
    // tracked writes — the island failure didn't take the app down.
    state.value = 42;
    await settled();
    assert.dom('[data-test-ember-side]').hasText('Ember side: 42');
  });

  test('the {{octane-mount}} modifier accepts props positionally and by name', async function (assert) {
    await render(
      <template>
        <div
          data-test-direct
          {{octaneMount Mirror (hash value=1) value=2}}
        ></div>
      </template>,
    );

    assert
      .dom('[data-test-direct] [data-test-octane-mirror]')
      .hasText('Mirror: 2', 'named args merge over positional props');
  });

  test('splattributes land on the host element', async function (assert) {
    const WrappedMirror = octaneComponent<{ value: number }>(Mirror);

    await render(
      <template>
        <Octane
          @component={{Mirror}}
          @props={{hash value=1}}
          class="island-a"
          data-test-host-a
        />
        <WrappedMirror @value={{2}} class="island-b" data-test-host-b />
      </template>,
    );

    assert.dom('[data-test-host-a]').hasClass('island-a');
    assert.dom('[data-test-host-b]').hasClass('island-b');
  });

  test('callback props let Octane call back into Ember', async function (assert) {
    const state = new State();
    const onSave = (n: number) => {
      state.saved = n;
    };

    await render(
      <template>
        <Octane @component={{CallbackPanel}} @props={{hash onSave=onSave}} />
        <p data-test-saved>Saved: {{state.saved}}</p>
      </template>,
    );

    await click('[data-test-callback-panel]');

    assert.strictEqual(state.saved, 1);
    assert.dom('[data-test-saved]').hasText('Saved: 1');
  });

  test('remounting an island resets Octane-local state', async function (assert) {
    const state = new State();

    await render(
      <template>
        {{#if state.shown}}
          <Octane @component={{Counter}} />
        {{/if}}
      </template>,
    );

    await click('[data-test-octane-counter] button');
    assert.dom('[data-test-octane-counter] span').hasText('Octane count: 1');

    state.shown = false;
    await settled();
    state.shown = true;
    await settled();

    assert.dom('[data-test-octane-counter] span').hasText('Octane count: 0');
  });

  test('Octane-local state survives an Ember-driven prop push', async function (assert) {
    const state = new State();
    const label = () => (state.value === 0 ? 'Count A: ' : 'Count B: ');

    await render(
      <template>
        <Octane @component={{Counter}} @props={{hash label=(label)}} />
      </template>,
    );

    await click('[data-test-octane-counter] button');
    assert.dom('[data-test-octane-counter] span').hasText('Count A: 1');

    state.value = 1;
    await settled();

    assert
      .dom('[data-test-octane-counter] span')
      .hasText('Count B: 1', 'props changed, local state kept (reconciled)');
  });

  test('same-tick tracked writes coalesce into one fresh snapshot', async function (assert) {
    const state = new State();

    await render(
      <template>
        <Octane @component={{Mirror}} @props={{hash value=state.value}} />
      </template>,
    );

    state.value = 1;
    state.value = 2;
    await settled();

    assert.dom('[data-test-octane-mirror]').hasText('Mirror: 2');
  });

  test('useService outside a mounted island throws a clear error', async function (assert) {
    const { createRoot, createElement, flushSync } = await import('octane');
    const host = document.createElement('div');
    const root = createRoot(host);

    assert.throws(
      () => flushSync(() => root.render(createElement(SessionPanel as never))),
      /must be called inside a tree mounted by/,
    );
    root.unmount();
  });
});
