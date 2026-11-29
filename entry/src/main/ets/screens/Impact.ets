import { common } from '@kit.AbilityKit';
import { GivingSplit, ImpactData, ImpactNgo, NewsNgo, NewsPost } from '../models/Donor';
import { openWebLink } from '../platform/ExternalLink';
import { ApiClient } from '../services/ApiClient';
import { ActionButton, Feedback, PageHeader, SectionTitle } from '../ui/Controls';
import { NgoMark } from '../ui/GivingControls';
import { ImpactChart } from '../ui/ImpactChart';
import { euros, percent, Theme } from '../ui/Theme';
import { ActionState } from '../viewmodels/ActionState';

function grouped(value: number): string {
  return String(value).replace(/\B(?=(\d{3})+(?!\d))/g, ',');
}

@ComponentV2
export struct Impact {
  @Require @Param api: ApiClient;
  @Event onBack: () => void = () => {};
  @Event onSettings: () => void = () => {};
  @Event onPostcard: () => void = () => {};
  @Event onSessionExpired: () => void = () => {};
  @Local private state: ActionState = new ActionState();
  @Local private data?: ImpactData = undefined;
  @Local private filter: string = '';

  aboutToAppear(): void {
    void this.load();
  }

  private async load(): Promise<void> {
    await this.state.run(async () => {
      this.data = await this.api.get<ImpactData>('/impact');
    }, this.onSessionExpired);
  }

  private link(url: string): void {
    void this.state.run(async () => {
      await openWebLink(this.getUIContext().getHostContext() as common.UIAbilityContext, url);
    }, this.onSessionExpired);
  }

  private newPostCount(posts: NewsPost[], ngoId: string = ''): number {
    return posts.filter((post: NewsPost) => post.isNew && (!ngoId || post.ngoId === ngoId)).length;
  }

  @Builder
  newsFilter(label: string, id: string, color: string, count: number) {
    Button({ type: ButtonType.Capsule }) {
      Row({ space: 6 }) {
        if (color) {
          Circle({ width: 9, height: 9 }).fill(color)
        }
        Text(label).fontFamily(Theme.boldFont).fontSize(14)
          .fontColor(this.filter === id ? Color.White : Theme.cocoa)
        if (count > 0) {
          Text(String(count)).fontFamily(Theme.boldFont).fontSize(12).fontColor(Theme.cocoa)
            .backgroundColor('#F7D487').borderRadius(12).padding({ left: 6, right: 6, top: 2, bottom: 2 })
        }
      }.padding({ left: 13, right: 13 })
    }
    .height(44).id('news-filter-' + (id || 'all'))
    .backgroundColor(this.filter === id ? Theme.clay : Theme.paper)
    .border({ width: 1, color: this.filter === id ? Theme.clay : Theme.border })
    .accessibilityText(count > 0 ? label + ', ' + count + ' new' : label)
    .accessibilitySelected(this.filter === id)
    .onClick(() => { this.filter = id; })
  }

  private unitAmount(ngo: ImpactNgo): string {
    const count = ngo.impact?.count ?? 0;
    return ngo.unit && ngo.unit.one.startsWith('€') ? '€' + grouped(count) : grouped(count);
  }

  private unitWords(ngo: ImpactNgo): string {
    const count = ngo.impact?.count ?? 0;
    if (!ngo.unit) {
      return '';
    }
    if (ngo.unit.one.startsWith('€')) {
      return ' ' + ngo.unit.many.replace(/^€\s*/, '');
    }
    return ' ' + (count === 1 ? ngo.unit.one : ngo.unit.many);
  }

