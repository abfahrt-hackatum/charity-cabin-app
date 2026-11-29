import { curves } from '@kit.ArkUI';
import { image } from '@kit.ImageKit';
import { Box, RoomLayer } from '../models/Donor';
import { BED_LAUNCH, FLOOR_HOME, FURNITURE_Z, MOCHI_BED_Z, Outline, Point, SpriteOutline,
  bedFoot, bottomRows, floorZIndex, footOf, free, hops, mochiBox, nearestFree, onMochi,
  randomFloorPoint, walkable } from '../models/MochiGeometry';
import { ApiClient } from '../services/ApiClient';

const FLIGHT_CURVE = curves.cubicBezierCurve(0.3, 0.1, 0.5, 1);
const RISE_CURVE = curves.cubicBezierCurve(0.2, 0.6, 0.4, 1);
const FALL_CURVE = curves.cubicBezierCurve(0.6, 0, 0.8, 0.4);
const WIGGLE_CURVE = curves.cubicBezierCurve(0.42, 0, 0.58, 1);
const EASE_OUT = curves.cubicBezierCurve(0, 0, 0.58, 1);
const DANCE_STOPS: number[] = [0.18, 0.34, 0.5, 0.67, 0.85, 1];

function blend(from: number, to: number, fraction: number): number {
  return from + (to - from) * fraction;
}

function liftAt(fraction: number, height: number): number {
  if (fraction <= 0.5) {
    return -height * RISE_CURVE.interpolate(fraction * 2);
  }
  return -height * (1 - FALL_CURVE.interpolate((fraction - 0.5) * 2));
}

function randomDelay(min: number, max: number): number {
  return min + Math.random() * (max - min);
}

function wait(ms: number): Promise<void> {
  return new Promise<void>((resolve: () => void) => { setTimeout(resolve, ms); });
}

@ObservedV2
export class MochiMotion {
  @Trace private at: Point = FLOOR_HOME;
  @Trace private onBed: boolean | null = null;
  @Trace private bed?: Point;
  @Trace private outlines: Outline[] = [];
  @Trace private flightZ?: number;
  @Trace busy: boolean = false;
  @Trace face: number = 1;
  @Trace blinking: boolean = false;
  @Trace happy: boolean = false;
  @Trace asleep: boolean = false;
  @Trace reduced: boolean = false;
  @Trace shiftX: number = 0;
  @Trace shiftY: number = 0;
  @Trace lift: number = 0;
  @Trace wiggle: number = 0;
  @Trace bodyX: number = 1;
  @Trace bodyY: number = 1;
  @Trace breathX: number = 1;
  @Trace breathY: number = 1;

  private context?: UIContext;
  private layers: RoomLayer[] = [];
  private launch: Point = BED_LAUNCH;
  private readonly pixels: Map<string, SpriteOutline> = new Map<string, SpriteOutline>();
  private readonly requested: Set<string> = new Set<string>();
  private visible: boolean = false;
  private sleepy: boolean = false;
  private bedArriving: boolean = false;
  private bedPending: boolean = false;
  private dancePending: boolean = false;
  private hopFrom?: Box;
  private hopTarget?: Box;
  private generation: number = 0;
  private idleGeneration: number = 0;
  private queue: Promise<void> = Promise.resolve();

  attach(context: UIContext): void {
    this.context = context;
  }

  setLayers(api: ApiClient, layers: RoomLayer[]): void {
    if (layers === this.layers) {
      return;
    }
    this.layers = layers;
    this.bed = bedFoot(layers);
    this.updateOutlines();
    for (const layer of layers) {
      if (layer.z >= FURNITURE_Z && !this.requested.has(layer.url)) {
        this.requested.add(layer.url);
        void this.loadOutline(api, layer.url);
      }
    }
  }

  private async loadOutline(api: ApiClient, url: string): Promise<void> {
    try {
      const source = image.createImageSource(await api.mediaBytes(url));
      try {
        const map = await source.createPixelMap({ desiredPixelFormat: image.PixelMapFormat.RGBA_8888 });
        try {
          const size = (await map.getImageInfo()).size;
          const stride = map.getBytesNumberPerRow();
          const data = new ArrayBuffer(Math.max(map.getPixelBytesNumber(), stride * size.height));
          await map.readPixelsToBuffer(data);
          this.pixels.set(url, { nw: size.width, nh: size.height,
            bottom: bottomRows(new Uint8Array(data), size.width, size.height, stride) });
          this.updateOutlines();
        } finally {
          await map.release();
        }
      } finally {
        await source.release();
      }
    } catch (_) {
      // The box stays a collision boundary if its artwork cannot be decoded.
    }
  }

