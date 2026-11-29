import { accessibility } from '@kit.AccessibilityKit';
import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { Box, RoomLayer, VinylArt } from '../models/Donor';
import { ApiClient } from '../services/ApiClient';
import { Theme } from './Theme';
import { CabinLight } from './CabinLight';

const WIDTH: number = 1798;
const HEIGHT: number = 1876;

export function cabinLayers(layers: RoomLayer[], preview?: RoomLayer): RoomLayer[] {
  const result = [...layers];
  if (preview) {
    result.push(preview);
  }
  const bed = layers.find((layer: RoomLayer) => layer.id === 'bed');
  const level = bed?.upgrade?.level ?? 0;
  let placement: Box = { x: 1050, y: 1290, w: 138, h: 133 };
  if (level === 1) {
    placement = { x: 1209, y: 982, w: 138, h: 133 };
  } else if (level === 2) {
    placement = { x: 1192, y: 1002, w: 138, h: 133 };
  } else if (level >= 3) {
    placement = { x: 1222, y: 950, w: 104, h: 100 };
  }
  const mochi: RoomLayer = {
    id: 'mochi', name: 'Mochi', url: level >= 3 ? 'mochi-bed.webp' : 'mochi-floor.webp',
    z: level > 0 ? 10405 : 10750, box: placement
  };
  result.push(mochi);
  return result.sort((a: RoomLayer, b: RoomLayer) => a.z - b.z);
}

export function xPercent(px: number): string {
  return (px * 100 / WIDTH) + '%';
}

export function yPercent(px: number): string {
  return (px * 100 / HEIGHT) + '%';
}

@ComponentV2
export struct CabinScene {
  @Require @Param api: ApiClient;
  @Require @Param layers: RoomLayer[];
  @Param preview: RoomLayer | undefined = undefined;
  @Param selected: string = '';
  @Param spendable: number = 0;
  @Param interactive: boolean = false;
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
  @Local private mochiPose: number = 0;
  @Local private reduceMotion: boolean = false;
  @Local private night: boolean = false;
  private roomPreferences?: preferences.Preferences;
  private suppressNextClick: boolean = false;
  private mochiTimer: number = -1;
  private motionListenerRegistered: boolean = false;
  private startZoom: number = 1;
  private startX: number = 0;
  private startY: number = 0;

  private onAnimationReductionChanged = (enabled: boolean): void => {
    this.reduceMotion = enabled;
    if (enabled) {
      clearTimeout(this.mochiTimer);
      this.mochiTimer = -1;
      this.mochiPose = 0;
    }
  }

