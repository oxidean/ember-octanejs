import Route from '@ember/routing/route';

export default class ReportRoute extends Route {
  model() {
    return { period: 'last 7 days', rows: [120, 180, 140, 220, 190, 310, 265] };
  }
}
