import { http } from '@kit.NetworkKit';
import { EmptyBody, Loyalty, Offer, OfferData, PurchaseResult, Reward, RoomLayer, ShopData } from '../models/Donor';
import { ApiClient } from '../services/ApiClient';
import { CabinScene } from '../ui/CabinScene';
import { ActionButton, Feedback, Glimmer, PageHeader, SectionTitle } from '../ui/Controls';
import { NgoMark } from '../ui/GivingControls';
import { glimmerCount, MarketPager } from '../ui/shop/MarketControls';
import { Theme } from '../ui/Theme';
import { ActionState } from '../viewmodels/ActionState';

interface PreviewData extends OfferData {
  monthlyAmount?: number;
}

function months(count: number): string {
  return count + (count === 1 ? ' month' : ' months');
}

@ComponentV2
export struct Shop {
  @Require @Param api: ApiClient;
  @Event onBack: () => void = () => {};
  @Event openOffer: (id: string) => void = (_: string) => {};
  @Event onSessionExpired: () => void = () => {};
  @Local private state: ActionState = new ActionState();
  @Local private data: ShopData | undefined = undefined;
  @Local private offerIndex: number = 0;
  @Local private carouselWidth: number = 0;
  private offersSwiper: SwiperController = new SwiperController();

  aboutToAppear(): void {
    void this.load();
  }

  private goToOffer(index: number): void {
    const count = this.data?.offers.length ?? 0;
    if (index < 0 || index >= count) {
      return;
    }
    this.offerIndex = index;
    this.offersSwiper.changeIndex(index, true);
  }

  private async load(): Promise<void> {
    await this.state.run(async () => {
      this.data = await this.api.get<ShopData>('/shop');
      this.offerIndex = Math.min(this.offerIndex, Math.max(0, this.data.offers.length - 1));
    }, this.onSessionExpired);
  }