  private updateOutlines(): void {
    this.outlines = this.layers.filter((layer: RoomLayer) => layer.z >= FURNITURE_Z).map((layer: RoomLayer) => {
      const outline: Outline = { box: layer.box, z: layer.z, pixels: this.pixels.get(layer.url) };
      return outline;
    });
    this.launch = this.bed ? (nearestFree(this.bed, this.outlines) ?? BED_LAUNCH) : BED_LAUNCH;
  }

  setConditions(visible: boolean, reduced: boolean, sleepy: boolean, bedArriving: boolean): void {
    const restart = this.visible !== visible || this.reduced !== reduced;
    const newBed = bedArriving && (!this.bedArriving || restart);
    this.visible = visible;
    this.reduced = reduced;
    this.sleepy = sleepy;
    this.bedArriving = bedArriving;
    if (restart) {
      this.reset();
    }
    if (reduced) {
      this.asleep = sleepy;
    } else if (newBed) {
      this.bedPending = true;
      if (!this.busy) {
        this.onBed = false;
        this.at = this.launch;
      }
    }
    if (restart && visible && !reduced) {
      this.restartBreathing();
      void this.wander(this.generation);
      void this.blink(this.generation);
    }
  }

  private reset(): void {
    this.generation++;
    this.idleGeneration++;
    this.queue = Promise.resolve();
    this.at = FLOOR_HOME;
    this.onBed = null;
    this.flightZ = undefined;
    this.hopFrom = undefined;
    this.hopTarget = undefined;
    this.bedPending = false;
    this.dancePending = false;
    this.busy = false;
    this.face = 1;
    this.happy = false;
    this.blinking = false;
    this.asleep = this.reduced && this.sleepy;
    this.setBody(1, 1);
    this.breathX = 1;
    this.breathY = 1;
    this.shiftX = 0;
    this.shiftY = 0;
    this.lift = 0;
    this.wiggle = 0;
  }

  private sitting(): boolean {
    return (this.onBed ?? (!this.bedArriving || this.reduced)) && this.bed !== undefined;
  }

  box(): Box {
    return mochiBox(this.sitting() ? (this.bed ?? FLOOR_HOME)
      : (this.onBed === null && this.bedArriving ? this.launch : this.at));
  }

  layerOrder(): number {
    return this.flightZ ?? (this.sitting() ? 2 * MOCHI_BED_Z : floorZIndex(this.outlines, this.box()));
  }

  private alive(generation: number): boolean {
    return this.visible && generation === this.generation;
  }

  private canMove(generation: number): boolean {
    return this.alive(generation) && !this.reduced;
  }

  private async nap(ms: number, generation: number): Promise<void> {
    const until = Date.now() + ms;
    while (this.canMove(generation) && Date.now() < until && !this.bedPending && this.sleepy === this.asleep) {
      await wait(Math.min(100, until - Date.now()));
    }
  }

  private exclusive(action: () => Promise<void>, generation: number): Promise<void> {
    const run = this.queue.then(async () => {
      if (this.alive(generation)) {
        await action();
      }
    });
    this.queue = run.catch(() => {});
    return this.queue;
  }

  private animate(duration: number, curve: Curve | curves.ICurve, event: () => void): Promise<void> {
    const context = this.context;
    return new Promise<void>((resolve: () => void) => {
      if (context) {
        context.animateTo({ duration: duration, curve: curve, onFinish: resolve }, event);
      } else {
        resolve();
      }
    });
  }

  private keyframes(keyframes: KeyframeState[], iterations: number = 1): Promise<void> {
    const context = this.context;
    return new Promise<void>((resolve: () => void) => {
      if (context) {
        context.keyframeAnimateTo({ iterations: iterations, onFinish: resolve }, keyframes);
      } else {
        resolve();
      }
    });
  }

