import { http } from '@kit.NetworkKit';
import { CollectResult, EmptyBody, RoomData, RoomLayer, UpgradeResult } from '../models/Donor';
import { ApiClient } from '../services/ApiClient';
import { CabinScene } from '../ui/CabinScene';
import { ActionButton, Feedback, GlimmerBalance, SectionTitle } from '../ui/Controls';
import { NgoMark } from '../ui/GivingControls';
import { Theme } from '../ui/Theme';
import { ActionState } from '../viewmodels/ActionState';

@ComponentV2
export struct Cabin {
  @Require @Param api: ApiClient;
  @Require @Param name: string;
  @Param revision: number = 0;
  @Param returnNote: string = '';
  @Event onNavigate: (route: string, parameter: string) => void = (_: string, __: string) => {};
  @Event onSessionExpired: () => void = () => {};
  @Local private state: ActionState = new ActionState();
  @Local private data: RoomData | undefined = undefined;
  @Local private selected: RoomLayer | undefined = undefined;

  aboutToAppear(): void {
    void this.load();
  }

  @Monitor('revision')
  refresh(): void {
    this.selected = undefined;
    void this.load();
  }

  private async load(): Promise<void> {
    await this.state.run(async () => {
      this.data = await this.api.get<RoomData>('/room');
      this.state.notice = this.returnNote;
    }, this.onSessionExpired);
  }

  private select(id: string): void {
    this.state.error = '';
    this.selected = this.selected?.id === id ? undefined : this.data?.layers.find((layer: RoomLayer) => layer.id === id);
  }

  private async collect(): Promise<void> {
    await this.state.run(async () => {
      const body: EmptyBody = {};
      const result = await this.api.send<CollectResult>('/room/collect', http.RequestMethod.POST, body);
      this.data = await this.api.get<RoomData>('/room');
      this.state.notice = result.collected > 0 ? 'Collected ' + result.collected + ' Glimmers.' : 'Everything is collected.';
    }, this.onSessionExpired);
  }

  private async upgrade(id: string): Promise<void> {
    await this.state.run(async () => {
      const body: EmptyBody = {};
      const result = await this.api.send<UpgradeResult>('/room/items/' + encodeURIComponent(id) + '/upgrade',
        http.RequestMethod.POST, body);
      this.selected = undefined;
      this.data = await this.api.get<RoomData>('/room');
      this.state.notice = result.name + ' reached level ' + result.level + '.';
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
        Text('✦ ' + count).fontFamily(Theme.boldFont).fontSize(16).fontColor(Color.White)
      }
    }
    .id('collect-glimmers')
    .width(224).height(54)
    .padding({ left: 18, right: 18 })
    .backgroundColor(Theme.clay)
    .shadow({ radius: 0, offsetY: 4, color: Theme.clayShadow })
    .enabled(!this.state.busy)
    .opacity(this.state.busy ? 0.6 : 1)
    .onClick(() => { void this.collect(); })
  }

  @Builder
  itemPanel(item: RoomLayer) {
    Column({ space: 12 }) {
      Row({ space: 12 }) {
        SectionTitle({ title: item.name, description: item.upgrade ? 'Level ' + item.upgrade.level + ' of ' + item.upgrade.maxLevel : '' })
          .layoutWeight(1)
        Button('Close').height(44).fontFamily(Theme.boldFont).fontColor(Theme.clay)
          .backgroundColor(Color.Transparent).onClick(() => { this.selected = undefined; })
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
        if (!item.upgrade.next.ready) {
          Text('Ready in ' + item.upgrade.next.daysLeft + (item.upgrade.next.daysLeft === 1 ? ' day' : ' days'))
            .fontFamily(Theme.boldFont).fontColor(Theme.muted).fontSize(15)
          Progress({ value: item.upgrade.next.progress * 100, total: 100 }).color(Theme.sage).width('100%')
        } else if ((this.data?.wallet.spendable ?? 0) < item.upgrade.next.cost) {
          Text('Need ' + (item.upgrade.next.cost - (this.data?.wallet.spendable ?? 0)) + ' more Glimmers')
            .fontFamily(Theme.bodyFont).fontColor(Theme.muted).fontSize(15)
        } else {
          ActionButton({ label: 'Upgrade for ' + item.upgrade.next.cost + ' Glimmers', active: !this.state.busy,
            testId: 'upgrade-item', onAction: () => { void this.upgrade(item.id); } })
        }
      }
    }.width('100%').padding(16).backgroundColor(Theme.paper).borderRadius(20)
      .border({ width: 1, color: Theme.border }).alignItems(HorizontalAlign.Start)
  }

  build() {
    Scroll() {
      Column({ space: 15 }) {
        Row({ space: 8 }) {
          Image($rawfile('cabin-mark.svg')).width(32).height(32).accessibilityText('Charity Cabin logo')
          Text('Charity Cabin').fontFamily(Theme.headingFont).fontSize(25).fontColor(Theme.cocoa).layoutWeight(1)
          if (this.data) {
            GlimmerBalance({ balance: this.data.wallet.balance })
          }
        }.width('100%')
        Feedback({ busy: this.state.busy, error: this.state.error, notice: this.state.notice })
        if (this.data) {
          Stack({ alignContent: Alignment.BottomEnd }) {
            CabinScene({ api: this.api, layers: this.data.layers, interactive: true, showUpgradeBadges: true,
              spendable: this.data.wallet.spendable, selected: this.selected?.id ?? '',
              onSelect: (id: string) => this.select(id) })
            Column({ space: 8 }) {
              this.navigationButton('Shop', 'shop')
              this.navigationButton('Impact', 'impact')
              this.navigationButton('Settings', 'settings')
            }.margin({ right: 12, bottom: 13 })
          }
          .width('100%').aspectRatio(0.96).backgroundColor('#FAEBDA').borderRadius(24).clip(true)
          .border({ width: 1, color: Theme.border }).id('cabin-scene')

          if (this.selected) {
            this.itemPanel(this.selected)
          } else {
            SectionTitle({ title: this.name + '’s cabin',
              description: this.data.wallet.claimable ? 'Your Glimmers are ready to collect.' : 'Glimmers arrive with your monthly gift.' })
            if (this.data.wallet.claimable > 0) {
              Stack() {
                this.collectButton(this.data.wallet.claimable)
              }.width('100%').height(58)
            } else {
              Text('All Glimmers collected').fontFamily(Theme.boldFont).fontSize(15).fontColor(Theme.sage)
                .id('glimmers-empty')
            }
          }
        }
        if (this.state.error) {
          ActionButton({ label: 'Refresh cabin', secondary: true, onAction: () => { void this.load(); } })
        }
      }.width('100%').constraintSize({ maxWidth: 560 })
        .padding({ top: 14, right: 17, bottom: 22, left: 17 }).alignItems(HorizontalAlign.Start)
      }
    .width('100%').height('100%').align(Alignment.Top).scrollBar(BarState.Off).backgroundColor(Theme.cream)
  }
}
