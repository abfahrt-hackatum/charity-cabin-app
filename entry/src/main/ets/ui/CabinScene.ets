import { accessibility } from '@kit.AccessibilityKit';
import { image } from '@kit.ImageKit';
import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { Box, RoomLayer, VinylArt } from '../models/Donor';
import { FLOOR_HOME, MOCHI_ART, MOCHI_HEIGHT, MOCHI_WIDTH, MOCHI_BED_Z, MOCHI_FLOOR_Z, bedFoot, mochiBox } from '../models/MochiGeometry';
import { MochiMotion } from '../viewmodels/MochiMotion';
import { Mochi, MochiSleepGlyph } from './Mochi';
import { ApiClient } from '../services/ApiClient';
import { Theme } from './Theme';
import { CabinLight } from './CabinLight';
import { Glimmer } from './Controls';

const HIT_MASK: number = 96;

export const CABIN_WIDTH: number = 1798;
export const CABIN_HEIGHT: number = 1876;
const MAX_ZOOM: number = 2.6;
const SPARKS: number[] = [0, 1, 2, 3, 4, 5, 6, 7];

export interface CabinAnimation {
  id: string;
  kind: 'place' | 'upgrade' | 'focus';
  previous?: RoomLayer;
  level?: number;
}

export function cabinLayers(layers: RoomLayer[], preview?: RoomLayer): RoomLayer[] {
  const result = [...layers];
  if (preview) {
    result.push(preview);
  }
  const bed = bedFoot(layers);
  result.push({ id: 'mochi', name: 'Mochi', url: MOCHI_ART,
    z: bed ? MOCHI_BED_Z : MOCHI_FLOOR_Z, box: mochiBox(bed ?? FLOOR_HOME) });
  return result.sort((a: RoomLayer, b: RoomLayer) => a.z - b.z);
}

export function xPercent(px: number): string {
  return (px * 100 / CABIN_WIDTH) + '%';
}

export function yPercent(px: number): string {
  return (px * 100 / CABIN_HEIGHT) + '%';
}

@ComponentV2
export struct CabinScene {
  @Require @Param api: ApiClient;
  @Require @Param layers: RoomLayer[];
  @Param preview: RoomLayer | undefined = undefined;
  @Param selected: string = '';
  @Param sceneAnimation: CabinAnimation | undefined = undefined;
  @Param spendable: number = 0;
  @Param interactive: boolean = false;
  @Param roomVisible: boolean = true;
  @Param fullscreen: boolean = false;
  @Param initialZoom: number = 1;
  @Param showUpgradeBadges: boolean = false;
  @Event onSelect: (id: string) => void = (_: string) => {};
  @Event onMediaLoad: (id: string) => void = (_: string) => {};
  @Event onMediaError: (id: string) => void = (_: string) => {};
  @Local private zoom: number = 1;
  @Local private viewportWidth: number = 0;
  @Local private viewportHeight: number = 0;
  @Local private moveX: number = 0;
  @Local private moveY: number = 0;
  @Local private mochi: MochiMotion = new MochiMotion();
  @Local private bedArriving: boolean = false;
  @Local private reduceMotion: boolean = false;
  @Local private night: boolean = false;
  @Local private activeAnimation?: CabinAnimation;
  @Local private itemOpacity: number = 1;
  @Local private itemScaleX: number = 1;
  @Local private itemScaleY: number = 1;
  @Local private lift: number = 0;
  @Local private previousOpacity: number = 0;
  @Local private previousScale: number = 1;
  @Local private burstOpacity: number = 0;
  @Local private burstTravel: number = 0;
  @Local private haloOpacity: number = 0;
  @Local private outlineAlpha: number = 1;
  private playedAnimation?: CabinAnimation;
  private loadedSprites: Set<string> = new Set<string>();
  private hitMasks: Map<string, Uint8Array> = new Map<string, Uint8Array>();
  private maskGeneration: number = 0;
  private animationTimer: number = -1;
  private roomPreferences?: preferences.Preferences;
  private suppressNextClick: boolean = false;
  private motionListenerRegistered: boolean = false;
  private startZoom: number = 1;
  private startX: number = 0;
  private startY: number = 0;