  aboutToAppear(): void {
    this.zoom = this.initialZoom;
    if (!this.interactive) {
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
  }

  aboutToDisappear(): void {
    clearTimeout(this.mochiTimer);
    this.mochiTimer = -1;
    if (this.motionListenerRegistered) {
      try {
        accessibility.offAnimationReduceStateChange(this.onAnimationReductionChanged);
      } catch (_) {
        // The cabin is leaving the tree; an unavailable observer cannot block navigation.
      }
      this.motionListenerRegistered = false;
    }
  }

  private reactToMochiTap(): void {
    clearTimeout(this.mochiTimer);
    if (this.reduceMotion) {
      // Keep a static, time-limited acknowledgment when animation reduction is enabled.
      this.mochiPose = 1;
      this.mochiTimer = setTimeout(() => { this.mochiPose = 0; }, 900);
      return;
    }
    this.getUIContext().animateTo({ duration: 110, curve: Curve.EaseOut }, () => { this.mochiPose = 1; });
    this.mochiTimer = setTimeout(() => {
      this.getUIContext().animateTo({ duration: 140, curve: Curve.EaseInOut }, () => { this.mochiPose = 2; });
      this.mochiTimer = setTimeout(() => {
        this.getUIContext().animateTo({ duration: 170, curve: Curve.EaseOut }, () => { this.mochiPose = 0; });
        this.mochiTimer = -1;
      }, 150);
    }, 120);
  }

  private async toggleLights(): Promise<void> {
    this.night = !this.night;
    try {
      this.roomPreferences?.putSync('night', this.night);
      await this.roomPreferences?.flush();
    } catch (_) {
      // Leave the visible state usable even if the device cannot persist it.
    }
  }

  @Builder
  lightSwitch() {
    Button({ type: ButtonType.Normal }) {
      Column() {
        Column()
          .width(6).height(7).borderRadius(2)
          .backgroundColor(this.night ? '#FFCF80' : '#FFFFF3')
      }.width(13).height(19).borderRadius(3).backgroundColor(this.night ? '#493B4A' : '#AB7648')
        .border({ width: 1, color: '#734D39' })
        .justifyContent(this.night ? FlexAlign.End : FlexAlign.Start)
        .alignItems(HorizontalAlign.Center).padding(2)
    }
    .id(this.night ? 'cabin-lights-off' : 'cabin-lights-on')
    .width(44).height(44).position({ x: '1%', y: '48%' })
    .backgroundColor(Color.Transparent)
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
    return Math.min(this.viewportWidth, this.viewportHeight * WIDTH / HEIGHT);
  }

  private updatePan(event: GestureEvent): void {
    if (this.interactive && this.zoom > 1) {
      this.clampPan(this.startX + event.offsetX, this.startY + event.offsetY);
    }
  }

  private clampPan(x: number, y: number): void {
    const stageWidth = this.stageWidth();
    const maxX = Math.max(0, (stageWidth * this.zoom - this.viewportWidth) / 2);
    const maxY = Math.max(0, (stageWidth * HEIGHT / WIDTH * this.zoom - this.viewportHeight) / 2);
    this.moveX = Math.min(maxX, Math.max(-maxX, x));
    this.moveY = Math.min(maxY, Math.max(-maxY, y));
  }

  private onViewportChange(area: Area): void {
    this.viewportWidth = Number(area.width);
    this.viewportHeight = Number(area.height);
    this.clampPan(this.moveX, this.moveY);
  }

  @Builder
  platter(vinyl: VinylArt) {
    Stack() {
      Circle().width('100%').height('100%').fill('#43312D')
      Circle().width('45%').height('45%').fill(vinyl.color)
      if (this.api.media(vinyl.logoUrl)) {
        Image(this.api.media(vinyl.logoUrl)).width('28%').height('40%').objectFit(ImageFit.Contain)
          .alt(vinyl.ngoName + ' label')
      }
    }
    .width(xPercent(98)).height(yPercent(49))
    .position({ x: xPercent(183.5), y: yPercent(1146.5) })
    .accessibilityLevel('no').hitTestBehavior(HitTestMode.None)
  }

  @Builder
  spriteImage(layer: RoomLayer) {
    Image(layer.id === 'mochi' ? $rawfile(layer.url) : this.api.media(layer.url))
      .width('100%')
      .height('100%')
      .objectFit(ImageFit.Fill)
      .scale({
        x: layer.id === 'mochi' ? (this.mochiPose === 1 ? 1.14 : (this.mochiPose === 2 ? 0.92 : 1)) : 1,
        y: layer.id === 'mochi' ? (this.mochiPose === 1 ? 0.88 : (this.mochiPose === 2 ? 1.12 : 1)) : 1
      })
      .translate({ x: 0, y: layer.id === 'mochi' && this.mochiPose === 2 ? -7 : 0 })
      .shadow({ radius: this.selected === layer.id ? 12 : 0, color: '#CCF2B544', offsetY: 1 })
      .onComplete(() => this.onMediaLoad(layer.id))
      .onError(() => this.onMediaError(layer.id))
  }

  private selectSprite(layer: RoomLayer): void {
    if (this.suppressNextClick) {
      return;
    }
    if (layer.id === 'mochi') {
      this.reactToMochiTap();
    } else {
      this.onSelect(layer.id);
    }
  }

  @Builder
  sprite(layer: RoomLayer) {
    if (this.interactive && this.zoom > 1) {
      Stack({ alignContent: Alignment.TopStart }) {
        this.spriteImage(layer)
      }
      .width(xPercent(layer.box.w))
      .height(yPercent(layer.box.h))
      .position({ x: xPercent(layer.box.x), y: yPercent(layer.box.y) })
      .id('cabin-item-' + layer.id + (layer.id === 'mochi' && this.mochiPose > 0 ? '-happy' : ''))
      .accessibilityText(layer.id === 'mochi' && this.mochiPose > 0
        ? (this.reduceMotion ? 'Mochi smiles without movement' : 'Mochi is bouncing happily') : layer.name)
      .accessibilityLevel('yes')
      .hitTestBehavior(HitTestMode.Default)
      .parallelGesture(PanGesture({ fingers: 1 })
        .onActionStart(() => this.beginPan())
        .onActionUpdate((event: GestureEvent) => this.updatePan(event)))
      .onClick(() => {
        this.selectSprite(layer);
      })
    } else {
      Stack({ alignContent: Alignment.TopStart }) {
        this.spriteImage(layer)
      }
      .width(xPercent(layer.box.w))
      .height(yPercent(layer.box.h))
      .position({ x: xPercent(layer.box.x), y: yPercent(layer.box.y) })
      .id(this.interactive
        ? 'cabin-item-' + layer.id + (layer.id === 'mochi' && this.mochiPose > 0 ? '-happy' : '')
        : '')
      .accessibilityText(layer.id === 'mochi' && this.mochiPose > 0
        ? (this.reduceMotion ? 'Mochi smiles without movement' : 'Mochi is bouncing happily') : layer.name)
      .accessibilityLevel(this.interactive ? 'yes' : 'no')
      .hitTestBehavior(this.interactive ? HitTestMode.Default : HitTestMode.None)
      .onClick(() => {
        if (this.interactive) {
          this.selectSprite(layer);
        }
      })
    }
  }

  @Builder
  roomArtwork() {
    Stack({ alignContent: Alignment.TopStart }) {
      Image($rawfile('room.webp'))
        .width('100%').height('100%').objectFit(ImageFit.Fill)
        .accessibilityText('Isometric cabin').accessibilityLevel('no')
        .onComplete(() => this.onMediaLoad('room'))
        .onError(() => this.onMediaError('room'))
        .onClick(() => { if (this.interactive) this.onSelect(''); })
      ForEach(cabinLayers(this.layers, this.preview), (layer: RoomLayer) => {
        this.sprite(layer)
        if (layer.vinyl) {
          this.platter(layer.vinyl)
        }
      }, (layer: RoomLayer) => layer.id + layer.url)
      if (this.interactive && this.night) {
        CabinLight({ layers: this.layers })
      }
      if (this.interactive) {
        this.lightSwitch()
      }
      if (this.showUpgradeBadges) {
        ForEach(this.layers.filter((layer: RoomLayer) => layer.upgrade?.next?.ready &&
          (layer.upgrade?.next?.cost ?? Infinity) <= this.spendable), (layer: RoomLayer) => {
          Button('+', { type: ButtonType.Circle })
            .size({ width: 33, height: 33 })
            .fontSize(22).fontColor(Theme.sage)
            .backgroundColor(Theme.paper).border({ width: 1, color: Theme.sage })
            .position({ x: xPercent(layer.box.x + layer.box.w * 0.48),
              y: yPercent(layer.box.y + layer.box.h * 0.40) })
            .accessibilityText('Upgrade ' + layer.name)
            .onClick(() => this.onSelect(layer.id))
        }, (layer: RoomLayer) => layer.id)
      }
    }
    .width(this.fullscreen ? this.stageWidth() : '100%')
    .height(this.fullscreen ? this.stageWidth() * HEIGHT / WIDTH : '100%')
    .scale({ x: this.zoom, y: this.zoom })
    .translate({ x: this.moveX, y: this.moveY })
    .parallelGesture(GestureGroup(GestureMode.Parallel,
      TapGesture({ count: 2 }).onAction(() => { if (this.interactive) this.toggleZoom(); }),
      PinchGesture({ fingers: 2 })
        .onActionStart(() => { this.startZoom = this.zoom; })
        .onActionUpdate((event: GestureEvent) => {
          if (this.interactive) {
            this.zoom = Math.min(2.6, Math.max(1, this.startZoom * event.scale));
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
            .backgroundColor(this.night ? '#211927' : Theme.cream)
            .onClick(() => this.onSelect(''))
        }
        this.roomArtwork()
      }.width('100%').height('100%').clip(true)
        .onAreaChange((_previous: Area, current: Area) => this.onViewportChange(current))
    } else {
      Stack({ alignContent: Alignment.Center }) {
        this.roomArtwork()
      }.width('100%').aspectRatio(WIDTH / HEIGHT).clip(true)
        .onAreaChange((_previous: Area, current: Area) => this.onViewportChange(current))
    }
  }
}
