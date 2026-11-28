import { Theme } from '../Theme';

export function glimmerCount(value: number): string {
  return value + (value === 1 ? ' Glimmer' : ' Glimmers');
}

@ComponentV2
export struct MarketPager {
  @Require @Param current: number;
  @Require @Param count: number;
  @Require @Param label: string;
  @Event onChange: (index: number) => void = (_: number) => {};

  @Builder
  arrow(text: string, label: string, index: number, id: string) {
    Button(text, { type: ButtonType.Circle })
      .id(id)
      .width(46).height(46)
      .fontSize(28).fontColor(Theme.cocoa)
      .backgroundColor(Theme.paper).border({ width: 1, color: Theme.border })
      .enabled(index >= 0 && index < this.count)
      .opacity(index >= 0 && index < this.count ? 1 : 0.42)
      .accessibilityText(label)
      .onClick(() => this.onChange(index))
  }

  build() {
    if (this.count > 1) {
      Row({ space: 12 }) {
        this.arrow('‹', 'Previous ' + this.label, this.current - 1, this.label + '-previous')
        Text((this.current + 1) + ' of ' + this.count)
          .layoutWeight(1).textAlign(TextAlign.Center)
          .fontFamily(Theme.boldFont).fontSize(14).fontColor(Theme.muted)
          .accessibilityText(this.label + ' ' + (this.current + 1) + ' of ' + this.count)
        this.arrow('›', 'Next ' + this.label, this.current + 1, this.label + '-next')
      }.width('100%')
    }
  }
}
