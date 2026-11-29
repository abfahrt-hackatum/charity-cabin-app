import { Allocation, GivingNgo, PaymentOptions } from '../models/Donor';
import { ActionButton, Feedback, Field, SectionTitle } from './Controls';
import { percent, Theme } from './Theme';

const PRESETS: number[] = [10, 20, 50, 150];
const MIN_WELCOME_GLIMMERS: number = 15;

@ComponentV2
export struct OnboardingAmount {
  @Require @Param amount: string;
  @Require @Param orgs: GivingNgo[];
  @Require @Param allocations: Allocation[];
  @Require @Param payments: PaymentOptions;
  @Param showDemo: boolean = false;
  @Param busy: boolean = false;
  @Param paid: boolean = false;
  @Param pendingCheckout: boolean = false;
  @Param error: string = '';
  @Event onAmountChange: (value: string) => void = (_: string) => {};
  @Event onDemoChange: (show: boolean) => void = (_: boolean) => {};
  @Event onConfirmDemo: () => void = () => {};
  @Event onStripe: () => void = () => {};
  @Event onPaymentStatus: () => void = () => {};
  @Local private customEntry: boolean = false;
  private lastPreset: string = '10';

  aboutToAppear(): void {
    this.customEntry = !PRESETS.includes(Number(this.amount));
    if (!this.customEntry) this.lastPreset = this.amount;
  }

  private monthly(): number {
    const parsed = Number(this.amount);
    return Number.isInteger(parsed) && parsed >= 0 ? parsed : 0;
  }

  private validAmount(): boolean {
    return this.monthly() >= 1 && this.monthly() <= 1000;
  }

  private chosePreset(amount: number): boolean {
    return !this.customEntry && this.amount === String(amount);
  }

  private customAmount(): string {
    return this.customEntry || !PRESETS.includes(this.monthly()) ? this.amount : '';
  }

  private positiveAllocations(): Allocation[] {
    return this.allocations.filter((entry: Allocation) => entry.percent > 0);
  }

  private organisationSummary(): string {
    const count = this.positiveAllocations().length;
    return 'Split across ' + count + (count === 1 ? ' organisation' : ' organisations');
  }

  @Builder
  splitLine(entry: Allocation, org: GivingNgo) {
    Row({ space: 9 }) {
      Circle().width(11).height(11).fill(org.color).accessibilityLevel('no')
      Text(org.shortName).fontFamily(Theme.boldFont).fontColor(Theme.cocoa).fontSize(15)
        .layoutWeight(1)
      Text(percent(entry.percent)).fontFamily(Theme.bodyFont).fontColor(Theme.muted).fontSize(13)
      Text('€' + (this.monthly() * entry.percent / 100).toFixed(2))
        .fontFamily(Theme.boldFont).fontColor(Theme.cocoa).fontSize(15)
    }.width('100%')
  }

  @Builder
  testField(label: string, value: string, card: boolean = false) {
    Column({ space: 4 }) {
      Text(label).fontFamily(Theme.boldFont).fontColor(Theme.muted).fontSize(13)
      Row({ space: 8 }) {
        Text(value).fontFamily(Theme.boldFont).fontColor(Theme.cocoa).fontSize(17).layoutWeight(1)
        if (card) {
          Text('VISA').fontFamily(Theme.boldFont).fontColor(Color.White).fontSize(12)
            .padding({ left: 6, right: 6, top: 3, bottom: 3 }).borderRadius(4).backgroundColor('#26336F')
        }
      }.width('100%')
    }.width('100%').padding(10).alignItems(HorizontalAlign.Start).borderRadius(12)
      .backgroundColor(Theme.paper).border({ width: 1, color: Theme.border })
  }

  @Builder
  demoCheckout() {
    Scroll() {
      Column({ space: 13 }) {
        Row({ space: 10 }) {
          Text('Secure checkout').fontFamily(Theme.headingFont).fontColor(Theme.cocoa).fontSize(24).layoutWeight(1)
          Text('Test mode').fontFamily(Theme.boldFont).fontColor('#694500').fontSize(13)
            .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(16).backgroundColor('#FFDE92')
        }.width('100%')
        Row({ space: 12 }) {
              SectionTitle({ title: 'Monthly donation', description: this.organisationSummary() }).layoutWeight(1)
              Column({ space: 2 }) {
                Text('€' + this.monthly()).fontFamily(Theme.headingFont).fontColor(Theme.cocoa).fontSize(29)
                Text('per month').fontFamily(Theme.boldFont).fontColor(Theme.muted).fontSize(13)
              }.alignItems(HorizontalAlign.End)
            }.width('100%')
            this.testField('Test card number', '4242 4242 4242 4242', true)
            Row({ space: 8 }) {
              Column() {
                this.testField('Expiry', '12 / 34')
              }.layoutWeight(1)
              Column() {
                this.testField('CVC', '123')
              }.layoutWeight(1)
            }.width('100%')
            Text('This is a simulation. No card data is submitted and no money is charged.')
              .fontFamily(Theme.bodyFont).fontColor(Theme.muted).fontSize(14)
            Feedback({ busy: this.busy, error: this.error })
            ActionButton({ label: this.paid ? 'Payment successful' : (this.busy ? 'Processing…' : 'Subscribe'), testId: 'confirm-demo-gift',
              active: !this.busy && this.validAmount(), onAction: this.onConfirmDemo })
            ActionButton({ label: 'Not now', secondary: true, active: !this.busy,
              onAction: () => this.onDemoChange(false) })
          }.width('100%').constraintSize({ maxWidth: 520 }).alignItems(HorizontalAlign.Start)
            .padding({ left: 18, right: 18, top: 10, bottom: 24 }).id('demo-checkout-sheet')
        }.width('100%').align(Alignment.Top).scrollBar(BarState.Off)
      }
    
