import Route from '@ember/routing/route';

export default class OctanePageRoute extends Route {
  model() {
    return { title: 'Title from route model' };
  }
}
