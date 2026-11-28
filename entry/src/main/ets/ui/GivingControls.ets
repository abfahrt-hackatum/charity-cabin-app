import { Allocation, GivingNgo } from '../models/Donor';
import { ApiClient } from '../services/ApiClient';
import { SplitEditor } from '../viewmodels/GivingSplit';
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

  build() {
    Column({ space: 14 }) {
      ForEach(this.split.values, (entry: Allocation) => {
        Column({ space: 5 }) {
          Row({ space: 10 }) {
            NgoMark({ label: this.org(entry.ngoId)?.shortName ?? entry.ngoId,
              color: this.org(entry.ngoId)?.color ?? Theme.sage, iconSize: 34,
              url: this.api.media(this.org(entry.ngoId)?.logoUrl) })
            Text(this.org(entry.ngoId)?.shortName ?? entry.ngoId)
              .layoutWeight(1).fontFamily(Theme.boldFont).fontSize(15).fontColor(Theme.cocoa)
            Text(percent(entry.percent)).fontFamily(Theme.boldFont).fontSize(16).fontColor(Theme.cocoa)
          }.width('100%')
          Slider({ value: entry.percent, min: 0, max: 100, step: 1 })
            .id('allocation-' + entry.ngoId)
            .width('100%').blockColor(Theme.clay)
            .selectedColor(Theme.clay).trackColor(Theme.border)
            .enabled(this.split.values.length > 1)
            .accessibilityText((this.org(entry.ngoId)?.shortName ?? entry.ngoId) + ' share')
            .onChange((value: number, mode: SliderChangeMode) => {
              this.split.adjust(entry.ngoId, value, mode === SliderChangeMode.End || mode === SliderChangeMode.Click);
            })
        }.width('100%')
      }, (entry: Allocation) => entry.ngoId)
    }.width('100%').padding(14).borderRadius(18).backgroundColor(Theme.paper)
      .border({ width: 1, color: Theme.border })
  }
}
