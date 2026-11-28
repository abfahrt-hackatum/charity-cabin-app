import { RoomLayer } from '../models/Donor';

interface Glow {
  x: number;
  y: number;
  radius: number;
}

// Light positions use the same 1798 × 1876 coordinates as the cabin artwork.
function glowFor(layer: RoomLayer): Glow | undefined {
  switch (layer.id) {
    case 'fireplace': {
      const level = layer.upgrade?.level ?? 1;
      if (level >= 3) {
        return { x: 258, y: 628, radius: 520 };
      }
      return level === 2 ? { x: 233, y: 613, radius: 520 } : { x: 213, y: 330, radius: 520 };
    }
    case 'bedside-lamp':
      return { x: 58, y: 42, radius: 330 };
    case 'candle':
      return { x: 37, y: 16, radius: 200 };
    case 'desk-lamp':
      return { x: 88, y: 56, radius: 300 };
    default:
      return undefined;
  }
}

@ComponentV2
export struct CabinLight {
  @Require @Param layers: RoomLayer[];
  private canvas: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  @Monitor('layers')
  redraw(): void {
    const width = this.canvas.width;
    const height = this.canvas.height;
    if (width <= 0 || height <= 0) {
      return;
    }
    this.canvas.clearRect(0, 0, width, height);
    this.canvas.globalCompositeOperation = 'source-over';
    this.canvas.fillStyle = 'rgba(27, 31, 78, 0.68)';
    this.canvas.fillRect(0, 0, width, height);

    for (const layer of this.layers) {
      const glow = glowFor(layer);
      if (!glow) {
        continue;
      }
      const x = (layer.box.x + glow.x) * width / 1798;
      const y = (layer.box.y + glow.y) * height / 1876;
      const radius = glow.radius * width / 1798;
      const clear = this.canvas.createRadialGradient(x, y, 0, x, y, radius);
      clear.addColorStop(0, 'rgba(255, 255, 255, 0.99)');
      clear.addColorStop(0.35, 'rgba(255, 255, 255, 0.75)');
      clear.addColorStop(1, 'rgba(255, 255, 255, 0)');
      this.canvas.globalCompositeOperation = 'destination-out';
      this.canvas.fillStyle = clear;
      this.canvas.fillRect(x - radius, y - radius, radius * 2, radius * 2);
    }
    this.canvas.globalCompositeOperation = 'source-over';
  }

  build() {
    Canvas(this.canvas).width('100%').height('100%')
      .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      .onReady(() => this.redraw()).onAreaChange(() => this.redraw())
  }
}