  private setBody(x: number, y: number): void {
    this.bodyX = x;
    this.bodyY = y;
  }

  private bodyFrame(duration: number, x: number, y: number, curve: Curve, generation: number): KeyframeState {
    return { duration: duration, curve: curve, event: () => {
      if (this.canMove(generation)) {
        this.setBody(x, y);
      }
    } };
  }

  private danceFrames(bounces: number, generation: number): KeyframeState[] {
    const frames: KeyframeState[] = [];
    const stops: number[] = [0, 0.18, 0.5, 0.85, 1];
    const xs: number[] = [1.18, 0.86, 1, 0.94, 1.18];
    const ys: number[] = [0.82, 1.16, 1, 1.07, 0.82];
    const wiggle: number[] = [0, -7, 0, 7, 0];
    let elapsed = 0;
    for (let beat = 0; beat < bounces; beat++) {
      for (const fraction of DANCE_STOPS) {
        const end = Math.round((beat + fraction) * 300);
        const duration = end - elapsed;
        elapsed = end;
        const step = fraction <= 0.18 ? 0 : (fraction <= 0.5 ? 1 : (fraction <= 0.85 ? 2 : 3));
        const progress = (fraction - stops[step]) / (stops[step + 1] - stops[step]);
        const sx = blend(xs[step], xs[step + 1], progress);
        const sy = blend(ys[step], ys[step + 1], progress);
        const motion = (beat % 2 + fraction) * 2;
        const segment = Math.min(3, Math.floor(motion));
        const angle = blend(wiggle[segment], wiggle[segment + 1], WIGGLE_CURVE.interpolate(motion - segment));
        const lift = liftAt(fraction, 48);
        frames.push({ duration: duration, curve: Curve.Linear, event: () => {
          if (this.canMove(generation)) {
            this.lift = lift;
            this.wiggle = angle;
            this.setBody(sx, sy);
          }
        } });
      }
    }
    return frames;
  }

  private settle(ms: number, generation: number): Promise<void> {
    const first = Math.round(ms * 0.45);
    const second = Math.round(ms * 0.75);
    return this.keyframes([
      this.bodyFrame(first, 0.95, 1.05, Curve.EaseOut, generation),
      this.bodyFrame(second - first, 1.02, 0.98, Curve.EaseOut, generation),
      this.bodyFrame(ms - second, 1, 1, Curve.EaseOut, generation)
    ]);
  }

  private setBusy(busy: boolean): void {
    this.busy = busy;
    this.restartBreathing();
  }

  private setAsleep(asleep: boolean): void {
    this.asleep = asleep;
    this.restartBreathing();
  }

  private restartBreathing(): void {
    const id = ++this.idleGeneration;
    this.breathX = 1;
    this.breathY = 1;
    if (this.visible && !this.reduced && !this.busy) {
      void this.breathe(id);
    }
  }

  private async breathe(id: number): Promise<void> {
    await wait(20);
    while (id === this.idleGeneration) {
      const half = this.asleep ? 1900 : 1400;
      await this.keyframes([
        { duration: half, curve: Curve.EaseInOut, event: () => {
          if (id === this.idleGeneration) {
            this.breathX = this.asleep ? 1.06 : 1.04;
            this.breathY = this.asleep ? 0.93 : 0.96;
          }
        } },
        { duration: half, curve: Curve.EaseInOut, event: () => {
          if (id === this.idleGeneration) {
            this.breathX = 1;
            this.breathY = 1;
          }
        } }
      ]);
    }
  }

  private hop(point: Point, bed: boolean, size: number, generation: number): Promise<void> {
    return this.exclusive(() => this.hopNow(point, bed, size, generation), generation);
  }

