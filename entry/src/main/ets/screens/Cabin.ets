import { common } from '@kit.AbilityKit';
import { accessibility } from '@kit.AccessibilityKit';
import { http } from '@kit.NetworkKit';
import { CollectResult, EmptyBody, PostcardData, RoomData, RoomLayer, UpgradeResult } from '../models/Donor';
import { refreshCabinWallpaper } from '../platform/CabinWallpaper';
import { CabinNotice } from '../platform/CabinNotice';
import { summaryFromRoom } from '../platform/CabinSummary';
import { statsFromRoom } from '../platform/WidgetStats';
import { publishCabin } from '../platform/WidgetPublisher';
import { ApiClient } from '../services/ApiClient';
import { CabinAnimation, CabinScene } from '../ui/CabinScene';
import { ActionButton, CabinToast, Glimmer, GlimmerBalance } from '../ui/Controls';
import { NgoMark } from '../ui/GivingControls';
import { Theme } from '../ui/Theme';
import { ActionState } from '../viewmodels/ActionState';

const FLIGHT_MS: number = 850;
const FLIGHT_STAGGER: number = 70;
const FLY_MAX: number = 8;
const FLY_SPARKS: number[] = [0, 1, 2, 3, 4, 5, 6, 7];

@ComponentV2
export struct Cabin {
  @Require @Param api: ApiClient;
  @Param revision: number = 0;
  @Param noticeDays: number = 0;
  @Param roomVisible: boolean = true;
  @Param wallpaperOwner: string = '';
  @Param returnNote: string = '';
  @Param returnAnimation: CabinAnimation | undefined = undefined;
  @Event onNavigate: (route: string, parameter: string) => void = (_: string, __: string) => {};
  @Event onBackHandler: (handler: () => boolean) => void = (_: () => boolean) => {};
  @Event onSessionExpired: () => void = () => {};
  @Local private state: ActionState = new ActionState();
  @Local private data: RoomData | undefined = undefined;
  @Local private totalGivenCents: number = 0;
  @Local private selected: RoomLayer | undefined = undefined;
  @Local private sceneAnimation?: CabinAnimation;
  @Local private flyCount: number = 0;
  @Local private flyElapsed: number = 0;
  @Local private flyActive: boolean = false;
  private viewWidth: number = 0;
  private viewHeight: number = 0;
  private noticeTimer: number = -1;
  private flightTimer: number = -1;

  aboutToAppear(): void {
    this.onBackHandler(() => this.closePanel());
    void this.load();
  }

  private closePanel(): boolean {
    if (!this.selected) {
      return false;
    }
    this.select('');
    return true;
  }

  aboutToDisappear(): void {
    clearTimeout(this.noticeTimer);
    clearInterval(this.flightTimer);
  }

  private showNotice(message: string): void {
    clearTimeout(this.noticeTimer);
    this.state.notice = message;
    if (message) {
      this.noticeTimer = setTimeout(() => { this.state.notice = ''; }, 4000);
    }
  }

  @Monitor('revision')
  refresh(): void {
    this.selected = undefined;
    void this.load();
  }

  private setRoom(room: RoomData): void {
    this.data = room;
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    void refreshCabinWallpaper(context, this.api, this.wallpaperOwner, room.layers);
    const summary = summaryFromRoom(room);
    void publishCabin(context, this.api, room.layers, statsFromRoom(room, this.totalGivenCents));
    void CabinNotice.evaluate(context, summary, this.noticeDays);
  }

  private async load(): Promise<void> {
    await this.state.run(async () => {
      const data = await this.api.get<RoomData>('/room');
      try {
        const postcard = await this.api.get<PostcardData>('/share');
        this.totalGivenCents = postcard.stats.totalCents;
      } catch (_) {
        // Keep the previous total if the share summary is unavailable.
      }
      this.sceneAnimation = this.returnAnimation;
      this.setRoom(data);
      this.showNotice(this.returnNote);
    }, this.onSessionExpired);
  }

  private select(id: string): void {
    if (this.state.busy || (!id && !this.selected)) {
      return;
    }
    this.state.error = '';
    this.selected = this.selected?.id === id ? undefined : this.data?.layers.find((layer: RoomLayer) => layer.id === id);
    if (this.selected) {
      this.showNotice('');
    }
  }

