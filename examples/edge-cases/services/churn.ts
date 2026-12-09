import Service from '@ember/service';
import { tracked } from '@glimmer/tracking';

export interface Slot {
  on: boolean;
  variant: 'a' | 'b';
}

export default class ChurnService extends Service {
  @tracked running = false;
  @tracked tick = 0;
  @tracked ops = 0;
  @tracked slots: Slot[] = Array.from({ length: 8 }, () => ({
    on: true,
    variant: 'a' as const,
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
    // flip on/off or swap the component variant — both force boundary churn
    const next =
      Math.random() < 0.4
        ? { ...slot, on: !slot.on }
        : {
            ...slot,
            variant: slot.variant === 'a' ? ('b' as const) : ('a' as const),
          };
    this.slots = this.slots.map((s, j) => (j === i ? next : s));
    this.ops++;
  }

  willDestroy() {
    this.stop();
    super.willDestroy();
  }
}
