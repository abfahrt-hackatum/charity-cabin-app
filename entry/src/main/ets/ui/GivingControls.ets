import { Allocation, GivingNgo } from '../models/Donor';
import { ApiClient } from '../services/ApiClient';
import { equalSplit, SplitEditor } from '../viewmodels/GivingSplit';
import { percent, Theme } from './Theme';

@ComponentV2
export struct NgoMark {
  @Require @Param label: string;
  @Param color: string = Theme.sage;
  @Param url: string = '';
  @Param iconSize: number = 44;

  build() {
    Stack() {
      Text(this.label.slice(0, 2).toUpperCase())
        .fontFamily(Theme.boldFont).fontSize(13).fontColor(Theme.cocoa)
      if (this.url) {
        Image(this.url).width('100%').height('100%').objectFit(ImageFit.Contain)
          .padding(4).backgroundColor(Color.White)
      }
    }.width(this.iconSize).height(this.iconSize).borderRadius(10).clip(true)
      .border({ width: 1, color: this.color }).backgroundColor(Theme.sageTint)
      .accessibilityLevel('no')
  }
}

@ComponentV2
export struct AllocationSliders {
  @Require @Param orgs: GivingNgo[];
  @Require @Param split: SplitEditor;
  @Require @Param api: ApiClient;

  private org(id: string): GivingNgo | undefined {
    return this.orgs.find((entry: GivingNgo) => entry.id === id);
  }

  private value(id: string): number {
    return this.split.values.find((row: Allocation) => row.ngoId === id)?.percent ?? 0;
  }

  @Computed
  get stops(): number[] {
    const even: number[] = [];
    const count = this.split.values.length;
    for (let i = 1; i < count; i++) even.push(i * 100 / count);
    const result = [...even];
    for (let n = 0; n <= 100; n += 5) {
      if (!even.some((v: number) => Math.abs(n - v) <= 2)) result.push(n);
    }
    return result.sort((a: number, b: number) => a - b);
  }

  private stopIndex(id: string): number {
    const current = this.value(id);
    return this.stops.reduce((best: number, n: number, i: number) =>
      Math.abs(n - current) < Math.abs(this.stops[best] - current) ? i : best, 0);
  }

  build() {
    Column({ space: 14 }) {
      Row() {
        ForEach(this.split.values, (entry: Allocation) => {
          if (this.value(entry.ngoId) > 0) {
            Blank().height(25).layoutWeight(this.value(entry.ngoId)).color(this.org(entry.ngoId)?.color ?? Theme.sage)
          }
        }, (entry: Allocation) => entry.ngoId)
      }.width('100%').height(25).borderRadius(14).clip(true)
      ForEach(this.split.values, (entry: Allocation) => {
        Column({ space: 5 }) {
          Row({ space: 10 }) {
            NgoMark({ label: this.org(entry.ngoId)?.shortName ?? entry.ngoId,
              color: this.org(entry.ngoId)?.color ?? Theme.sage, iconSize: 34,
              url: this.api.media(this.org(entry.ngoId)?.logoUrl) })
            Text(this.org(entry.ngoId)?.shortName ?? entry.ngoId)
              .layoutWeight(1).fontFamily(Theme.boldFont).fontSize(15).fontColor(Theme.cocoa)
            Text(percent(this.value(entry.ngoId))).fontFamily(Theme.boldFont).fontSize(16).fontColor(Theme.cocoa)
          }.width('100%')
          Slider({ value: this.stopIndex(entry.ngoId), min: 0, max: this.stops.length - 1, step: 1 })
            .id('allocation-' + entry.ngoId)
            .width('100%').blockColor(Theme.clay)
            .selectedColor(Theme.clay).trackColor(Theme.border)
            .enabled(this.split.values.length > 1)
            .accessibilityText((this.org(entry.ngoId)?.shortName ?? entry.ngoId) + ' share')
            .onChange((value: number, mode: SliderChangeMode) => {
              this.split.adjust(entry.ngoId, this.stops[Math.round(value)], mode === SliderChangeMode.End || mode === SliderChangeMode.Click);
            })
        }.width('100%').padding(14).borderRadius(18).backgroundColor(Theme.paper)
          .border({ width: 1, color: Theme.border })
      }, (entry: Allocation) => entry.ngoId)
      if (this.split.values.length > 1) {
        Button('Split evenly').fontColor(Theme.clay).backgroundColor(Color.Transparent)
          .onClick(() => this.split.reset(equalSplit(this.split.values.map((row: Allocation) => row.ngoId))))
      }
    }.width('100%')
  }
}