      build() {
        Column({ space: 8 }) {
          Scroll() {
            Column({ space: 13 }) {
          SectionTitle({ title: 'How much each month?', description: 'Pick an amount. You can change or pause it anytime.' })
          Column({ space: 3 }) {
            Text('€' + this.monthly()).fontFamily(Theme.headingFont).fontColor(Theme.cocoa).fontSize(54)
              .id('monthly-gift-preview')
            Text('per month').fontFamily(Theme.boldFont).fontColor(Theme.muted).fontSize(15)
          }.width('100%').padding({ top: 7, bottom: 6 })
          Row({ space: 8 }) {
            ForEach(PRESETS, (amount: number) => {
              Button('€' + amount, { type: ButtonType.Capsule }).height(48).layoutWeight(1)
                .padding({ left: 2, right: 2 }).fontFamily(Theme.headingFont).fontSize(17)
                .fontColor(this.chosePreset(amount) ? Color.White : Theme.cocoa)
                .backgroundColor(this.chosePreset(amount) ? Theme.clay : Theme.paper)
                .border({ width: 1, color: this.chosePreset(amount) ? Theme.clayShadow : Theme.border })
                .accessibilityText('€' + amount + ' monthly' + (this.chosePreset(amount) ? ', selected' : ''))
                .onClick(() => {
                  this.customEntry = false;
                  this.lastPreset = String(amount);
                  this.onAmountChange(String(amount));
                })
            }, (amount: number) => String(amount))
          }.width('100%')
          Field({ label: 'Other amount in euros', value: this.customAmount(), type: InputType.Number,
            testId: 'monthly-amount', maxLength: 4, onEdit: (value: string) => {
              this.customEntry = value.length > 0;
              this.onAmountChange(value || this.lastPreset);
            } })
          Column({ space: 9 }) {
            Text('Where it goes').fontFamily(Theme.boldFont).fontColor(Theme.muted).fontSize(15)
            ForEach(this.positiveAllocations(), (entry: Allocation) => {
              ForEach(this.orgs.filter((org: GivingNgo) => org.id === entry.ngoId), (org: GivingNgo) => {
                this.splitLine(entry, org)
              }, (org: GivingNgo) => org.id)
            }, (entry: Allocation) => entry.ngoId)
          }.width('100%').padding(14).alignItems(HorizontalAlign.Start).borderRadius(15)
            .backgroundColor(Theme.paper).border({ width: 1, color: Theme.border })
        }.width('100%').padding({ left: 22, right: 22, bottom: 8 }).alignItems(HorizontalAlign.Start)
      }.layoutWeight(1).width('100%').align(Alignment.Top)
      Column({ space: 8 }) {
        Row({ space: 10 }) {
          Text('✦').fontSize(28).fontColor('#9E600B').accessibilityLevel('no')
          Column({ space: 4 }) {
            Text('Welcome gift: ' + Math.max(this.monthly(), MIN_WELCOME_GLIMMERS) + ' Glimmers')
              .fontFamily(Theme.boldFont).fontColor(Theme.cocoa).fontSize(15)
            Text('Decorate right away, then get ' + this.monthly() + ' Glimmers every month.')
              .fontFamily(Theme.bodyFont).fontColor(Theme.muted).fontSize(14)
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        }.width('100%').padding(13).backgroundColor(Theme.sand).borderRadius(15)
        if (!this.validAmount()) {
          Text('Choose a whole monthly amount from €1 to €1,000.')
            .fontFamily(Theme.bodyFont).fontSize(14).fontColor(Theme.clayShadow).accessibilityLevel('yes')
        }
        if (this.payments.skippable) {
          ActionButton({ label: 'Continue to payment', testId: 'demo-gift', active: !this.busy && this.validAmount(),
            onAction: () => this.onDemoChange(true) })
        }
        if (this.payments.enabled) {
          ActionButton({ label: this.pendingCheckout ? 'Reopen Stripe checkout' :
            (this.payments.skippable ? 'Pay on Stripe Checkout instead' : 'Continue to payment'),
            testId: 'stripe-checkout', active: !this.busy && (this.pendingCheckout || this.validAmount()),
            secondary: this.payments.skippable, onAction: this.onStripe })
          if (this.pendingCheckout) {
          ActionButton({ label: 'Check payment status', testId: 'checkout-status', active: !this.busy,
            secondary: true, onAction: this.onPaymentStatus })
          }
        }
      }.width('100%').padding({ left: 22, right: 22, bottom: 14 })
    }.width('100%').height('100%').constraintSize({ maxWidth: 560 }).alignItems(HorizontalAlign.Start)
      .bindSheet(this.showDemo, this.demoCheckout(), {
        height: SheetSize.FIT_CONTENT,
        backgroundColor: Theme.cream,
        maskColor: '#604A2F22',
        showClose: false,
        onDisappear: () => { if (this.showDemo) { this.onDemoChange(false); } },
        onWillDismiss: (dismiss: DismissSheetAction) => { if (!this.busy) { dismiss.dismiss(); } }
      })
  }
}