  @Builder
  rewardCard(reward: Reward) {
    Row({ space: 10 }) {
      Column() {
        ItemArtwork({ api: this.api, label: reward.name, spriteUrl: reward.url, thumbUrl: reward.thumbUrl })
      }.width(60).height(60).borderRadius(11).clip(true).backgroundColor(Theme.sand)
        .opacity(reward.loyalty.unlocked ? 1 : 0.65)
      Column({ space: 4 }) {
        Text(reward.name).fontFamily(Theme.boldFont).fontColor(Theme.cocoa).fontSize(16)
        Text(reward.loyalty.ngoName).fontFamily(Theme.bodyFont).fontColor(Theme.muted).fontSize(13)
        if (!reward.loyalty.unlocked) {
          Progress({ value: reward.loyalty.ratio * 100, total: 100 }).color(Theme.sage).width('100%')
            .accessibilityText(Math.min(reward.loyalty.months, reward.loyalty.required) + ' of ' +
              months(reward.loyalty.required))
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      if (reward.owned) {
        Text('In your cabin').fontFamily(Theme.boldFont).fontColor(Theme.sage).fontSize(12)
      } else if (reward.loyalty.unlocked) {
        Button('Unlocked', { type: ButtonType.Capsule }).fontFamily(Theme.boldFont).fontSize(12)
          .fontColor(Theme.clayShadow).backgroundColor(Theme.sand).height(46)
          .id('reward-' + reward.id).accessibilityText('Preview ' + reward.name)
          .onClick(() => this.openOffer(reward.id))
      } else {
        Text('In ' + months(reward.loyalty.remaining)).fontFamily(Theme.bodyFont).fontColor(Theme.muted).fontSize(12)
      }
    }.width('100%').padding(10).borderRadius(15).backgroundColor(Theme.paper)
      .border({ width: 1, color: Theme.border })
  }

  build() {
    Column() {
      PageHeader({ label: 'Shop', onBack: this.onBack,
        balance: this.data?.wallet.spendable ?? -1 })
      Scroll() {
        Column({ space: 13 }) {
          Feedback({ busy: this.state.busy, error: this.state.error })
          if (this.state.error) {
            ActionButton({ label: 'Retry shop', secondary: true, onAction: () => { void this.load(); } })
          }
          if (this.data) {
            Text('Today’s picks for Mochi’s cabin. When you buy one, a new item takes its place.')
              .fontFamily(Theme.bodyFont).fontColor(Theme.muted).fontSize(16)
            if (this.data.wallet.claimable > 0) {
              Text('Includes ' + this.data.wallet.claimable + ' new glimmers, collected when you buy.')
                .fontFamily(Theme.boldFont).fontColor(Theme.muted).fontSize(14)
            }
            if (this.data.offers.length === 0) {
              SectionTitle({ title: 'Your cabin is complete!',
                description: 'Keep giving to unlock more NGO exclusives.' })
            } else {
              Swiper(this.offersSwiper) {
                ForEach(this.data.offers, (item: Offer, index: number) => {
                  ShopSlide({ item: item, api: this.api, balance: this.data?.wallet.spendable ?? 0,
                    distance: Math.min(1, Math.abs(index - this.offerIndex)),
                    onOpen: (id: string) => this.openOffer(id) })
                }, (item: Offer) => item.id)
              }
              .width('100%').indicator(false).loop(false)
              .nextMargin(this.carouselWidth * 0.16).prevMargin(this.carouselWidth * 0.16)
              .onAreaChange((oldValue, newValue) => {
                const width = Number.parseFloat(newValue.width.toString());
                if (width > 0) {
                  this.carouselWidth = width;
                }
              })
              .onChange((index: number) => { this.offerIndex = index; }).id('shop-offers')
              MarketPager({ label: 'offer', current: this.offerIndex, count: this.data.offers.length,
                onChange: (index: number) => { this.goToOffer(index); } })
            }
            if (this.data.rewards.length > 0) {
              SectionTitle({ title: 'Supporter rewards', description: 'Keep giving monthly to unlock exclusive items.' })
                .margin({ top: 5 })
              ForEach(this.data.rewards, (reward: Reward) => this.rewardCard(reward), (reward: Reward) => reward.id)
            }
          }
        }.width('100%').constraintSize({ maxWidth: 560 }).alignItems(HorizontalAlign.Start)
          .padding({ top: 6, left: 18, right: 18, bottom: 26 })
      }.width('100%').layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
    }.width('100%').height('100%').backgroundColor(Theme.cream).id('shop-page')
  }
}

@ComponentV2
struct ShopSlide {
  @Require @Param item: Offer;
  @Require @Param api: ApiClient;
  @Param balance: number = 0;
  @Param distance: number = 0;
  @Event onOpen: (id: string) => void = (_: string) => {};

  build() {
    Column({ space: 11 }) {
      Stack({ alignContent: Alignment.TopStart }) {
        Column() {
          ItemArtwork({ api: this.api, label: this.item.name, spriteUrl: this.item.art.url,
            thumbUrl: this.item.thumbUrl })
        }.width('100%').height(210).justifyContent(FlexAlign.Center)
        if (this.item.loyalty) {
          Text(this.item.loyalty.ngoName + ' exclusive')
            .fontFamily(Theme.boldFont).fontSize(12).fontColor(Theme.sage)
            .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(20)
            .backgroundColor(Theme.paper).margin({ left: 10, top: 10 })
        }
      }.width('100%').borderRadius(17).clip(true).backgroundColor('#F8E6D1')
      Text(this.item.name).fontFamily(Theme.headingFont).fontSize(20).fontColor(Theme.cocoa)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      Text(this.item.description).fontFamily(Theme.bodyFont).fontSize(14).fontColor(Theme.muted)
        .lineHeight(20).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        .constraintSize({ minHeight: 40 })
      Row({ space: 6 }) {
        Glimmer({ pixels: 18, muted: this.item.price > this.balance })
        Text(glimmerCount(this.item.price) +
          (this.item.price > this.balance ? '  ·  Need ' + (this.item.price - this.balance) + ' more' : ''))
          .fontFamily(Theme.boldFont).fontSize(15).layoutWeight(1)
          .fontColor(this.item.price > this.balance ? Theme.muted : Theme.sage)
      }.width('100%')
      ActionButton({ label: 'Preview in my cabin', secondary: this.item.price > this.balance,
        testId: 'preview-' + this.item.id, onAction: () => this.onOpen(this.item.id) })
    }.width('100%').padding(13).borderRadius(22).backgroundColor(Theme.paper)
      .border({ width: 1, color: Theme.border }).alignItems(HorizontalAlign.Start).id('offer-' + this.item.id)
      .scale({ x: 1 - Math.min(1, this.distance) * 0.14, y: 1 - Math.min(1, this.distance) * 0.14 })
      .opacity(1 - Math.min(1, this.distance) * 0.45)
      .animation({ duration: 200, curve: Curve.EaseOut })
  }
}

@ComponentV2
struct ItemArtwork {
  @Require @Param api: ApiClient;
  @Require @Param label: string;
  @Require @Param spriteUrl: string;
  @Param thumbUrl: string | null = null;
  @Local private fallback: boolean = false;

  build() {
    Image(this.api.media(this.fallback ? this.spriteUrl : (this.thumbUrl ?? this.spriteUrl)))
      .width('100%').height('100%').objectFit(ImageFit.Contain).padding(8)
      .alt(this.label).onError(() => { this.fallback = true; })
  }
}

@ComponentV2
export struct OfferPreview {
  @Require @Param api: ApiClient;
  @Require @Param itemId: string;
  @Event onBack: () => void = () => {};
  @Event onPlaced: (id: string, note: string) => void = (_: string, __: string) => {};
  @Event onSessionExpired: () => void = () => {};
  @Local private state: ActionState = new ActionState();
  @Local private data: PreviewData | undefined = undefined;

  aboutToAppear(): void {
    void this.load();
  }

  private async load(): Promise<void> {
    await this.state.run(async () => {
      this.data = await this.api.get<PreviewData>('/shop/' + encodeURIComponent(this.itemId));
    }, this.onSessionExpired);
  }

  private async purchase(item: Offer): Promise<void> {
    await this.state.run(async () => {
      const body: EmptyBody = {};
      const result = await this.api.send<PurchaseResult>('/shop/' + encodeURIComponent(item.id) + '/purchase',
        http.RequestMethod.POST, body);
      this.onPlaced(result.purchased, item.name + ' is now in your cabin.');
    }, this.onSessionExpired);
  }

  private preview(item: Offer): RoomLayer | undefined {
    return item.owned ? undefined : { id: item.id, name: item.name, url: item.art.url, z: item.z, box: item.art.box };
  }

  private timing(data: PreviewData): string {
    const days = Math.ceil((data.item.price - data.wallet.spendable) * 30 / (data.monthlyAmount ?? 0));
    if (!Number.isFinite(days) || days <= 0) {
      return '';
    }
    if (days <= 1) {
      return 'At your monthly gift, you could buy it tomorrow.';
    }
    return 'At your monthly gift, you could buy it in about ' + (days < 45 ? days + ' days.' : months(Math.round(days / 30)) + '.');
  }

  @Builder
  loyalty(loyalty: Loyalty) {
    Row({ space: 10 }) {
      NgoMark({ label: loyalty.ngoName, color: loyalty.ngoColor,
        url: this.api.media(loyalty.ngoLogoUrl), iconSize: 38 })
      Column({ space: 4 }) {
        Text(loyalty.ngoName + ' exclusive').fontFamily(Theme.boldFont).fontColor(Theme.cocoa).fontSize(15)
        Text(Math.min(loyalty.months, loyalty.required) + ' of ' + months(loyalty.required))
          .fontFamily(Theme.bodyFont).fontColor(Theme.muted).fontSize(13)
        Progress({ value: loyalty.ratio * 100, total: 100 }).width('100%').color(Theme.sage)
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
    }.width('100%').padding(10).backgroundColor(Theme.sageTint).borderRadius(13)
  }

  @Builder
  actions(data: PreviewData) {
    if (data.item.owned) {
      ActionButton({ label: 'Already in your cabin', secondary: true, onAction: () => this.onPlaced('', '') })
    } else if (data.item.loyalty && !data.item.loyalty.unlocked) {
      ActionButton({ label: 'Unlocks in ' + months(data.item.loyalty.remaining), active: false })
    } else if (!data.item.available) {
      ActionButton({ label: data.parentName ? 'Needs ' + data.parentName + ' first' : 'Unavailable', active: false })
    } else if (data.wallet.spendable < data.item.price) {
      if (this.timing(data)) {
        Text(this.timing(data)).fontFamily(Theme.bodyFont).fontColor(Theme.muted).fontSize(14)
      }
      ActionButton({ label: 'Need ' + glimmerCount(data.item.price - data.wallet.spendable) + ' more', active: false })
    } else {
      Text(glimmerCount(data.wallet.spendable - data.item.price) + ' available to spend after buying.')
        .fontFamily(Theme.bodyFont).fontColor(Theme.sage).fontSize(14)
      ActionButton({ label: 'Buy and place', active: !this.state.busy, testId: 'buy-and-place',
        onAction: () => { void this.purchase(data.item); } })
    }
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      if (this.data) {
        CabinScene({ api: this.api, layers: this.data.layers, preview: this.preview(this.data.item),
          selected: this.data.item.owned ? '' : this.data.item.id, fullscreen: true, initialZoom: 1.06 })
          .height('80%').position({ x: 0, y: 0 }).id('offer-preview-cabin')
        Scroll() {
          Column({ space: 10 }) {
            Row({ space: 10 }) {
              Text(this.data.item.name).fontFamily(Theme.headingFont).fontSize(24)
                .fontColor(Theme.cocoa).layoutWeight(1)
              Row({ space: 6 }) {
                Glimmer({ pixels: 24, muted: this.data.wallet.spendable < this.data.item.price })
                Text(String(this.data.item.price)).fontFamily(Theme.headingFont).fontSize(24)
                  .fontColor(this.data.wallet.spendable < this.data.item.price ? Theme.muted : Theme.cocoa)
                  .accessibilityText(glimmerCount(this.data.item.price))
              }
            }.width('100%')
            Text(this.data.item.description).fontColor(Theme.muted).fontFamily(Theme.bodyFont).fontSize(16)
            if (this.data.item.loyalty) {
              this.loyalty(this.data.item.loyalty)
            }
            if (this.state.error) {
              Text(this.state.error).fontFamily(Theme.boldFont).fontColor(Theme.clay).fontSize(14)
            }
            this.actions(this.data)
            Button('Not now', { type: ButtonType.Capsule }).height(44).fontFamily(Theme.boldFont)
              .fontColor(Theme.clay).backgroundColor(Color.Transparent).alignSelf(ItemAlign.Center)
              .id('cancel-purchase').onClick(() => this.onBack())
          }.width('100%').padding({ top: 24, left: 20, right: 20, bottom: 24 })
            .alignItems(HorizontalAlign.Start)
        }.width('100%').constraintSize({ maxWidth: 440, maxHeight: '62%' }).scrollBar(BarState.Off)
          .align(Alignment.Top).backgroundColor(Theme.paper).borderRadius({ topLeft: 28, topRight: 28 })
          .shadow({ radius: 16, offsetY: -3, color: '#409A4A2E' })
          .transition(TransitionEffect.move(TransitionEdge.BOTTOM)
            .animation({ duration: 280, curve: Curve.EaseOut }))
          .id('offer-preview-popover')
      } else {
        Column({ space: 14 }) {
          Feedback({ busy: this.state.busy, error: this.state.error })
          if (this.state.error) {
            ActionButton({ label: 'Refresh preview', secondary: true, onAction: () => { void this.load(); } })
          }
        }.width('100%').height('100%').constraintSize({ maxWidth: 300 })
          .padding(20).justifyContent(FlexAlign.Center)
      }
      PageHeader({ label: 'Preview', onBack: this.onBack })
        .position({ x: 0, y: 0 })
    }.width('100%').height('100%').backgroundColor(Theme.cream).id('offer-preview-page')
  }
}