  private onAnimationReductionChanged = (enabled: boolean): void => {
    this.reduceMotion = enabled;
    if (enabled) {
      this.finishAnimation();
    }
  }

  aboutToAppear(): void {
    this.zoom = this.initialZoom;
    this.mochi.attach(this.getUIContext());
    if (this.interactive) {
      void this.loadHitMasks();
    }
    if (!this.interactive) {
      setTimeout(() => {
        this.outlineAlpha = 0.45;
      }, 200);
      return;
    }
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      this.roomPreferences = preferences.getPreferencesSync(context, { name: 'charity_cabin_room' });
      this.night = this.roomPreferences.getSync('night', false) === true;
    } catch (_) {
      // The switch still works for this visit if Preferences is unavailable.
    }
    try {
      this.reduceMotion = accessibility.isAnimationReduceEnabledSync();
    } catch (_) {
      // API 20 devices do not expose the API 23 animation-reduction query.
      this.reduceMotion = false;
    }
    try {
      accessibility.onAnimationReduceStateChange(this.onAnimationReductionChanged);
      this.motionListenerRegistered = true;
    } catch (_) {
      this.motionListenerRegistered = false;
    }
    this.updateMochi();
  }

  @Monitor('layers', 'roomVisible', 'reduceMotion', 'night', 'bedArriving')
  updateMochi(): void {
    if (this.interactive) {
      this.mochi.setLayers(this.api, this.layers);
      this.mochi.setConditions(this.roomVisible, this.reduceMotion, this.night, this.bedArriving);
      void this.loadHitMasks();
    }
  }

  aboutToDisappear(): void {
    this.maskGeneration++;
    this.finishAnimation();
    this.mochi.setConditions(false, this.reduceMotion, this.night, false);
    if (this.motionListenerRegistered) {
      try {
        accessibility.offAnimationReduceStateChange(this.onAnimationReductionChanged);
      } catch (_) {
        // The cabin is leaving the tree; an unavailable observer cannot block navigation.
      }
      this.motionListenerRegistered = false;
    }
  }

  private async toggleLights(): Promise<void> {
    const next = !this.night;
    this.getUIContext().animateTo({
      duration: this.reduceMotion ? 0 : 700,
      curve: Curve.EaseInOut
    }, () => {
      this.night = next;
    });
    try {
      this.roomPreferences?.putSync('night', next);
      await this.roomPreferences?.flush();
    } catch (_) {
      // Leave the visible state usable even if the device cannot persist it.
    }
  }

  @Builder
  lightSwitch() {
    if (this.night) {
      Circle().width(xPercent(6)).height(yPercent(6)).fill('#F2B544')
        .shadow({ radius: 6, color: '#B3F2B544' })
        .position({ x: xPercent(146), y: yPercent(1004) })
        .zIndex(99995).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
    }
    Button({ type: ButtonType.Normal }) {
      if (this.night) {
        Image($rawfile('light-switch-off.svg')).width('45.2%').height('62.5%')
      } else {
        Image($rawfile('light-switch-on.svg')).width('45.2%').height('62.5%')
      }
    }
    .width(xPercent(84)).height(yPercent(112)).padding(0)
    .backgroundColor(Color.Transparent)
    .position({ x: xPercent(103), y: yPercent(942) })
    .zIndex(99995)
    .id(this.night ? 'cabin-lights-off' : 'cabin-lights-on')
    .accessibilityText(this.night ? 'Turn cabin lights on' : 'Turn cabin lights off')
    .onClick(() => { void this.toggleLights(); })
  }

  private toggleZoom(): void {
    this.zoom = this.zoom >= 1.65 ? 1 : 1.85;
    this.moveX = 0;
    this.moveY = 0;
  }

  private beginPan(): void {
    this.suppressNextClick = true;
    this.startX = this.moveX;
    this.startY = this.moveY;
  }

  private stageWidth(): number {
    return Math.min(this.viewportWidth, this.viewportHeight * CABIN_WIDTH / CABIN_HEIGHT);
  }

  private updatePan(event: GestureEvent): void {
    if (this.interactive && this.zoom > 1) {
      this.clampPan(this.startX + event.offsetX, this.startY + event.offsetY);
    }
  }

  private clampPan(x: number, y: number): void {
    const stageWidth = this.stageWidth();
    const maxX = Math.max(0, (stageWidth * this.zoom - this.viewportWidth) / 2);
    const maxY = Math.max(0, (stageWidth * CABIN_HEIGHT / CABIN_WIDTH * this.zoom - this.viewportHeight) / 2);
    this.moveX = Math.min(maxX, Math.max(-maxX, x));
    this.moveY = Math.min(maxY, Math.max(-maxY, y));
  }

  private onViewportChange(area: Area): void {
    this.viewportWidth = Number(area.width);
    this.viewportHeight = Number(area.height);
    this.clampPan(this.moveX, this.moveY);
    this.prepareAnimation();
  }

  @Monitor('sceneAnimation', 'layers')
  prepareAnimation(): void {
    const animation = this.sceneAnimation;
    if (!animation || animation === this.playedAnimation || this.stageWidth() <= 0) {
      return;
    }
    const layer = this.layers.find((item: RoomLayer) => item.id === animation.id);
    if (!layer) {
      return;
    }
    this.finishAnimation();
    this.playedAnimation = animation;
    if (this.reduceMotion) {
      this.focusOn(layer.box);
      return;
    }
    this.activeAnimation = animation;
    this.bedArriving = animation.kind === 'place' && animation.id === 'bed';
    this.itemOpacity = animation.kind === 'focus' ? 1 : 0;
    this.itemScaleX = animation.kind === 'focus' ? 1 : 0.92;
    this.itemScaleY = animation.kind === 'place' ? 1.06 : this.itemScaleX;
    this.lift = animation.kind === 'place' ? -0.45 : 0;
    this.previousOpacity = animation.previous ? 1 : 0;
    this.previousScale = 1;
    this.burstOpacity = 0;
    this.burstTravel = 0;
    this.haloOpacity = 0;
    // Give the new sprite a frame to mount, with a bounded wait for network artwork.
    this.scheduleFocus(animation, layer, this.loadedSprites.has(layer.id + layer.url) ? 45 : 550);
  }

  private mediaLoaded(layer: RoomLayer): void {
    this.loadedSprites.add(layer.id + layer.url);
    const animation = this.activeAnimation;
    if (animation?.id === layer.id && this.animationTimer !== -1) {
      this.scheduleFocus(animation, layer, 45);
    }
    this.onMediaLoad(layer.id);
  }

  private scheduleFocus(animation: CabinAnimation, layer: RoomLayer, delay: number): void {
    clearTimeout(this.animationTimer);
    this.animationTimer = setTimeout(() => {
      this.animationTimer = -1;
      if (this.activeAnimation !== animation) {
        return;
      }
      this.getUIContext().animateTo({
        duration: 980,
        curve: Curve.EaseInOut,
        onFinish: () => { if (this.activeAnimation === animation) this.celebrate(animation); }
      }, () => this.focusOn(layer.box));
    }, delay);
  }

  private focusOn(box: Box): void {
    const stageWidth = this.stageWidth();
    const stageHeight = stageWidth * CABIN_HEIGHT / CABIN_WIDTH;
    const itemWidth = box.w * stageWidth / CABIN_WIDTH;
    const itemHeight = box.h * stageHeight / CABIN_HEIGHT;
    const focusZoom = Math.min(this.viewportWidth / (3 * itemWidth), this.viewportHeight / (3 * itemHeight));
    this.zoom = Math.min(MAX_ZOOM, Math.max(this.initialZoom, focusZoom));
    this.clampPan((CABIN_WIDTH / 2 - box.x - box.w / 2) * stageWidth / CABIN_WIDTH * this.zoom,
      (CABIN_HEIGHT / 2 - box.y - box.h / 2) * stageHeight / CABIN_HEIGHT * this.zoom);
  }

  private celebrate(animation: CabinAnimation): void {
    this.bedArriving = false;
    const context = this.getUIContext();
    const finish = (): void => {
      if (this.activeAnimation === animation) {
        this.finishAnimation();
      }
    };
    if (animation.kind === 'focus') {
      context.keyframeAnimateTo({ onFinish: finish }, [
        { duration: 270, event: () => { this.burstOpacity = 1; } },
        { duration: 560, event: () => { this.burstOpacity = 0; } }
      ]);
      return;
    }
    if (animation.kind === 'upgrade') {
      context.keyframeAnimateTo({ onFinish: finish }, [
        { duration: 150, event: () => { this.previousScale = 1.05; this.haloOpacity = 0.15; } },
        { duration: 150, event: () => { this.previousScale = 0.96; this.haloOpacity = 0.35; } },
        { duration: 150, event: () => { this.previousScale = 1.04; this.haloOpacity = 0.55; } },
        { duration: 150, event: () => {
          this.previousScale = 1.1;
          this.itemOpacity = 1;
          this.itemScaleX = 0.82;
          this.itemScaleY = 0.82;
          this.burstOpacity = 1;
          this.burstTravel = 0;
          this.haloOpacity = 0.8;
        } },
        { duration: 150, event: () => {
          this.previousScale = 1.18;
          this.previousOpacity = 0;
          this.itemScaleX = 1.1;
          this.itemScaleY = 0.94;
          this.burstTravel = 0.2;
        } },
        { duration: 248, event: () => { this.itemScaleX = 0.95; this.itemScaleY = 1.07; this.burstTravel = 0.45; } },
        { duration: 190, event: () => { this.itemScaleX = 1.03; this.itemScaleY = 0.98; this.burstTravel = 0.65; } },
        { duration: 167, event: () => { this.itemScaleX = 0.99; this.itemScaleY = 1.01; this.burstTravel = 0.85; } },
        { duration: 195, event: () => {
          this.itemScaleX = 1;
          this.itemScaleY = 1;
          this.burstTravel = 1;
          this.burstOpacity = 0;
          this.haloOpacity = 1;
        } },
        { duration: 550, event: () => { this.haloOpacity = 0; } },
        { duration: 550, event: () => { this.haloOpacity = 1; } },
        { duration: 550, event: () => { this.haloOpacity = 0; } }
      ]);
      return;
    }
    context.keyframeAnimateTo({ onFinish: finish }, [
      { duration: 297, event: () => {
        this.itemOpacity = 1;
        this.lift = 0;
        this.itemScaleX = 0.96;
        this.itemScaleY = 1.05;
      } },
      { duration: 111, event: () => {
        this.itemScaleX = 1.08;
        this.itemScaleY = 0.88;
        this.burstOpacity = 1;
        this.burstTravel = 0;
      } },
      { duration: 136, event: () => { this.itemScaleX = 0.96; this.itemScaleY = 1.05; this.burstTravel = 0.35; } },
      { duration: 136, event: () => { this.itemScaleX = 1.02; this.itemScaleY = 0.98; this.burstTravel = 0.7; } },
      { duration: 170, event: () => {
        this.itemScaleX = 1;
        this.itemScaleY = 1;
        this.burstTravel = 1;
        this.burstOpacity = 0;
        this.haloOpacity = 1;
      } },
      { duration: 550, event: () => { this.haloOpacity = 0; } },
      { duration: 550, event: () => { this.haloOpacity = 1; } },
      { duration: 550, event: () => { this.haloOpacity = 0; } }
    ]);
  }

  private finishAnimation(): void {
    clearTimeout(this.animationTimer);
    this.animationTimer = -1;
    this.activeAnimation = undefined;
    this.bedArriving = false;
  }

  private badgeCenterX(box: Box): number {
    return box.x + box.w / 2;
  }

  private badgeCenterY(box: Box): number {
    const x = box.x + box.w / 2;
    const y = box.y + box.h / 2;
    const mochi = this.mochi.box();
    const covered = x >= mochi.x && x <= mochi.x + mochi.w && y >= mochi.y && y <= mochi.y + mochi.h;
    const below = box.y + box.h - (mochi.y + mochi.h);
    return covered && below > 0 ? mochi.y + mochi.h + below / 2 : y;
  }

  private sparkAngle(index: number): number {
    return (this.activeAnimation?.kind === 'place' ? -165 + index * 21 : index * 36) * Math.PI / 180;
  }

  @Builder
  animationBurst(layer: RoomLayer) {
    Stack({ alignContent: Alignment.Center }) {
      if (this.activeAnimation?.kind === 'upgrade') {
        Circle().width(56).height(56).fill(Color.Transparent).stroke(Theme.gold).strokeWidth(3)
          .scale({ x: 0.15 + this.burstTravel * 1.1, y: 0.15 + this.burstTravel * 1.1 })
        Text('Level ' + this.activeAnimation?.level).fontFamily(Theme.headingFont).fontSize(15)
          .fontColor(Color.White).backgroundColor(Theme.sage).borderRadius(14)
          .padding({ left: 10, right: 10, top: 4, bottom: 4 })
          .translate({ y: -14 - this.burstTravel * 27 })
      }
      ForEach(SPARKS, (index: number) => {
        Stack() {
          Glimmer({ pixels: 11 + (index % 5) * 2 })
        }.width(20).height(20)
          .translate({
            x: Math.cos(this.sparkAngle(index)) * (18 + this.burstTravel * (38 + index % 3 * 10)),
            y: Math.sin(this.sparkAngle(index)) * (18 + this.burstTravel * (38 + index % 3 * 10))
          })
      }, (index: number) => String(index))
    }.width(60).height(60)
      .position({ x: xPercent(layer.box.x + layer.box.w / 2),
        y: yPercent(layer.box.y + layer.box.h * (this.activeAnimation?.kind === 'place' ? 0.8 : 0.48)) })
      .translate({ x: -30, y: -30 }).zIndex(99997)
      .scale({ x: 1 / this.zoom, y: 1 / this.zoom }).opacity(this.burstOpacity)
      .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
  }

  @Builder
  previousArtwork(layer: RoomLayer) {
    Image(this.api.media(layer.url)).objectFit(ImageFit.Fill)
      .width(xPercent(layer.box.w)).height(yPercent(layer.box.h))
      .position({ x: xPercent(layer.box.x), y: yPercent(layer.box.y) }).zIndex(2 * layer.z)
      .scale({ x: this.previousScale, y: this.previousScale, centerY: '100%' })
      .shadow({ radius: this.burstOpacity * 8 + this.haloOpacity * 18, color: '#DDF2B544' })
      .opacity(this.previousOpacity).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
  }

  @Builder
  platter(vinyl: VinylArt, z: number) {
    Stack() {
      Circle().width('100%').height('100%').fill('#43312D')
      Circle().width('45%').height('45%').fill(vinyl.color)
      if (this.api.media(vinyl.logoUrl)) {
        Image(this.api.media(vinyl.logoUrl)).width('28%').height('40%').objectFit(ImageFit.Contain)
          .alt(vinyl.ngoName + ' label')
      }
    }
    .width(xPercent(98)).height(yPercent(49))
    .position({ x: xPercent(183.5), y: yPercent(1146.5) }).zIndex(2 * z + 1)
    .accessibilityLevel('no').hitTestBehavior(HitTestMode.None)
  }

  @Builder
  spriteImage(layer: RoomLayer) {
    Image(layer.id === 'mochi' ? $rawfile(layer.url) : this.api.media(layer.url))
      .width('100%')
      .height('100%')
      .objectFit(ImageFit.Fill)
      .scale({
        x: this.activeAnimation?.id === layer.id ? this.itemScaleX : 1,
        y: this.activeAnimation?.id === layer.id ? this.itemScaleY : 1,
        centerY: '100%'
      })
      .translate({ y: this.activeAnimation?.id === layer.id
        ? this.lift * layer.box.h * this.stageWidth() / CABIN_WIDTH : 0 })
      .shadow({ radius: this.activeAnimation?.id === layer.id ?
        (this.burstOpacity * 10 + this.haloOpacity * 26) : (this.selected === layer.id ? 12 : 0),
        color: '#CCF2B544', offsetY: 1 })
      .opacity(this.activeAnimation?.id === layer.id ? this.itemOpacity : 1)
      .onComplete(() => this.mediaLoaded(layer))
      .onError(() => this.onMediaError(layer.id))
  }

  private async loadHitMasks(): Promise<void> {
    const generation = ++this.maskGeneration;
    for (const layer of this.layers) {
      if (this.hitMasks.has(layer.url)) {
        continue;
      }
      try {
        const buffer = await this.api.mediaBytes(layer.url);
        if (generation !== this.maskGeneration) {
          return;
        }
        const source = image.createImageSource(buffer);
        const pixelMap = await source.createPixelMap({ desiredSize: { width: HIT_MASK, height: HIT_MASK } });
        const data = new ArrayBuffer(HIT_MASK * HIT_MASK * 4);
        await pixelMap.readPixelsToBuffer(data);
        const rgba = new Uint8Array(data);
        const alpha = new Uint8Array(HIT_MASK * HIT_MASK);
        for (let index = 0; index < alpha.length; index++) {
          alpha[index] = rgba[index * 4 + 3];
        }
        this.hitMasks.set(layer.url, alpha);
        pixelMap.release();
        source.release();
      } catch (_) {
        // Leave the layer without a mask; taps fall through until a later load succeeds.
      }
    }
  }

  private hitAt(x: number, y: number): RoomLayer | undefined {
    const ordered = this.layers.slice().sort((a: RoomLayer, b: RoomLayer) => b.z - a.z);
    for (const layer of ordered) {
      const box = layer.box;
      if (x < box.x || x >= box.x + box.w || y < box.y || y >= box.y + box.h) {
        continue;
      }
      const alpha = this.hitMasks.get(layer.url);
      if (!alpha) {
        continue;
      }
      const px = Math.min(HIT_MASK - 1, Math.max(0, Math.floor((x - box.x) / box.w * HIT_MASK)));
      const py = Math.min(HIT_MASK - 1, Math.max(0, Math.floor((y - box.y) / box.h * HIT_MASK)));
      if (alpha[py * HIT_MASK + px] > 8) {
        return layer;
      }
    }
    return undefined;
  }

  private routeTap(event: ClickEvent, x: number = 0, y: number = 0): void {
    if (!this.interactive || this.suppressNextClick) {
      return;
    }
    const scale = this.stageWidth() / CABIN_WIDTH;
    if (scale <= 0) {
      return;
    }
    const roomX = x + event.x / scale;
    const roomY = y + event.y / scale;
    if (this.mochi.tapAt(roomX, roomY)) {
      return;
    }
    const hit = this.hitAt(roomX, roomY);
    this.onSelect(hit ? hit.id : '');
  }

  @Builder
  sprite(layer: RoomLayer) {
    if (this.interactive && this.zoom > 1) {
      Stack({ alignContent: Alignment.TopStart }) {
        this.spriteImage(layer)
      }
      .width(xPercent(layer.box.w))
      .height(yPercent(layer.box.h))
      .position({ x: xPercent(layer.box.x), y: yPercent(layer.box.y) }).zIndex(2 * layer.z)
      .id('cabin-item-' + layer.id)
      .accessibilityText(layer.name)
      .accessibilityLevel('yes')
      .parallelGesture(PanGesture({ fingers: 1 })
        .onActionStart(() => this.beginPan())
        .onActionUpdate((event: GestureEvent) => this.updatePan(event)))
      .onClick((event: ClickEvent) => this.routeTap(event, layer.box.x, layer.box.y))
    } else {
      Stack({ alignContent: Alignment.TopStart }) {
        this.spriteImage(layer)
      }
      .width(xPercent(layer.box.w))
      .height(yPercent(layer.box.h))
      .position({ x: xPercent(layer.box.x), y: yPercent(layer.box.y) }).zIndex(2 * layer.z)
      .id(this.interactive ? 'cabin-item-' + layer.id : '')
      .accessibilityText(layer.name)
      .accessibilityLevel(this.interactive ? 'yes' : 'no')
      .hitTestBehavior(this.interactive ? HitTestMode.Default : HitTestMode.None)
      .onClick((event: ClickEvent) => this.routeTap(event, layer.box.x, layer.box.y))
    }
  }

  @Builder
  previewOutline(box: Box) {
    Column()
      .width(xPercent(box.w))
      .height(yPercent(box.h))
      .position({ x: xPercent(box.x), y: yPercent(box.y) })
      .border({ width: 2.6, color: Theme.clay, style: BorderStyle.Solid })
      .borderRadius(3)
      .zIndex(100000)
      .opacity(this.outlineAlpha)
      .animation({ duration: 1500, curve: Curve.EaseInOut, iterations: -1, playMode: PlayMode.Alternate })
      .hitTestBehavior(HitTestMode.None)
  }

  @Builder
  roomArtwork() {
    Stack({ alignContent: Alignment.TopStart }) {
      Image($rawfile('room.webp'))
        .width('100%').height('100%').objectFit(ImageFit.Fill)
        .zIndex(-100000).accessibilityText('Isometric cabin').accessibilityLevel('no')
        .onComplete(() => this.onMediaLoad('room'))
        .onError(() => this.onMediaError('room'))
        .onClick((event: ClickEvent) => this.routeTap(event))
      ForEach(this.interactive ? this.layers : cabinLayers(this.layers, this.preview), (layer: RoomLayer) => {
        if (this.activeAnimation?.id === layer.id && this.activeAnimation.previous) {
          this.previousArtwork(this.activeAnimation.previous)
        }
        this.sprite(layer)
        if (layer.vinyl) {
          this.platter(layer.vinyl, layer.z)
        }
      }, (layer: RoomLayer) => layer.id + layer.url + JSON.stringify(layer.box) + ':' + layer.z)
      if (!this.interactive && this.preview) {
        this.previewOutline(this.preview.box)
      }
      if (this.interactive) {
        Stack({ alignContent: Alignment.TopStart }) {
          Mochi({ motion: this.mochi, unit: this.stageWidth() / CABIN_WIDTH })
        }.width(xPercent(MOCHI_WIDTH)).height(yPercent(MOCHI_HEIGHT)).clip(false)
          .position({ x: xPercent(this.mochi.box().x), y: yPercent(this.mochi.box().y) })
          .zIndex(this.mochi.layerOrder()).hitTestBehavior(HitTestMode.None)
        CabinLight({ api: this.api, layers: this.layers, active: this.night, reduced: this.reduceMotion })
          .zIndex(99990).hitTestBehavior(HitTestMode.None)
          .opacity(this.night ? 1 : 0)
        if (this.roomVisible && this.mochi.asleep && !this.mochi.busy) {
          ForEach([0, 1, 2], (index: number) => {
            MochiSleepGlyph({ index: index, unit: this.stageWidth() / CABIN_WIDTH, still: this.mochi.reduced })
              .position({ x: xPercent(this.mochi.box().x + this.mochi.box().w * 0.57),
                y: yPercent(this.mochi.box().y + this.mochi.box().h * 0.21) })
              .zIndex(99996).hitTestBehavior(HitTestMode.None)
          }, (index: number) => String(index))
        }
        this.lightSwitch()
      }
      if (this.activeAnimation && this.activeAnimation.kind !== 'focus') {
        ForEach(this.layers.filter((layer: RoomLayer) => layer.id === this.activeAnimation?.id),
          (layer: RoomLayer) => { this.animationBurst(layer) }, (layer: RoomLayer) => layer.id)
      }
      if (this.showUpgradeBadges) {
        ForEach(this.layers.filter((layer: RoomLayer) => layer.upgrade?.next?.ready &&
          (layer.upgrade?.next?.cost ?? Infinity) <= this.spendable), (layer: RoomLayer) => {
          Button({ type: ButtonType.Circle }) {
            Image($rawfile('upgrade-badge.svg')).width(44).height(44)
          }
          .width(52).height(52).padding(0)
          .backgroundColor(Color.Transparent)
          .position({ x: xPercent(this.badgeCenterX(layer.box)),
            y: yPercent(this.badgeCenterY(layer.box)) })
          .translate({ x: -26, y: -26 })
          .scale({ x: 1 / this.zoom, y: 1 / this.zoom })
          .zIndex(99996)
          .accessibilityText('Upgrade ' + layer.name + ' to level ' + (layer.upgrade?.next?.level ?? 0))
          .onClick(() => this.onSelect(layer.id))
        }, (layer: RoomLayer) => layer.id)
      }
    }
    .width(this.fullscreen ? this.stageWidth() : '100%')
    .height(this.fullscreen ? this.stageWidth() * CABIN_HEIGHT / CABIN_WIDTH : '100%')
    .scale({ x: this.zoom, y: this.zoom })
    .translate({ x: this.moveX, y: this.moveY })
    .parallelGesture(GestureGroup(GestureMode.Parallel,
      TapGesture({ count: 2 }).onAction(() => { if (this.interactive) this.toggleZoom(); }),
      PinchGesture({ fingers: 2 })
        .onActionStart(() => { this.startZoom = this.zoom; })
        .onActionUpdate((event: GestureEvent) => {
          if (this.interactive) {
            this.zoom = Math.min(MAX_ZOOM, Math.max(1, this.startZoom * event.scale));
            this.clampPan(this.moveX, this.moveY);
          }
        }),
      PanGesture({ fingers: 1 })
        .onActionStart(() => this.beginPan())
        .onActionUpdate((event: GestureEvent) => this.updatePan(event))
    ))
    .onTouch((event: TouchEvent) => {
      // A new touch sequence is a fresh interaction. A recognized pan marks
      // the drag before the sprite click callback can run on release.
      if (event.type === TouchType.Down) {
        this.suppressNextClick = false;
      }
    })
  }

  build() {
    if (this.fullscreen) {
      Stack({ alignContent: Alignment.Center }) {
        if (this.interactive) {
          Column()
            .width('100%').height('100%')
            .backgroundColor(this.night ? '#2B2740' : Theme.cream)
            .onClick(() => this.onSelect(''))
        }
        this.roomArtwork()
      }.width('100%').height('100%').clip(true)
        .onAreaChange((_previous: Area, current: Area) => this.onViewportChange(current))
    } else {
      Stack({ alignContent: Alignment.Center }) {
        this.roomArtwork()
      }.width('100%').aspectRatio(CABIN_WIDTH / CABIN_HEIGHT).clip(true)
        .onAreaChange((_previous: Area, current: Area) => this.onViewportChange(current))
    }
  }
}
