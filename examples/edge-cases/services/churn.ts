import Service from '@ember/service';
import { tracked } from '@glimmer/tracking';
import { ChurnCellA, ChurnCellB } from '../../shared/octane/churn-cell.tsrx';

export interface Slot {
  on: boolean;
  component: unknown;
}

export default class ChurnService extends Service {
  @tracked running = false;
  @tracked tick = 0;
  @tracked ops = 0;
  @tracked slots: Slot[] = Array.from({ length: 8 }, () => ({
    on: true,
    component: ChurnCellA,
  }));

  #timer?: number;

  start = () => {
    if (this.running) return;
    this.running = true;
    this.#timer = window.setInterval(() => this.step(), 60);
  };

  stop = () => {
    this.running = false;
    window.clearInterval(this.#timer);
    this.#timer = undefined;
  };

  step() {
    this.tick++;
    const i = Math.floor(Math.random() * this.slots.length);
    const slot = this.slots[i]!;
    // either toggle mountedness (Ember {{if}} destroys/creates the host
    // element) or swap the component type (Octane remounts the subtree on
    // a different component type per Root.render's contract)
    const next =
      Math.random() < 0.4
        ? { ...slot, on: !slot.on }
        : {
            ...slot,
            component: slot.component === ChurnCellA ? ChurnCellB : ChurnCellA,
          };
    this.slots = this.slots.map((s, j) => (j === i ? next : s));
    this.ops++;
  }

  willDestroy() {
    this.stop();
    super.willDestroy();
  }
}
