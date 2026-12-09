import Service from '@ember/service';
import { tracked } from '@glimmer/tracking';

export default class DemoCounterService extends Service {
  @tracked clicks = 0;

  increment = () => {
    this.clicks++;
  };
}
