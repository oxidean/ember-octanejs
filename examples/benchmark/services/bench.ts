import Service from '@ember/service';
import { tracked } from '@glimmer/tracking';

export default class BenchService extends Service {
  @tracked ids: number[] = [];
  @tracked tick = 0;
  @tracked lastResult = 'no runs yet';

  mount = (n: number) => {
    const t0 = performance.now();
    this.ids = Array.from({ length: n }, (_, i) => i);
    requestAnimationFrame(() => {
      requestAnimationFrame(() => {
        const ms = performance.now() - t0;
        this.lastResult = `mounted ${n} islands in ${ms.toFixed(1)}ms`;
      });
    });
  };

  pushProps = (rounds: number) => {
    const t0 = performance.now();
    let round = 0;
    const step = () => {
      this.tick++;
      if (++round < rounds) {
        requestAnimationFrame(step);
      } else {
        const ms = performance.now() - t0;
        this.lastResult = `pushed ${rounds} prop updates to ${this.ids.length} islands in ${ms.toFixed(1)}ms`;
      }
    };
    requestAnimationFrame(step);
  };

  clear = () => {
    this.ids = [];
    this.tick = 0;
  };
}