  private flyGlimmers(count: number): void {
    if (count <= 0) {
      return;
    }
    try {
      if (accessibility.isAnimationReduceEnabledSync()) {
        return;
      }
    } catch (_) {
      // Older devices still support the regular animation.
    }
    clearInterval(this.flightTimer);
    this.flyCount = Math.min(count, FLY_MAX);
    this.flyElapsed = 0;
    this.flyActive = true;
    const started = Date.now();
    this.flightTimer = setInterval(() => {
      const elapsed = Date.now() - started;
      this.flyElapsed = elapsed;
      if (elapsed >= FLIGHT_MS + (this.flyCount - 1) * FLIGHT_STAGGER + 60) {
        this.flyActive = false;
        clearInterval(this.flightTimer);
        this.flightTimer = -1;
      }
    }, 16);
  }

  private flyProgress(index: number): number {
    const value = (this.flyElapsed - index * FLIGHT_STAGGER) / FLIGHT_MS;
    return Math.max(0, Math.min(1, value));
  }

  private flyEase(value: number): number {
    return Math.pow(Math.max(0, Math.min(1, value)), 1.8);
  }

  private flyX(index: number): number {
    const progress = this.flyProgress(index);
    const start = 96 + (index % 5 - 2) * 14;
    const target = Math.max(120, this.viewWidth - 73);
    const travel = progress <= 0.15 ? 0 : (progress - 0.15) / 0.85;
    return start + (target - start) * this.flyEase(travel);
  }

  private flyY(index: number): number {
    const progress = this.flyProgress(index);
    const start = this.viewHeight - 49;
    if (progress <= 0.15) {
      return start - 36 * (progress / 0.15);
    }
    const target = 31;
    return start - 36 + (target - (start - 36)) * this.flyEase((progress - 0.15) / 0.85);
  }

  private flyScale(index: number): number {
    const progress = this.flyProgress(index);
    return progress <= 0.15
      ? 0.4 + 0.8 * (progress / 0.15)
      : 1.2 - 0.6 * ((progress - 0.15) / 0.85);
  }

  private flyOpacity(index: number): number {
    const progress = this.flyProgress(index);
    if (progress < 0.15) {
      return progress / 0.15;
    }
    return progress > 0.85 ? Math.max(0, (1 - progress) / 0.15) : 1;
  }

  private async collect(): Promise<void> {
    await this.state.run(async () => {
      const body: EmptyBody = {};
      const result = await this.api.send<CollectResult>('/room/collect', http.RequestMethod.POST, body);
      this.flyGlimmers(result.collected);
      const room = await this.api.get<RoomData>('/room');
      this.data = room;
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      await CabinNotice.clear(context);
      void publishCabin(context, this.api, room.layers, statsFromRoom(room, this.totalGivenCents));
      this.showNotice(result.collected > 0 ? 'Collected ' + result.collected + ' Glimmers.' : 'Everything is collected.');
    }, this.onSessionExpired);
  }

  private async upgrade(id: string): Promise<void> {
    const previous = this.selected;
    await this.state.run(async () => {
      const body: EmptyBody = {};
      const result = await this.api.send<UpgradeResult>('/room/items/' + encodeURIComponent(id) + '/upgrade',
        http.RequestMethod.POST, body);
      const room = await this.api.get<RoomData>('/room');
      this.selected = undefined;
      this.sceneAnimation = { id: result.upgraded, kind: 'upgrade', previous: previous, level: result.level };
      this.setRoom(room);
      this.showNotice(result.name + ' reached level ' + result.level + '.');
    }, this.onSessionExpired);
  }

  private badgeCount(route: string): number {
    if (route === 'shop') {
      return this.data?.unlockedRewards ?? 0;
    }
    return route === 'impact' ? (this.data?.unreadNews ?? 0) : 0;
  }

  private navigationLabel(text: string, route: string): string {
    const count = this.badgeCount(route);
    if (count === 0) {
      return text;
    }
    return route === 'shop' ? text + ' (' + count + ' unlocked)' : text + ' (' + count + ' new)';
  }

  @Builder
  navigationButton(text: string, route: string) {
    Stack() {
      Button({ type: ButtonType.Circle }) {
        if (route === 'shop') {
          Image($rawfile('bag.svg')).width(24).height(24)
        } else if (route === 'impact') {
          Image($rawfile('heart.svg')).width(24).height(24)
        } else {
          Image($rawfile('settings.svg')).width(24).height(24)
        }
      }
      .id('cabin-' + route)
      .width(56).height(56)
      .backgroundColor(Theme.paper)
      .border({ width: 2, color: Theme.border })
      .shadow({ radius: 5, offsetY: 2, color: '#9A4A2E33' })
      .accessibilityText(this.navigationLabel(text, route))
      .onClick(() => this.onNavigate(route, ''))
      if (this.badgeCount(route) > 0) {
        Text(this.badgeCount(route) > 9 ? '9+' : String(this.badgeCount(route)))
          .id(route === 'shop' ? 'cabin-unlocked-rewards' : 'cabin-unread-news')
          .width(22).height(22).borderRadius(12)
          .fontFamily(Theme.boldFont).fontSize(11).fontColor(Color.White)
          .backgroundColor(route === 'shop' ? Theme.sage : Theme.clay).textAlign(TextAlign.Center)
          .position({ x: 37, y: -3 })
      }
    }.width(60).height(60)
  }

