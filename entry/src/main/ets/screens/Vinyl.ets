import { http } from '@kit.NetworkKit';
import { EmptyBody, Playing, Vinyl as VinylEntry, VinylArt, VinylPurchase, VinylShelf, Wallet } from '../models/Donor';
import { ApiClient } from '../services/ApiClient';
import { ActionButton, Feedback, Glimmer, GlimmerBalance, PageHeader, SectionTitle } from '../ui/Controls';
import { NgoMark } from '../ui/GivingControls';
import { glimmerCount, MarketPager } from '../ui/shop/MarketControls';
import { Theme } from '../ui/Theme';
import { ActionState } from '../viewmodels/ActionState';

interface PlayerData extends VinylShelf {
  wallet: Wallet;
}

@ComponentV2
export struct Vinyl {
  @Require @Param api: ApiClient;
  @Event onBack: () => void = () => {};
  @Event onPlayed: (note: string) => void = (_: string) => {};
  @Event onSessionExpired: () => void = () => {};
  @Local private state: ActionState = new ActionState();
  @Local private data: PlayerData | undefined = undefined;
  @Local private selected: VinylEntry | undefined = undefined;
  @Local private collectionOpen: boolean = false;
  @Local private recordIndex: number = 0;
  @Local private fresh: string = '';
  private recordsSwiper: SwiperController = new SwiperController();

  aboutToAppear(): void {
    void this.load();
  }

  private goToRecord(index: number): void {
    const count = this.data?.store.length ?? 0;
    if (index < 0 || index >= count) {
      return;
    }
    this.recordIndex = index;
    this.recordsSwiper.changeIndex(index, true);
  }

  private async load(): Promise<void> {
    await this.state.run(async () => {
      const data = await this.api.get<PlayerData>('/record-player');
      if (!this.data && data.collection.length > 0 && data.store.length === 0) {
        this.collectionOpen = true;
      }
      this.data = data;
      this.recordIndex = Math.min(this.recordIndex, Math.max(0, data.store.length - 1));
    }, this.onSessionExpired);
  }

  private select(entry?: VinylEntry): void {
    this.state.error = '';
    this.state.notice = '';
    this.selected = entry;
  }

  private currentRecord(): VinylEntry | undefined {
    return this.data?.collection.find((entry: VinylEntry) => entry.id === this.data?.onPlayer);
  }

  private owns(id: string): boolean {
    return this.data?.collection.some((entry: VinylEntry) => entry.id === id) ?? false;
  }

  private async buy(entry: VinylEntry): Promise<void> {
    await this.state.run(async () => {
      const body: EmptyBody = {};
      const result = await this.api.send<VinylPurchase>('/record-player/vinyls/' + encodeURIComponent(entry.id) + '/purchase',
        http.RequestMethod.POST, body);
      this.selected = undefined;
      this.collectionOpen = true;
      this.fresh = result.bought;
      this.data = undefined;
      this.data = await this.api.get<PlayerData>('/record-player');
      this.recordIndex = Math.min(this.recordIndex, Math.max(0, this.data.store.length - 1));
      this.state.notice = entry.title + ' is now in My vinyls.';
    }, this.onSessionExpired);
  }

  private async setPlaying(entry?: VinylEntry): Promise<void> {
    await this.state.run(async () => {
      const body: Playing = { vinylId: entry?.id ?? null };
      await this.api.send<Playing>('/record-player/playing', http.RequestMethod.PUT, body);
      if (entry) {
        this.onPlayed(entry.title + ' is now spinning in your cabin.');
      } else if (this.data) {
        this.selected = undefined;
        this.data = undefined;
        this.data = await this.api.get<PlayerData>('/record-player');
        this.state.notice = 'The record player is quiet now.';
      }
    }, this.onSessionExpired);
  }

