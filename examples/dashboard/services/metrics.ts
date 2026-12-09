import Service from '@ember/service';
import { tracked } from '@glimmer/tracking';

export default class MetricsService extends Service {
  @tracked visitors = 42;
  @tracked revenue = 1280;
  @tracked alerts: string[] = [];

  #timer?: number;

  start() {
    if (this.#timer) return;
    this.#timer = window.setInterval(() => {
      // deterministic increment — e2e asserts the number changes
      this.visitors += 1 + Math.floor(Math.random() * 4);
      this.revenue += Math.floor(Math.random() * 40);
      if (Math.random() < 0.2) {
        this.alerts = [
          ...this.alerts,
          `alert @ ${new Date().toLocaleTimeString()}`,
        ].slice(-5);
      }
    }, 800);
  }

  spike = () => {
    this.visitors += 100;
    this.alerts = [...this.alerts, 'traffic spike'].slice(-5);
  };

  willDestroy() {
    window.clearInterval(this.#timer);
    super.willDestroy();
  }
}
