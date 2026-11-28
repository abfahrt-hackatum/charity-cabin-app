import { Theme } from './Theme';

@ComponentV2
export struct ActionButton {
  @Require @Param label: string;
  @Param active: boolean = true;
  @Param secondary: boolean = false;
  @Param testId: string = '';
  @Event onAction: () => void = () => {};

  build() {
    Button(this.label, { type: ButtonType.Capsule })
      .id(this.testId)
      .width('100%')
      .constraintSize({ minHeight: 48 })
      .padding({ left: 18, right: 18, top: 10, bottom: 10 })
      .fontFamily(Theme.boldFont)
      .fontSize(16)
      .fontColor(this.secondary ? Theme.cocoa : Color.White)
      .backgroundColor(this.secondary ? Theme.paper : Theme.clay)
      .border({ width: this.secondary ? 1 : 0, color: Theme.border })
      .shadow({ radius: 0, offsetY: 3, color: this.secondary ? Theme.border : Theme.clayShadow })
      .enabled(this.active)
      .opacity(this.active ? 1 : 0.57)
      .onClick(() => this.onAction())
  }
}

@ComponentV2
export struct PageHeader {
  @Require @Param label: string;
  @Event onBack: () => void = () => {};

  build() {
    Row({ space: 12 }) {
      Button('‹', { type: ButtonType.Circle })
        .width(46)
        .height(46)
        .fontSize(32)
        .fontColor(Theme.cocoa)
        .backgroundColor(Theme.paper)
        .border({ width: 1, color: Theme.border })
        .accessibilityText('Back')
        .id('back')
        .onClick(() => this.onBack())
      Text(this.label)
        .fontFamily(Theme.headingFont)
        .fontSize(28)
        .fontColor(Theme.cocoa)
        .layoutWeight(1)
        .accessibilityLevel('yes')
    }
    .width('100%')
    .constraintSize({ maxWidth: 600 })
    .padding({ left: 18, right: 18, top: 12, bottom: 8 })
  }
}

@ComponentV2
export struct SectionTitle {
  @Require @Param title: string;
  @Param description: string = '';

  build() {
    Column({ space: 5 }) {
      Text(this.title)
        .fontFamily(Theme.headingFont)
        .fontSize(23)
        .fontColor(Theme.cocoa)
      if (this.description) {
        Text(this.description).fontFamily(Theme.bodyFont).fontColor(Theme.muted).fontSize(15)
      }
    }.width('100%').alignItems(HorizontalAlign.Start)
  }
}

@ComponentV2
export struct Feedback {
  @Param busy: boolean = false;
  @Param error: string = '';
  @Param notice: string = '';

  build() {
    if (this.busy || this.error || this.notice) {
      Row({ space: 10 }) {
        if (this.busy) {
          LoadingProgress().width(22).height(22).color(Theme.clay).accessibilityText('Working')
        }
        if (this.error || this.notice) {
          Text(this.error || this.notice)
            .layoutWeight(1)
            .fontFamily(Theme.boldFont)
            .fontSize(15)
            .fontColor(this.error ? Theme.clayShadow : Theme.sage)
            .accessibilityLevel('yes')
        }
      }
      .width('100%')
      .padding(12)
      .borderRadius(14)
      .backgroundColor(this.error ? '#FCE9E1' : Theme.sageTint)
    }
  }
}

@ComponentV2
export struct GlimmerBalance {
  @Require @Param balance: number;

  build() {
    Row({ space: 5 }) {
      Text('✦').fontSize(22).fontColor(Theme.gold)
      Text(String(this.balance)).fontFamily(Theme.boldFont).fontSize(17).fontColor(Theme.cocoa)
    }
    .height(42)
    .padding({ left: 13, right: 13 })
    .backgroundColor(Theme.paper)
    .borderRadius(24)
    .border({ width: 1, color: Theme.border })
    .accessibilityText(this.balance + ' Glimmers')
    .id('glimmer-balance')
  }
}

@ComponentV2
export struct Field {
  @Require @Param label: string;
  @Require @Param value: string;
  @Param type: InputType = InputType.Normal;
  @Param testId: string = '';
  @Param maxLength: number = 240;
  @Event onEdit: (value: string) => void = (_: string) => {};

  build() {
    Column({ space: 5 }) {
      Text(this.label).fontFamily(Theme.boldFont).fontSize(14).fontColor(Theme.cocoa)
      TextInput({ text: this.value, placeholder: this.label })
        .id(this.testId)
        .accessibilityText(this.label)
        .type(this.type)
        .height(48)
        .maxLength(this.maxLength)
        .fontSize(16)
        .fontFamily(Theme.bodyFont)
        .fontColor(Theme.cocoa)
        .placeholderColor(Theme.muted)
        .backgroundColor(Theme.paper)
        .border({ width: 1, color: Theme.border })
        .borderRadius(13)
        .width('100%')
        .onChange((text: string) => this.onEdit(text))
    }.width('100%').alignItems(HorizontalAlign.Start)
  }
}