  @Builder
  nowPlaying(entry?: VinylEntry) {
    Row({ space: 14 }) {
      Column() {
        RecordDisc({ api: this.api, record: entry, spinning: entry !== undefined }).width(104).height(104)
      }.width(116).height(116).justifyContent(FlexAlign.Center).borderRadius(58).backgroundColor(Theme.sand)
      Column({ space: 5 }) {
        if (entry) {
          Text('Now spinning').fontFamily(Theme.boldFont).fontColor(Theme.sage).fontSize(13)
          Text(entry.title).fontFamily(Theme.headingFont).fontColor(Theme.cocoa).fontSize(22)
          Text('by ' + entry.ngoName).fontFamily(Theme.bodyFont).fontColor(Theme.muted).fontSize(14)
          Button('Take it off the player').height(46).backgroundColor(Theme.sand).fontColor(Theme.clayShadow)
            .fontFamily(Theme.boldFont).fontSize(13).enabled(!this.state.busy).id('stop-playing')
            .onClick(() => { void this.setPlaying(); })
        } else {
          SectionTitle({ title: 'The player is quiet',
            description: 'Put a record from My vinyls on the player and see it in your cabin.' })
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
    }.width('100%').padding(12).borderRadius(20).backgroundColor(Theme.paper)
      .border({ width: 1, color: Theme.border }).id('now-playing')
  }

  @Builder
  shelfTab(label: string, collection: boolean, id: string) {
    Button(label, { type: ButtonType.Capsule })
      .height(46).layoutWeight(1).fontSize(15).fontFamily(Theme.boldFont).id(id)
      .backgroundColor(this.collectionOpen === collection ? Theme.cocoa : Theme.paper)
      .fontColor(this.collectionOpen === collection ? Theme.paper : Theme.cocoa)
      .onClick(() => { this.collectionOpen = collection; this.select(); })
  }

  @Builder
  recordCard(entry: VinylEntry, owned: boolean, balance: number) {
    Column({ space: 10 }) {
      RecordSleeve({ api: this.api, record: entry })
        .width('100%').height(146)
      Row({ space: 8 }) {
        SectionTitle({ title: entry.title, description: entry.ngoName }).layoutWeight(1)
        if (!owned) {
          Row({ space: 6 }) {
            Glimmer({ pixels: 16, muted: entry.price > balance })
            Text(String(entry.price)).fontFamily(Theme.boldFont).fontColor(Theme.sage).fontSize(16)
          }.accessibilityText(glimmerCount(entry.price))
        }
      }.width('100%')
      Text(entry.description).fontFamily(Theme.bodyFont).fontColor(Theme.muted).fontSize(14)
      if (!owned && balance < entry.price) {
        Text('Need ' + glimmerCount(entry.price - balance) + ' more')
          .fontFamily(Theme.boldFont).fontColor(Theme.muted).fontSize(13)
      }
      ActionButton({ label: owned ? (this.data?.onPlayer === entry.id ? 'On the player' : 'View vinyl') : 'Buy vinyl',
        secondary: owned || balance < entry.price, testId: 'vinyl-' + entry.id, onAction: () => this.select(entry) })
    }.width('100%').padding(12).borderRadius(18).backgroundColor(Theme.paper)
      .border({ width: this.fresh === entry.id ? 2 : 1, color: this.fresh === entry.id ? Theme.sage : Theme.border })
      .alignItems(HorizontalAlign.Start)
  }

  @Builder
  details(entry: VinylEntry, balance: number) {
    Column({ space: 11 }) {
      RecordSleeve({ api: this.api, record: entry }).width('100%').height(132)
      SectionTitle({ title: entry.title, description: entry.description })
      Text(entry.ngoName + ' vinyl').fontFamily(Theme.boldFont).fontColor(Theme.sage).fontSize(15)
      if (this.owns(entry.id)) {
        if (entry.id === this.data?.onPlayer) {
          ActionButton({ label: 'Take it off the player', testId: 'remove-vinyl', secondary: true, active: !this.state.busy,
            onAction: () => { void this.setPlaying(); } })
        } else {
          ActionButton({ label: 'Put on the player', testId: 'put-on-player', active: !this.state.busy,
            onAction: () => { void this.setPlaying(entry); } })
        }
      } else if (balance < entry.price) {
        ActionButton({ label: 'Need ' + glimmerCount(entry.price - balance) + ' more', active: false })
      } else {
        Text(glimmerCount(balance - entry.price) + ' available to spend after buying.')
          .fontFamily(Theme.bodyFont).fontColor(Theme.sage).fontSize(14)
        ActionButton({ label: 'Buy for ' + glimmerCount(entry.price), testId: 'confirm-vinyl-purchase', active: !this.state.busy,
          onAction: () => { void this.buy(entry); } })
      }
      ActionButton({ label: 'Not now', secondary: true, onAction: () => this.select() })
    }.width('100%').padding(14).borderRadius(20).backgroundColor(Theme.paper)
      .border({ width: 1, color: Theme.border }).alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      PageHeader({ label: 'Vinyls', onBack: () => { if (this.selected) { this.select(); } else { this.onBack(); } } })
      Scroll() {
        Column({ space: 13 }) {
          Feedback({ busy: this.state.busy, error: this.state.error, notice: this.state.notice })
          if (this.state.error) {
            ActionButton({ label: 'Refresh vinyls', secondary: true, onAction: () => { void this.load(); } })
          }
          if (this.data) {
            Row({ space: 10 }) {
              SectionTitle({ title: 'Record player' }).layoutWeight(1)
              GlimmerBalance({ balance: this.data.wallet.spendable })
            }.width('100%')
            this.nowPlaying(this.currentRecord())
            if (this.selected) {
              this.details(this.selected, this.data.wallet.spendable)
            } else {
              Row({ space: 8 }) {
                this.shelfTab('Vinyl store', false, 'vinyl-store')
                this.shelfTab(this.data.collection.length ? 'My vinyls (' + this.data.collection.length + ')' : 'My vinyls',
                  true, 'vinyl-collection')
              }.width('100%')
              if (this.collectionOpen) {
                if (this.data.collection.length === 0) {
                  SectionTitle({ title: 'Your collection is empty', description: 'Vinyls you buy are ready to play here.' })
                  ActionButton({ label: 'Browse the vinyl store', secondary: true, onAction: () => { this.collectionOpen = false; } })
                } else {
                  ForEach(this.data.collection, (entry: VinylEntry) => this.recordCard(entry, true, 0),
                    (entry: VinylEntry) => entry.id)
                }
              } else {
                Text('Records from the NGOs you support.').fontFamily(Theme.bodyFont).fontColor(Theme.muted).fontSize(15)
                if (this.data.wallet.claimable > 0) {
                  Text('Includes ' + glimmerCount(this.data.wallet.claimable) + ' that are collected only if needed.')
                    .fontFamily(Theme.bodyFont).fontColor(Theme.muted).fontSize(14)
                }
                if (this.data.store.length === 0) {
                  SectionTitle({ title: this.data.collection.length ? 'You have them all!' : 'No vinyls yet',
                    description: this.data.collection.length ? 'You own the vinyl of every NGO you support.' :
                      'Each NGO you support brings its own vinyl.' })
                } else {
                  Swiper(this.recordsSwiper) {
                    ForEach(this.data.store, (entry: VinylEntry) => {
                      this.recordCard(entry, false, this.data?.wallet.spendable ?? 0)
                    }, (entry: VinylEntry) => entry.id)
                  }.width('100%').indicator(false).loop(false)
                    .onChange((index: number) => { this.recordIndex = index; }).id('vinyl-offers')
                  MarketPager({ label: 'record', current: this.recordIndex, count: this.data.store.length,
                    onChange: (index: number) => { this.goToRecord(index); } })
                }
              }
            }
          }
        }.width('100%').constraintSize({ maxWidth: 560 }).alignItems(HorizontalAlign.Start)
          .padding({ top: 6, left: 18, right: 18, bottom: 26 })
      }.width('100%').layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
    }.width('100%').height('100%').backgroundColor(Theme.cream).id('vinyl-page')
  }
}

@ComponentV2
struct RecordDisc {
  @Require @Param api: ApiClient;
  @Param record: VinylArt | undefined = undefined;
  @Param spinning: boolean = false;
  @Local private rotation: number = 0;
  private animationDelay: number = -1;