  @Builder
  organisation(ngo: ImpactNgo, past: boolean) {
    Column({ space: 8 }) {
      Row({ space: 10 }) {
        NgoMark({ label: ngo.shortName, url: this.api.media(ngo.logoUrl), color: ngo.color })
        Column({ space: 3 }) {
          Text(ngo.shortName).fontFamily(Theme.headingFont).fontSize(18).fontColor(Theme.cocoa)
          Text(euros(ngo.cents) + ' given' + (past ? ', paused' : ' so far'))
            .fontFamily(Theme.bodyFont).fontSize(14).fontColor(Theme.muted)
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      }.width('100%')
      if (ngo.unit && ngo.impact) {
        if (ngo.impact.count > 0) {
          Row({ space: 2 }) {
            Text() {
              Span('≈ ').fontSize(18).fontColor(Theme.muted)
              Span(this.unitAmount(ngo)).fontSize(24).fontColor(Theme.cocoa)
              Span(this.unitWords(ngo)).fontSize(18).fontColor(Theme.cocoa)
            }.fontFamily(Theme.headingFont).layoutWeight(1)
            if (ngo.unit.source) {
              Button({ type: ButtonType.Circle }) {
                Image($rawfile('external.svg')).width(16).height(16)
              }
              .width(30).height(30).backgroundColor(Color.Transparent)
              .accessibilityText('Source of this estimate')
              .onClick(() => this.link(ngo.unit?.source ?? ''))
            }
          }.width('100%')
        } else {
          Text('Your first ' + ngo.unit.one + ' is on its way')
            .fontFamily(Theme.headingFont).fontSize(18).fontColor(Theme.cocoa)
          if (!past) {
            Progress({ value: ngo.impact.progress * 100, total: 100 })
              .width('100%').height(12).color(ngo.color).backgroundColor(Theme.sand)
              .accessibilityText(Math.round(ngo.impact.progress * 100) + '% funded toward first ' + ngo.unit.one)
          }
        }
      } else if (ngo.months > 0) {
        Text(ngo.months + (ngo.months === 1 ? ' month' : ' months') + ' of steady, plannable income')
          .fontFamily(Theme.bodyFont).fontSize(14).fontColor(Theme.muted)
      }
    }.width('100%').padding(16).alignItems(HorizontalAlign.Start)
      .opacity(past ? 0.8 : 1)
      .borderRadius(16).border({ width: 1, color: Theme.border }).backgroundColor(Theme.paper)
  }

  @Builder
  newsItem(post: NewsPost) {
    Column({ space: 10 }) {
      Row({ space: 8 }) {
        NgoMark({ label: post.ngoName, color: post.ngoColor, iconSize: 32, url: this.api.media(post.ngoLogo) })
        Text(post.ngoName).fontFamily(Theme.boldFont).fontSize(14).fontColor(Theme.cocoa).layoutWeight(1)
        if (post.isNew) {
          Text('New').fontFamily(Theme.boldFont).fontSize(13).fontColor(Theme.sage)
        }
        Text(new Date(post.createdAt).toLocaleDateString()).fontFamily(Theme.bodyFont).fontSize(13).fontColor(Theme.muted)
      }.width('100%')
      Text(post.title).fontFamily(Theme.headingFont).fontSize(21).fontColor(Theme.cocoa)
      if (this.api.media(post.imageUrl)) {
        Image(this.api.media(post.imageUrl)).width('100%').height(150)
          .objectFit(ImageFit.Cover).borderRadius(11).accessibilityText('Photo from ' + post.ngoName)
      }
      Text(post.body).fontFamily(Theme.bodyFont).fontSize(15).fontColor(Theme.cocoa).width('100%')
    }.width('100%').padding(14).alignItems(HorizontalAlign.Start)
      .borderRadius(16).border({ width: post.isNew ? 2 : 1, color: post.isNew ? '#E9B95F' : Theme.border })
      .backgroundColor(Theme.paper)
  }

  @Builder
  news(data: ImpactData) {
    Row({ space: 8 }) {
      Text('News from your organisations').fontFamily(Theme.headingFont).fontSize(22)
        .fontColor(Theme.cocoa).layoutWeight(1)
      if (this.newPostCount(data.news) > 0) {
        Text(this.newPostCount(data.news) + ' new').fontFamily(Theme.boldFont).fontSize(13)
          .fontColor(Color.White).backgroundColor(Theme.clay).borderRadius(16)
          .padding({ left: 9, right: 9, top: 5, bottom: 5 })
      }
    }.width('100%')
    if (data.newsNgos.length > 1) {
      Scroll() {
        Row({ space: 8 }) {
          this.newsFilter('All', '', '', this.newPostCount(data.news))
          ForEach(data.newsNgos, (ngo: NewsNgo) => {
            this.newsFilter(ngo.shortName, ngo.id, ngo.color, this.newPostCount(data.news, ngo.id))
          }, (ngo: NewsNgo) => ngo.id)
        }
      }.width('100%').scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off)
    }
    if (data.news.length > 0) {
      ForEach(data.news.filter((post: NewsPost) => !this.filter || post.ngoId === this.filter),
        (post: NewsPost) => { this.newsItem(post) }, (post: NewsPost) => post.id)
    } else {
      Text('Updates from the organisations you support will appear here.')
        .fontFamily(Theme.bodyFont).fontSize(15).fontColor(Theme.muted)
    }
  }

  @Builder
  splitBar(split: GivingSplit[]) {
    Row({ space: 2 }) {
      ForEach(split, (entry: GivingSplit) => {
        Row().layoutWeight(entry.cents).height(16).backgroundColor(entry.color)
      }, (entry: GivingSplit) => 'split-bar-' + entry.id)
    }.width('100%').height(16).borderRadius(8).clip(true)
  }