  private async hopNow(point: Point, toBed: boolean, size: number, generation: number): Promise<void> {
    const from = this.box();
    const startZ = this.layerOrder();
    const target = toBed && this.bed ? this.bed : point;
    const start = footOf(from);
    if (Math.abs(target.x - start.x) > 4) {
      this.face = target.x > start.x ? -1 : 1;
    }
    this.hopFrom = from;
    this.setBusy(true);
    const context = this.context;
    if (!context) {
      this.setBusy(false);
      return;
    }
    const anticipation = Math.round(110 + 60 * size);
    const flight = Math.round(300 + 380 * size);
    const landing = Math.round(260 + 120 * size);
    const total = anticipation + flight + landing;
    const dx = target.x - start.x;
    const dy = target.y - start.y;
    const lift = Math.abs(dy) / 2 + (22 + 70 * size) * (dy < -40 ? 0.35 : 1);
    const endZ = toBed ? 2 * MOCHI_BED_Z : floorZIndex(this.outlines, mochiBox(target));
    const squashX = 1.1 + 0.08 * size;
    const squashY = 0.88 - 0.06 * size;

    // Keep the visual anchor at take-off throughout flight. The display clock
    // drives all transforms from the same timestamp, even across dropped frames.
    this.flightZ = Math.max(startZ, endZ);
    this.hopTarget = mochiBox(target);
    const clock = context.createAnimator({ duration: total, easing: 'linear', delay: 0,
      fill: 'forwards', direction: 'normal', iterations: 1, begin: 0, end: 1 });
    await new Promise<void>((resolve: () => void) => {
      clock.oncancel = resolve;
      clock.onfinish = resolve;
      clock.onframe = (progress: number) => {
        if (!this.canMove(generation)) {
          clock.cancel();
          return;
        }
        const elapsed = progress * total;
        if (elapsed < anticipation) {
          const t = EASE_OUT.interpolate(elapsed / anticipation);
          this.setBody(blend(1, squashX, t), blend(1, squashY, t));
          return;
        }
        const t = Math.min(1, (elapsed - anticipation) / flight);
        const travel = FLIGHT_CURVE.interpolate(t);
        this.shiftX = dx * travel;
        this.shiftY = dy * travel;
        this.lift = liftAt(t, lift);
        if (t < 1) {
          if (t < 0.45) {
            this.setBody(blend(0.86, 1, t / 0.45), blend(1.16, 1, t / 0.45));
          } else {
            this.setBody(blend(1, 0.94, (t - 0.45) / 0.55), blend(1, 1.07, (t - 0.45) / 0.55));
          }
          return;
        }
        this.flightZ = endZ;
        const settle = EASE_OUT.interpolate((elapsed - anticipation - flight) / landing);
        if (settle < 0.45) {
          this.setBody(blend(1.16 + 0.06 * size, 0.95, settle / 0.45),
            blend(0.84 - 0.04 * size, 1.05, settle / 0.45));
        } else if (settle < 0.75) {
          this.setBody(blend(0.95, 1.02, (settle - 0.45) / 0.3), blend(1.05, 0.98, (settle - 0.45) / 0.3));
        } else {
          this.setBody(blend(1.02, 1, (settle - 0.75) / 0.25), blend(0.98, 1, (settle - 0.75) / 0.25));
        }
      };
      clock.play();
    });
    if (this.canMove(generation)) {
      this.at = point;
      this.onBed = toBed;
      this.shiftX = 0;
      this.shiftY = 0;
      this.lift = 0;
      this.flightZ = undefined;
      this.hopFrom = undefined;
      this.hopTarget = undefined;
      this.setBody(1, 1);
      this.setBusy(false);
    }
  }

  tapAt(x: number, y: number): boolean {
    const box = this.hopTarget ?? this.box();
    const start = this.hopFrom;
    if (start) {
      const middle: Box = { x: (start.x + box.x) / 2, y: (start.y + box.y) / 2, w: box.w, h: box.h };
      if (onMochi(start, x, y) || onMochi(middle, x, y)) {
        this.tap();
        return true;
      }
    }
    if (onMochi(box, x, y)) {
      this.tap();
      return true;
    }
    return false;
  }

  private tap(): void {
    if (!this.visible || this.happy || this.dancePending) {
      return;
    }
    this.dancePending = true;
    const generation = this.generation;
    void this.exclusive(() => this.dance(generation), generation);
  }