  @Builder
  collectButton(count: number) {
    Button({ type: ButtonType.Capsule }) {
      Row({ space: 8 }) {
        Image($rawfile('gift.svg')).width(20).height(20)
        Text('Collect').fontFamily(Theme.boldFont).fontSize(16).fontColor(Color.White)
        Glimmer({ pixels: 20 })
        Text(String(count)).fontFamily(Theme.boldFont).fontSize(16).fontColor(Color.White)
      }
    }
    .id('collect-glimmers')
    .height(54)
    .padding({ left: 18, right: 18 })
    .backgroundColor(Theme.clay)
    .shadow({ radius: 0, offsetY: 4, color: Theme.clayShadow })
    .enabled(!this.state.busy)
    .opacity(this.state.busy ? 0.6 : 1)
    .onClick(() => { void this.collect(); })
  }

  @Builder
  itemPanel(item: RoomLayer) {
    Column({ space: 10 }) {
      if (item.upgrade && item.upgrade.maxLevel > 1) {
        Text('Level ' + item.upgrade.level + ' of ' + item.upgrade.maxLevel)
          .fontFamily(Theme.boldFont).fontColor(Theme.muted).fontSize(13)
      }
      Row({ space: 12 }) {
        Text(item.name).fontFamily(Theme.headingFont).fontColor(Theme.cocoa).fontSize(24).layoutWeight(1)
        if (item.upgrade?.next) {
          Row({ space: 6 }) {
            Glimmer({ pixels: 24 })
            Text(String(item.upgrade.next.cost)).fontFamily(Theme.headingFont).fontSize(24)
              .fontColor(Theme.cocoa)
          }.accessibilityText(item.upgrade.next.cost + ' Glimmers')
        }
      }.width('100%')
      if (item.exclusive) {
        Row({ space: 9 }) {
          NgoMark({ label: item.exclusive.ngoName, url: this.api.media(item.exclusive.logoUrl),
            iconSize: 34, color: item.exclusive.color })
          Text(item.exclusive.ngoName + ' exclusive after ' + item.exclusive.requiredMonths + ' months')
            .fontFamily(Theme.bodyFont).fontColor(Theme.muted).fontSize(15).layoutWeight(1)
        }.width('100%')
      }
      if (item.id === 'record-player') {
        ActionButton({ label: 'Open record player', secondary: true, onAction: () => this.onNavigate('vinyl', '') })
      }
      if (item.upgrade?.next) {
        Text('Upgrade to level ' + item.upgrade.next.level + ' for a new look.')
          .fontFamily(Theme.bodyFont).fontColor(Theme.muted).fontSize(16)
        if (!item.upgrade.next.ready) {
          Column({ space: 7 }) {
            Text('Ready in ' + item.upgrade.next.daysLeft + (item.upgrade.next.daysLeft === 1 ? ' day' : ' days'))
              .fontFamily(Theme.boldFont).fontColor(Theme.muted).fontSize(15)
            Progress({ value: item.upgrade.next.progress * 100, total: 100 }).color(Theme.sage).width('100%')
          }.padding(12).width('100%').backgroundColor(Theme.sageTint).borderRadius(14)
            .alignItems(HorizontalAlign.Start)
        } else if ((this.data?.wallet.spendable ?? 0) < item.upgrade.next.cost) {
          ActionButton({ label: 'Need ' + (item.upgrade.next.cost - (this.data?.wallet.spendable ?? 0)) +
            ' more Glimmers', active: false })
        } else {
          ActionButton({ label: 'Upgrade to level ' + item.upgrade.next.level, active: !this.state.busy,
            testId: 'upgrade-item', onAction: () => { void this.upgrade(item.id); } })
        }
      } else if (item.id !== 'record-player') {
        Text((item.upgrade?.maxLevel ?? 1) > 1 ? 'Fully upgraded' : 'This item has no upgrades.')
          .fontFamily(Theme.bodyFont).fontColor(Theme.muted).fontSize(16)
      }
      if (this.state.error) {
        Text(this.state.error).fontFamily(Theme.boldFont).fontColor(Theme.clay).fontSize(14)
      }
      Button('Not now', { type: ButtonType.Capsule }).height(44).fontFamily(Theme.boldFont)
        .fontColor(Theme.clay).backgroundColor(Color.Transparent).alignSelf(ItemAlign.Center)
        .onClick(() => this.select(''))
    }.width('100%').constraintSize({ maxWidth: 440 }).padding({ top: 24, right: 20, bottom: 24, left: 20 })
      .backgroundColor(Theme.paper).borderRadius({ topLeft: 28, topRight: 28 })
      .shadow({ radius: 16, offsetY: -3, color: '#409A4A2E' }).alignItems(HorizontalAlign.Start)
      .transition(TransitionEffect.move(TransitionEdge.BOTTOM)
        .animation({ duration: 280, curve: Curve.EaseOut }))
      .id('cabin-item-popover')
  }

