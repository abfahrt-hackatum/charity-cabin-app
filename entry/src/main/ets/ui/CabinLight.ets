import { common } from '@kit.AbilityKit';
import { image } from '@kit.ImageKit';
import { RoomLayer } from '../models/Donor';
import { ApiClient } from '../services/ApiClient';

const CANVAS_W: number = 1798;
const CANVAS_H: number = 1876;
const SCALE: number = 0.25;
const MAP_W: number = Math.round(CANVAS_W * SCALE);
const MAP_H: number = Math.round(CANVAS_H * SCALE);
const FLOOR_Z: number = 10000;
const NIGHT: string = 'rgb(66, 70, 128)';
const WARM_R: number = 190;
const WARM_G: number = 150;
const WARM_B: number = 62;
const ROOM_CENTRE_X: number = 918;
const ROOM_CENTRE_Y: number = 1300;
const FRAME_MS: number = 33;

interface LightSpec {
  radius: number;
  levels: number[][];
}

interface LightPoint {
  id: string;
  x: number;
  y: number;
  radius: number;
  amount: number;
}

interface LightMapEntry {
  x: number;
  y: number;
  amount: number;
  bitmap: ImageBitmap;
}

interface Stop {
  at: number;
  alpha: number;
}

function lightSpec(id: string): LightSpec | undefined {
  switch (id) {
    case 'fireplace':
      return { radius: 520, levels: [[213, 330], [233, 613], [258, 628]] };
    case 'bedside-lamp':
      return { radius: 330, levels: [[58, 42]] };
    case 'candle':
      return { radius: 200, levels: [[37, 16]] };
    case 'desk-lamp':
      return { radius: 300, levels: [[88, 56]] };
    default:
      return undefined;
  }
}

function lightsOf(layers: RoomLayer[]): LightPoint[] {
  const out: LightPoint[] = [];
  for (const layer of layers) {
    const spec = lightSpec(layer.id);
    if (!spec) {
      continue;
    }
    const level = layer.upgrade?.level ?? 1;
    const index = Math.min(Math.max(level, 1), spec.levels.length) - 1;
    const offset = spec.levels[index];
    out.push({
      id: layer.id,
      x: layer.box.x + offset[0],
      y: layer.box.y + offset[1],
      radius: spec.radius,
      amount: layer.id === 'fireplace' ? 1 : (layer.id === 'candle' ? 0.6 : 0)
    });
  }
  return out;
}

@ComponentV2
export struct CabinLight {
  @Require @Param api: ApiClient;
  @Require @Param layers: RoomLayer[];
  @Param active: boolean = false;
  @Param reduced: boolean = false;

  private canvas: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private roomMask?: image.PixelMap;
  private spriteCache: Map<string, image.PixelMap> = new Map<string, image.PixelMap>();
  private sprites: Map<string, image.PixelMap> = new Map<string, image.PixelMap>();
  private lightMaps: LightMapEntry[] = [];
  private lights: LightPoint[] = [];
  private timer: number = -1;
  private started: number = 0;
  private generation: number = 0;
  private ready: boolean = false;
  private preparedKey: string = '';

  aboutToAppear(): void {
    if (this.active) {
      void this.prepare();
    }
  }

  aboutToDisappear(): void {
    this.stopLoop();
    this.generation++;
  }

  @Monitor('layers')
  layersChanged(): void {
    if (this.active) {
      void this.prepare();
    } else {
      this.preparedKey = '';
    }
  }

  @Monitor('active')
  activeChanged(): void {
    if (this.active) {
      if (this.ready) {
        this.startLoop();
      } else {
        void this.prepare();
      }
    } else {
      this.stopLoop();
    }
  }

  @Monitor('reduced')
  reducedChanged(): void {
    if (this.active) {
      this.startLoop();
    }
  }