  aboutToAppear(): void {
    this.syncAnimation();
  }

  aboutToDisappear(): void {
    clearTimeout(this.animationDelay);
  }

  @Monitor('spinning')
  syncAnimation(): void {
    clearTimeout(this.animationDelay);
    this.rotation = 0;
    if (this.spinning) {
      this.animationDelay = setTimeout(() => {
        this.getUIContext().animateTo({ duration: 4000, curve: Curve.Linear, iterations: -1 }, () => { this.rotation = 360; });
      }, 40);
    }
  }

  build() {
    Stack() {
      if (this.record) {
        Circle().width('100%').height('100%').fill(Theme.cocoa)
        Circle().width('87%').height('87%').fill(Color.Transparent).stroke('#68483A').strokeWidth(1.1)
        Circle().width('74%').height('74%').fill(Color.Transparent).stroke('#68483A').strokeWidth(1.1)
        Circle().width('61%').height('61%').fill(Color.Transparent).stroke('#68483A').strokeWidth(1.1)
        Circle().width('46%').height('46%').fill(this.record.color)
        NgoMark({ label: this.record.ngoName, color: this.record.color, iconSize: 24,
          url: this.api.media(this.record.logoUrl) })
        Circle().width('3.2%').height('3.2%').fill('#C99D71').position({ x: '75%', y: '19%' })
      } else {
        Circle().width('100%').height('100%').fill('#F9ECD9').stroke('#C99D71').strokeWidth(1.5)
          .strokeDashArray([4, 4])
        Circle().width('5%').height('5%').fill('#C99D71')
      }
    }.width('100%').height('100%').rotate({ angle: this.rotation }).accessibilityLevel('no')
  }
}

@ComponentV2
struct RecordSleeve {
  @Require @Param api: ApiClient;
  @Require @Param record: VinylArt;

  build() {
    Stack() {
      Row() {
        Stack() {
          RecordDisc({ api: this.api, record: this.record })
        }.width(115).height(115)
      }.width('100%').height('100%').justifyContent(FlexAlign.Center).translate({ x: 43 })
      Column({ space: 8 }) {
        NgoMark({ label: this.record.ngoName, color: this.record.color, iconSize: 44,
          url: this.api.media(this.record.logoUrl) })
        Text(this.record.ngoName).fontFamily(Theme.boldFont).fontSize(12).fontColor(Color.White)
          .padding({ left: 5, right: 5 }).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width(96).height(96).borderRadius(8).backgroundColor(this.record.color)
      .shadow({ radius: 6, offsetY: 3, color: '#42281718' }).justifyContent(FlexAlign.Center).translate({ x: -27 })
    }.width('100%').height('100%').borderRadius(14).backgroundColor('#F8E6D1').clip(true).accessibilityLevel('no')
  }
}
