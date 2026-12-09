import { module, test } from 'qunit';
import { setupApplicationTest } from 'ember-qunit';
import { click, visit } from '@ember/test-helpers';

module('Application | octane route', function (hooks) {
  setupApplicationTest(hooks);

  test('a whole route can be rendered by Octane', async function (assert) {
    await visit('/octane-page');

    assert.dom('[data-test-octane-page]').exists();
    assert
      .dom('[data-test-octane-page] p')
      .hasText('Whole route rendered by Octane. Count: 0');

    await click('[data-test-octane-page] button');
    assert
      .dom('[data-test-octane-page] p')
      .hasText('Whole route rendered by Octane. Count: 1');
  });
});