  @Builder
  body(data: ImpactData) {
    Column({ space: 10 }) {
      Text('Supporter for ' + data.monthsGiving + (data.monthsGiving === 1 ? ' month' : ' months'))
        .fontFamily(Theme.bodyFont).fontSize(15).fontColor(Theme.muted)
      Text(euros(data.totalCents) + ' given')
        .fontFamily(Theme.headingFont).fontSize(35).fontColor(Theme.cocoa).id('impact-total')
      if (data.history.length > 0) {
        ImpactChart({ history: data.history, orgs: [...data.current, ...data.past] })
      } else {
        Text('Your giving history will appear here after the first gift.')
          .fontFamily(Theme.bodyFont).fontSize(15).fontColor(Theme.muted)
      }
    }.width('100%').padding(16).alignItems(HorizontalAlign.Start)
      .borderRadius(19).border({ width: 1, color: Theme.border }).backgroundColor(Theme.paper)

    SectionTitle({ title: 'Your monthly donation' })
    Column({ space: 10 }) {
      Row({ space: 8 }) {
        Row() {
          Text(euros(data.monthlyAmount * 100))
            .fontFamily(Theme.headingFont).fontSize(24).fontColor(Theme.cocoa)
          Text(' / month').fontFamily(Theme.bodyFont).fontSize(15).fontColor(Theme.muted)
        }.layoutWeight(1).alignItems(VerticalAlign.Bottom)
        if (data.nextGiftInDays !== null) {
          Row({ space: 4 }) {
            Image($rawfile('calendar.svg')).width(16).height(16)
            Text('next in ' + data.nextGiftInDays + (data.nextGiftInDays === 1 ? ' day' : ' days'))
              .fontFamily(Theme.bodyFont).fontSize(14).fontColor(Theme.muted)
          }.alignItems(VerticalAlign.Center)
        }
      }.width('100%')
      this.splitBar(data.split)
      ForEach(data.split, (entry: GivingSplit) => {
        Row({ space: 8 }) {
          Circle({ width: 12, height: 12 }).fill(entry.color)
          Text(entry.shortName).fontFamily(Theme.boldFont).fontSize(14).fontColor(Theme.cocoa).layoutWeight(1)
          Text(euros(entry.cents)).fontFamily(Theme.boldFont).fontSize(14).fontColor(Theme.cocoa)
          Text(percent(data.monthlyAmount ? entry.cents / data.monthlyAmount : 0))
            .width(46).textAlign(TextAlign.End)
            .fontFamily(Theme.bodyFont).fontSize(14).fontColor(Theme.muted)
        }.width('100%')
      }, (entry: GivingSplit) => 'split-' + entry.id)
      Button('Change amount or split ›')
        .height(40).padding({ left: 0, right: 0 })
        .fontFamily(Theme.boldFont).fontSize(14).fontColor(Theme.clay)
        .backgroundColor(Color.Transparent)
        .alignSelf(ItemAlign.Start)
        .onClick(() => this.onSettings())
    }.width('100%').padding(16).alignItems(HorizontalAlign.Start)
      .borderRadius(19).border({ width: 1, color: Theme.border }).backgroundColor(Theme.paper)

    SectionTitle({ title: 'What your donation does' })
    ForEach(data.current, (ngo: ImpactNgo) => { this.organisation(ngo, false) }, (ngo: ImpactNgo) => ngo.id)
    if (data.current.length) {
      Text('≈ values are estimates based on figures each organisation publishes.')
        .fontFamily(Theme.bodyFont).fontSize(12).fontColor(Theme.muted)
        .padding({ left: 4, right: 4 })
    }
    if (data.past.length) {
      SectionTitle({ title: 'Previously supported' })
      ForEach(data.past, (ngo: ImpactNgo) => { this.organisation(ngo, true) }, (ngo: ImpactNgo) => ngo.id)
    }

    this.news(data)
  }

  build() {
    Column() {
      PageHeader({ label: 'Your impact', onBack: () => this.onBack(),
        actionLabel: 'Share your impact', onAction: () => this.onPostcard() })
      Scroll() {
        Column({ space: 14 }) {
          Feedback({ busy: this.state.busy, error: this.state.error })
          if (this.data) {
            this.body(this.data)
          } else if (this.state.error) {
            ActionButton({ label: 'Try again', secondary: true, onAction: () => { void this.load(); } })
          }
        }.width('100%').constraintSize({ maxWidth: 560 }).alignItems(HorizontalAlign.Start)
          .padding({ left: 18, right: 18, top: 12, bottom: 24 })
      }.width('100%').layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
    }.width('100%').height('100%').backgroundColor(Theme.cream)
  }
}