  private layersKey(): string {
    const parts: string[] = [];
    for (const layer of this.layers) {
      parts.push(layer.id + ':' + layer.url + ':' + layer.box.x + ',' + layer.box.y + ',' +
        layer.box.w + ',' + layer.box.h + ':' + (layer.upgrade?.level ?? 1) + ':' + layer.z);
    }
    return parts.join('|');
  }

  private async prepare(): Promise<void> {
    const generation = ++this.generation;
    const key = this.layersKey();
    if (key === this.preparedKey && this.ready) {
      this.startLoop();
      return;
    }
    this.preparedKey = key;
    this.ready = false;
    if (!this.roomMask) {
      this.roomMask = await this.loadMask();
      if (generation !== this.generation) {
        return;
      }
    }
    const sprites: Map<string, image.PixelMap> = new Map<string, image.PixelMap>();
    for (const layer of this.layers) {
      if (layer.z < FLOOR_Z) {
        continue;
      }
      let sprite = this.spriteCache.get(layer.url);
      if (!sprite) {
        const loaded = await this.loadSprite(layer.url);
        if (generation !== this.generation) {
          return;
        }
        if (!loaded) {
          continue;
        }
        this.spriteCache.set(layer.url, loaded);
        sprite = loaded;
      }
      sprites.set(layer.id, sprite);
    }
    this.sprites = sprites;
    this.lights = lightsOf(this.layers);
    this.buildMaps();
    this.ready = true;
    if (this.active) {
      this.startLoop();
    }
  }

