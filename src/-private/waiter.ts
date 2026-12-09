import { buildWaiter } from '@ember/test-waiters';

/**
 * Wraps every Octane mount/update so `settled()` in tests waits for
 * subtree renders the same way `renderSettled()` covers Ember's own
 * `renderComponent`. No-op cost in production builds.
 */
export const octaneWaiter = buildWaiter('ember-octanejs:render');