  @Builder
  header() {
    Row() {
      Row({ space: 7 }) {
        Image($rawfile('cabin-mark.svg')).width(28).height(28).accessibilityLevel('no')
        Text('Charity Cabin').fontFamily(Theme.headingFont).fontSize(21).fontColor(Theme.cocoa)
      }.height(42).padding({ left: 8, right: 14 }).backgroundColor('#F2FFF7EC').borderRadius(24)
      Blank()
      if (this.data) {
        GlimmerBalance({ balance: this.data.wallet.balance })
      }
    }.width('100%').padding({ top: 12, left: 16, right: 16 })
      .position({ x: 0, y: 0 }).hitTestBehavior(HitTestMode.Transparent)
  }

  @Builder
  floatingActions() {
    Column({ space: 9 }) {
      this.navigationButton('Shop', 'shop')
      this.navigationButton('Impact', 'impact')
      this.navigationButton('Settings', 'settings')
    }.position({ right: 14, bottom: 19 }).hitTestBehavior(HitTestMode.Transparent)

    Column({ space: 12 }) {
      if ((this.state.notice && !this.selected) || this.state.error) {
        CabinToast({ message: this.state.error || this.state.notice, error: !!this.state.error })
      }
      if (this.data && this.data.wallet.claimable > 0) {
        this.collectButton(this.data.wallet.claimable)
      }
    }.constraintSize({ maxWidth: 262 }).alignItems(HorizontalAlign.Start)
      .position({ left: 16, bottom: 22 }).hitTestBehavior(HitTestMode.Transparent)
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      if (this.data) {
        CabinScene({ api: this.api, layers: this.data.layers, fullscreen: true, initialZoom: 1.32,
          interactive: true, roomVisible: this.roomVisible, showUpgradeBadges: true, spendable: this.data.wallet.spendable,
          selected: this.selected?.id ?? '', sceneAnimation: this.sceneAnimation, onSelect: (id: string) => this.select(id) })
          .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM]).id('cabin-scene')
        if (this.selected) {
          ForEach([this.selected], (item: RoomLayer) => {
            this.itemPanel(item)
          }, (item: RoomLayer) => item.id)
        } else {
          this.floatingActions()
        }
      } else {
        Column({ space: 14 }) {
          if (this.state.busy) {
            LoadingProgress().width(40).height(40).color(Theme.clay)
          } else if (this.state.error) {
            Text(this.state.error).fontFamily(Theme.bodyFont).fontColor(Theme.clay).textAlign(TextAlign.Center)
            ActionButton({ label: 'Refresh cabin', secondary: true, onAction: () => { void this.load(); } })
          }
        }.width('100%').height('100%').justifyContent(FlexAlign.Center)
          .constraintSize({ maxWidth: 300 }).padding(20)
      }
      this.header()
      if (this.flyActive) {
        ForEach(FLY_SPARKS.slice(0, this.flyCount), (spark: number) => {
          Stack() {
            Glimmer({ pixels: 22 })
          }
          .width(22).height(22)
          .position({ x: this.flyX(spark) - 11, y: this.flyY(spark) - 11 })
          .scale({ x: this.flyScale(spark), y: this.flyScale(spark) })
          .rotate({ angle: 180 * this.flyProgress(spark) })
          .opacity(this.flyOpacity(spark))
          .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
        }, (spark: number) => 'fly-' + spark)
      }
    }.width('100%').height('100%').backgroundColor(Theme.cream)
      .onAreaChange((_old: Area, area: Area) => {
        this.viewWidth = Number(area.width);
        this.viewHeight = Number(area.height);
      })
  }
}