  private async loadMask(): Promise<image.PixelMap | undefined> {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const content = await context.resourceManager.getRawFileContent('room.webp');
      const source = image.createImageSource(content.buffer as ArrayBuffer);
      const pixelMap = await source.createPixelMap({ desiredSize: { width: MAP_W, height: MAP_H } });
      source.release();
      return pixelMap;
    } catch (_) {
      return undefined;
    }
  }

  private async loadSprite(url: string): Promise<image.PixelMap | undefined> {
    try {
      const buffer = await this.api.mediaBytes(url);
      const source = image.createImageSource(buffer);
      const pixelMap = await source.createPixelMap({ desiredSize: { width: 256, height: 256 } });
      source.release();
      return pixelMap;
    } catch (_) {
      return undefined;
    }
  }

  private glow(context: OffscreenCanvasRenderingContext2D, x: number, y: number, radius: number,
    stops: Stop[]): void {
    const gradient = context.createRadialGradient(x, y, 0, x, y, radius);
    for (const stop of stops) {
      gradient.addColorStop(stop.at, 'rgba(' + WARM_R + ', ' + WARM_G + ', ' + WARM_B + ', ' + stop.alpha + ')');
    }
    context.fillStyle = gradient;
    context.fillRect(x - radius, y - radius, radius * 2, radius * 2);
  }

  private buildMaps(): void {
    const maps: LightMapEntry[] = [];
    for (const light of this.lights) {
      const canvas = new OffscreenCanvas(MAP_W, MAP_H);
      const context = canvas.getContext('2d');
      context.setTransform(SCALE, 0, 0, SCALE, 0, 0);
      this.glow(context, light.x, light.y, light.radius * 1.45, [
        { at: 0, alpha: 0.4 }, { at: 0.5, alpha: 0.16 }, { at: 1, alpha: 0 }
      ]);
      const floorX = light.x + (ROOM_CENTRE_X - light.x) * 0.15;
      const floorY = light.y + light.radius * 0.32;
      context.save();
      context.translate(floorX, floorY);
      context.scale(1, 0.55);
      this.glow(context, 0, 0, light.radius, [
        { at: 0, alpha: 0.85 }, { at: 0.45, alpha: 0.5 }, { at: 1, alpha: 0 }
      ]);
      context.restore();
      this.glow(context, light.x, light.y, light.radius * 0.5, [
        { at: 0, alpha: 1 }, { at: 0.4, alpha: 0.65 }, { at: 1, alpha: 0 }
      ]);

      context.globalCompositeOperation = 'destination-out';
      context.filter = 'blur(3px)';
      for (const layer of this.layers) {
        if (layer.z < FLOOR_Z || layer.id === light.id) {
          continue;
        }
        const sprite = this.sprites.get(layer.id);
        if (!sprite) {
          continue;
        }
        const fx = layer.box.x + layer.box.w / 2;
        const fy = layer.box.y + layer.box.h;
        const dx = fx - floorX;
        const dy = fy - floorY;
        const distance = Math.hypot(dx, dy);
        if (dy <= 0 || distance > light.radius * 1.3) {
          continue;
        }
        context.save();
        context.globalAlpha = 0.9 * (1 - distance / (light.radius * 2));
        context.translate(fx, fy);
        context.rotate(Math.atan2(dy, dx) - Math.PI / 2);
        context.scale(1, -Math.min(0.9, 0.35 + (distance / light.radius) * 0.6));
        context.drawImage(sprite, -layer.box.w / 2, -layer.box.h, layer.box.w, layer.box.h);
        context.restore();
      }
      context.filter = 'none';
      context.globalCompositeOperation = 'source-over';
      maps.push({ x: light.x, y: light.y, amount: light.amount, bitmap: canvas.transferToImageBitmap() });
    }
    this.lightMaps = maps;
  }

  private flicker(amount: number, time: number, index: number): number {
    if (!amount) {
      return 1;
    }
    const s = index * 1.7;
    return 1 + amount * (0.06 * Math.sin(time * 0.0093 + s) +
      0.045 * Math.sin(time * 0.0217 + 2 * s) +
      0.03 * Math.sin(time * 0.0511 + 3 * s));
  }

  private draw(time: number): void {
    const context = this.canvas;
    const width = context.width;
    const height = context.height;
    if (width <= 0 || height <= 0 || !this.ready) {
      return;
    }
    context.setTransform(1, 0, 0, 1, 0, 0);
    context.globalAlpha = 1;
    context.globalCompositeOperation = 'source-over';
    context.filter = 'none';
    context.clearRect(0, 0, width, height);
    if (!this.active) {
      return;
    }
    context.setTransform(width / MAP_W, 0, 0, height / MAP_H, 0, 0);
    context.fillStyle = NIGHT;
    context.fillRect(0, 0, MAP_W, MAP_H);
    context.globalCompositeOperation = 'lighter';
    for (let index = 0; index < this.lightMaps.length; index++) {
      const map = this.lightMaps[index];
      const factor = this.flicker(map.amount, time, index);
      const cx = map.x * SCALE;
      const cy = map.y * SCALE;
      const k = 1 + (factor - 1) * 0.5;
      context.globalAlpha = Math.min(1, factor);
      context.drawImage(map.bitmap, cx - cx * k, cy - cy * k, MAP_W * k, MAP_H * k);
    }
    context.globalAlpha = 1;
    if (this.roomMask) {
      context.globalCompositeOperation = 'destination-in';
      context.drawImage(this.roomMask, 0, 0, MAP_W, MAP_H);
    }
    context.globalCompositeOperation = 'source-over';
    context.setTransform(1, 0, 0, 1, 0, 0);
  }

  private startLoop(): void {
    this.stopLoop();
    if (!this.active || !this.ready) {
      return;
    }
    if (this.reduced || !this.lightMaps.some((map: LightMapEntry) => map.amount > 0)) {
      this.draw(0);
      return;
    }
    this.started = Date.now();
    this.draw(0);
    this.timer = setInterval(() => {
      this.draw(Date.now() - this.started);
    }, FRAME_MS);
  }

  private stopLoop(): void {
    if (this.timer !== -1) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  build() {
    Canvas(this.canvas)
      .width('100%').height('100%')
      .blendMode(BlendMode.MULTIPLY, BlendApplyType.OFFSCREEN)

      .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      .onReady(() => {
        if (this.active) {
          if (this.ready) {
            this.startLoop();
          } else {
            void this.prepare();
          }
        }
      })
      .onAreaChange(() => {
        if (this.active) {
          this.startLoop();
        }
      })
  }
}
