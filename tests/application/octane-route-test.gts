import { module, test } from 'qunit';
import { setupApplicationTest } from 'ember-qunit';
import { click, currentURL, visit } from '@ember/test-helpers';

module('Application | octane route', function (hooks) {
  setupApplicationTest(hooks);

  test('a whole route can be rendered by Octane', async function (assert) {
    await visit('/octane-page');

    assert.dom('[data-test-octane-page]').exists();
    assert
      .dom('[data-test-octane-page] h1')
      .hasText('Title from route model', 'the route model arrived as a prop');
    assert
      .dom('[data-test-octane-page] p')
      .hasText('Whole route rendered by Octane. Count: 0');

    await click('[data-test-octane-page] button');
    assert
      .dom('[data-test-octane-page] p')
      .hasText('Whole route rendered by Octane. Count: 1');
  });

  test('the useRouter bridge navigates from inside Octane', async function (assert) {
    await visit('/');

    await click('[data-test-router-button]');

    assert.strictEqual(currentURL(), '/octane-page');
    assert.dom('[data-test-octane-page]').exists();
  });
});