  private async dance(generation: number): Promise<void> {
    this.dancePending = false;
    this.happy = true;
    if (this.reduced) {
      await wait(1400);
      if (this.alive(generation)) {
        this.happy = false;
      }
      return;
    }
    this.setBusy(true);
    await this.animate(120, Curve.EaseOut, () => this.setBody(1.18, 0.82));
    if (!this.canMove(generation)) {
      return;
    }
    await this.keyframes(this.danceFrames(2, generation), 3);
    if (!this.canMove(generation)) {
      return;
    }
    await this.keyframes(this.danceFrames(1, generation));
    if (!this.canMove(generation)) {
      return;
    }
    await this.settle(320, generation);
    if (!this.canMove(generation)) {
      return;
    }
    this.setBusy(false);
    await wait(250);
    if (this.canMove(generation)) {
      this.happy = false;
    }
  }

  private async walk(to: Point, active: () => boolean, generation: number): Promise<void> {
    if (Math.hypot(to.x - this.at.x, to.y - this.at.y) < 4) {
      return;
    }
    for (const stop of hops(this.at, to)) {
      if (!active()) {
        return;
      }
      await this.hop(stop, false, 0, generation);
      await wait(randomDelay(40, 220));
    }
  }

  private wake(generation: number): Promise<void> {
    return this.exclusive(async () => {
      this.setBusy(true);
      this.setAsleep(false);
      await this.keyframes([
        this.bodyFrame(224, 0.88, 1.15, Curve.EaseInOut, generation),
        this.bodyFrame(196, 1.05, 0.96, Curve.EaseInOut, generation),
        this.bodyFrame(140, 1, 1, Curve.EaseInOut, generation)
      ]);
      if (this.canMove(generation)) {
        this.setBusy(false);
      }
    }, generation);
  }

  private async blink(generation: number): Promise<void> {
    while (this.canMove(generation)) {
      await wait(randomDelay(1800, 5000));
      for (let count = Math.random() < 0.25 ? 2 : 1; count > 0 && this.canMove(generation); count--) {
        this.blinking = true;
        await wait(130);
        if (!this.canMove(generation)) {
          return;
        }
        this.blinking = false;
        if (count > 1) {
          await wait(160);
        }
      }
    }
  }

  private async goToSleep(generation: number): Promise<void> {
    const bedtime = (): boolean => this.canMove(generation) && this.sleepy;
    if (this.bed && !this.sitting()) {
      if (!free(this.at, this.outlines)) {
        const clear = nearestFree(this.at, this.outlines);
        if (clear) {
          await this.walk(clear, bedtime, generation);
        }
      }
      await this.walk(this.launch, bedtime, generation);
      if (bedtime() && this.bed) {
        await this.hop(this.launch, true, 1, generation);
      }
    }
    if (bedtime()) {
      this.setAsleep(true);
    }
  }

  private async wander(generation: number): Promise<void> {
    const active = (): boolean => this.canMove(generation);
    await this.nap(randomDelay(800, 1800), generation);
    while (active()) {
      if (this.bedArriving) {
        await wait(100);
        continue;
      }
      if (this.sleepy && !this.bedPending) {
        if (!this.asleep) {
          await this.goToSleep(generation);
        }
        await wait(150);
        continue;
      }
      if (this.asleep) {
        await this.wake(generation);
        await this.nap(randomDelay(600, 1400), generation);
        continue;
      }
      if (this.bedPending) {
        this.bedPending = false;
        await wait(1100);
        if (active() && this.bed && !this.sitting()) {
          await this.walk(this.launch, active, generation);
          if (active() && this.bed) {
            await this.hop(this.launch, true, 1, generation);
          }
        }
      } else if (this.sitting()) {
        if (Math.random() < 0.6) {
          await this.hop(this.launch, false, 0.7, generation);
        }
      } else if (!free(this.at, this.outlines)) {
        const clear = nearestFree(this.at, this.outlines);
        if (clear) {
          await this.walk(clear, active, generation);
        }
      } else if (this.bed && Math.random() < 0.5 && walkable(this.at, this.launch, this.outlines)) {
        await this.walk(this.launch, active, generation);
        await wait(randomDelay(300, 700));
        if (active() && this.bed) {
          await this.hop(this.launch, true, 1, generation);
        }
      } else {
        await this.walk(randomFloorPoint(this.at, this.outlines), () => active() && !this.sleepy, generation);
      }
      await this.nap(this.sitting() ? randomDelay(2000, 4500) : randomDelay(700, 2200), generation);
    }
  }
}
