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

  private indexes(): number[] {
    const out: number[] = [];
    for (let index = 0; index < this.count; index++) {
      out.push(index);
    }
    return out;
  }

  @Builder
  dot(index: number) {
    Row()
      .width(index === this.current ? 24 : 10)
      .height(10)
      .borderRadius(5)
      .backgroundColor(index === this.current ? Theme.clay : '#D8BFA6')
      .accessibilityText('Show ' + this.label + ' ' + (index + 1))
      .accessibilitySelected(index === this.current)
      .onClick(() => this.onChange(index))
  }

  build() {
    if (this.count > 1) {
      Row({ space: 16 }) {
        Button({ type: ButtonType.Circle }) {
          Image($rawfile('back.svg')).width(18).height(18)
        }
        .id(this.label + '-previous')
        .width(40).height(40)
        .backgroundColor(Theme.paper)
        .border({ width: 2, color: Theme.border })
        .enabled(this.current > 0)
        .opacity(this.current > 0 ? 1 : 0.3)
        .accessibilityText('Previous ' + this.label)
        .onClick(() => this.onChange(this.current - 1))
        Row({ space: 8 }) {
          ForEach(this.indexes(), (index: number) => {
            this.dot(index)
          }, (index: number) => this.label + '-dot-' + index + (index === this.current ? '-on' : ''))
        }
        Button({ type: ButtonType.Circle }) {
          Image($rawfile('next.svg')).width(18).height(18)
        }
        .id(this.label + '-next')
        .width(40).height(40)
        .backgroundColor(Theme.paper)
        .border({ width: 2, color: Theme.border })
        .enabled(this.current + 1 < this.count)
        .opacity(this.current + 1 < this.count ? 1 : 0.3)
        .accessibilityText('Next ' + this.label)
        .onClick(() => this.onChange(this.current + 1))
      }.width('100%').justifyContent(FlexAlign.Center)
    }
  }
}
