import { common } from '@kit.AbilityKit';
import { http } from '@kit.NetworkKit';
import { Cause, CheckoutStatus, GivingBody, GivingResult, MatchNgo, OnboardingData } from '../models/Donor';
import { openCheckout } from '../platform/ExternalLink';
import { ApiClient } from '../services/ApiClient';
import { ActionButton, Feedback, Field, PageHeader, SectionTitle } from '../ui/Controls';
import { AllocationSliders, NgoMark } from '../ui/GivingControls';
import { Theme } from '../ui/Theme';
import { ActionState } from '../viewmodels/ActionState';
import { equalSplit, findMatches, SplitEditor } from '../viewmodels/GivingSplit';

const STEPS: string[] = ['Causes', 'Organisations', 'Split', 'Monthly gift'];

@ComponentV2
export struct Onboarding {
  @Require @Param api: ApiClient;
  @Event onCompleted: () => void = () => {};
  @Event onSignOut: () => void = () => {};
  @Event onSessionExpired: () => void = () => {};
  @Local private data?: OnboardingData = undefined;
  @Local private state: ActionState = new ActionState();
  @Local private split: SplitEditor = new SplitEditor();
  @Local private step: number = 0;
  @Local private causes: string[] = [];
  @Local private offered: string[] = [];
  @Local private selected: string[] = [];
  @Local private extra: boolean = false;
  @Local private amount: string = '20';
  @Local private confirmDemo: boolean = false;
  @Local private checkoutUrl: string = '';

  aboutToAppear(): void {
    void this.load();
  }

  private async load(): Promise<void> {
    await this.state.run(async () => {
      this.data = await this.api.get<OnboardingData>('/onboarding');
    }, this.onSessionExpired);
  }

  private toggle(values: string[], key: string): string[] {
    return values.includes(key) ? values.filter((value: string) => value !== key) : [...values, key];
  }

  private next(): void {
    if (this.step === 0 && this.data) {
      this.offered = findMatches(this.causes, this.data.categories, this.data.ngos);
      this.selected = [...this.offered];
      this.extra = false;
    } else if (this.step === 1) {
      this.split.reset(equalSplit(this.selected));
    }
    this.state.error = '';
    this.step++;
  }

  private back(): void {
    if (this.confirmDemo) {
      this.confirmDemo = false;
    } else if (this.step > 0) {
      this.step--;
    } else {
      this.onSignOut();
    }
    this.state.error = '';
  }

  private async submit(payment: string): Promise<void> {
    const amount = Number(this.amount);
    if (!Number.isInteger(amount) || amount < 1 || amount > 1000) {
      this.state.error = 'Choose a whole monthly amount between €1 and €1,000.';
      return;
    }
    await this.state.run(async () => {
      const body: GivingBody = { amount: amount, payment: payment, allocations: this.split.values };
      const result = await this.api.send<GivingResult>('/onboarding', http.RequestMethod.POST, body);
      if (result.checkoutUrl) {
        this.checkoutUrl = result.checkoutUrl;
        await this.visitCheckout();
      } else if (result.started) {
        this.onCompleted();
      }
    }, this.onSessionExpired);
  }

  private async visitCheckout(): Promise<void> {
    await openCheckout(this.getUIContext().getHostContext() as common.UIAbilityContext, this.checkoutUrl);
    this.state.notice = 'Return here after completing checkout.';
  }

  private async paymentStatus(): Promise<void> {
    await this.state.run(async () => {
      const result = await this.api.get<CheckoutStatus>('/payments/checkout');
      if (result.status === 'completed') {
        this.onCompleted();
      } else {
        this.state.notice = result.status === 'expired' ? 'Checkout expired. Start a new payment.' :
          (result.status === 'pending' ? 'Checkout is still pending.' : 'No active checkout.');
      }
    }, this.onSessionExpired);
  }

  @Builder
  orgRow(org: MatchNgo) {
    Row({ space: 12 }) {
      NgoMark({ label: org.shortName, color: org.color, url: this.api.media(org.logoUrl) })
      Column({ space: 4 }) {
        Text(org.shortName).fontFamily(Theme.headingFont).fontSize(19).fontColor(Theme.cocoa)
        Text(org.tagline).fontFamily(Theme.bodyFont).fontSize(14).fontColor(Theme.muted)
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      Text(this.selected.includes(org.id) ? '✓' : '+')
        .fontSize(24).fontFamily(Theme.boldFont).fontColor(Theme.clay)
    }.width('100%').constraintSize({ minHeight: 60 }).padding(12)
      .backgroundColor(this.selected.includes(org.id) ? Theme.sageTint : Theme.paper)
      .border({ width: 1, color: this.selected.includes(org.id) ? Theme.sage : Theme.border })
      .borderRadius(15)
      .id('onboarding-org-' + org.id)
      .accessibilityText(org.shortName + (this.selected.includes(org.id) ? ', selected' : ', add'))
      .onClick(() => {
        if (this.selected.length < 12 || this.selected.includes(org.id)) {
          this.selected = this.toggle(this.selected, org.id);
        }
      })
  }

  @Builder
  body(data: OnboardingData) {
    if (this.step === 0) {
      SectionTitle({ title: 'What do you care about?', description: 'Choose at least one cause to find your matches.' })
      ForEach(data.categories, (item: Cause) => {
        Button(item.name, { type: ButtonType.Normal })
          .id('cause-' + item.id).width('100%').constraintSize({ minHeight: 50 })
          .borderRadius(16).fontFamily(Theme.headingFont).fontSize(19).fontColor(Theme.cocoa)
          .backgroundColor(this.causes.includes(item.id) ? Theme.sageTint : Theme.paper)
          .border({ width: 1, color: this.causes.includes(item.id) ? Theme.sage : Theme.border })
          .accessibilityText(item.name + (this.causes.includes(item.id) ? ', selected' : ''))
          .onClick(() => { this.causes = this.toggle(this.causes, item.id); })
      }, (item: Cause) => item.id)
      ActionButton({ label: 'Find my matches', active: this.causes.length > 0, testId: 'find-matches',
        onAction: () => this.next() })
    } else if (this.step === 1) {
      SectionTitle({ title: 'Your matches', description: 'Keep the organisations you want to support.' })
      ForEach(this.offered, (id: string) => {
        ForEach(data.ngos.filter((org: MatchNgo) => org.id === id), (org: MatchNgo) => {
          this.orgRow(org)
        }, (org: MatchNgo) => org.id)
      }, (id: string) => id)
      if (this.extra) {
        ForEach(data.ngos.filter((org: MatchNgo) => this.causes.includes(org.categoryId) && !this.offered.includes(org.id)),
          (org: MatchNgo) => { this.orgRow(org) }, (org: MatchNgo) => org.id)
      } else {
        ActionButton({ label: 'More for your causes', secondary: true, onAction: () => { this.extra = true; } })
      }
      ActionButton({ label: 'Set my split', active: this.selected.length > 0, testId: 'set-split',
        onAction: () => this.next() })
    } else if (this.step === 2) {
      SectionTitle({ title: 'Share your 100%', description: 'Move a slider to choose each organisation’s share.' })
      AllocationSliders({ orgs: data.ngos, split: this.split, api: this.api })
      ActionButton({ label: 'Choose monthly gift', testId: 'choose-gift', onAction: () => this.next() })
    } else if (this.confirmDemo) {
      SectionTitle({ title: 'Confirm your demo gift', description: 'The €' + this.amount + ' monthly gift is simulated.' })
      ActionButton({ label: 'Start demo giving', testId: 'confirm-demo-gift', active: !this.state.busy,
        onAction: () => { void this.submit('demo'); } })
      ActionButton({ label: 'Change amount', secondary: true, onAction: () => { this.confirmDemo = false; } })
    } else {
      SectionTitle({ title: 'How much each month?', description: 'Your first gift comes with a welcome bundle of Glimmers.' })
      Row({ space: 8 }) {
        ForEach([10, 20, 50, 150], (amount: number) => {
          Button('€' + amount).height(44).layoutWeight(1)
            .fontFamily(Theme.boldFont).fontColor(this.amount === String(amount) ? Color.White : Theme.cocoa)
            .backgroundColor(this.amount === String(amount) ? Theme.clay : Theme.paper)
            .border({ width: 1, color: Theme.border }).onClick(() => { this.amount = String(amount); })
        }, (amount: number) => String(amount))
      }.width('100%')
      Field({ label: 'Monthly amount in euros', value: this.amount, type: InputType.Number,
        testId: 'monthly-amount', maxLength: 4, onEdit: (value: string) => { this.amount = value; } })
      if (data.payments.skippable) {
        ActionButton({ label: 'Continue to demo payment', testId: 'demo-gift', active: !this.state.busy,
          onAction: () => {
            if (Number(this.amount) >= 1 && Number(this.amount) <= 1000) {
              this.confirmDemo = true;
            } else {
              this.state.error = 'Choose a monthly amount between €1 and €1,000.';
            }
          } })
      }
      if (data.payments.enabled) {
        ActionButton({ label: this.checkoutUrl ? 'Reopen Stripe checkout' : 'Continue to Stripe',
          active: !this.state.busy, secondary: data.payments.skippable, onAction: () => {
            if (this.checkoutUrl) {
              void this.state.run(async () => { await this.visitCheckout(); }, this.onSessionExpired);
            } else {
              void this.submit('checkout');
            }
          } })
        ActionButton({ label: 'Check payment status', secondary: true, active: !this.state.busy,
          onAction: () => { void this.paymentStatus(); } })
      }
    }
  }

  build() {
    Column() {
      PageHeader({ label: 'Set up your cabin', onBack: () => this.back() })
      Scroll() {
        Column({ space: 12 }) {
          Row({ space: 8 }) {
            ForEach(STEPS, (_: string, index: number) => {
              Blank().height(6).layoutWeight(1).borderRadius(5)
                .color(index <= this.step ? Theme.clay : Theme.border)
            }, (label: string) => label)
            Text((this.step + 1) + ' of ' + STEPS.length).fontFamily(Theme.boldFont).fontColor(Theme.muted)
          }.width('100%').margin({ bottom: 3 }).id('onboarding-step')
          Feedback({ busy: this.state.busy, error: this.state.error, notice: this.state.notice })
          if (this.data) {
            this.body(this.data)
          } else if (this.state.error) {
            ActionButton({ label: 'Try again', onAction: () => { void this.load(); } })
          }
        }.width('100%').constraintSize({ maxWidth: 560 }).alignItems(HorizontalAlign.Start)
          .padding({ left: 18, right: 18, top: 12, bottom: 24 })
      }.width('100%').layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
    }.width('100%').height('100%').backgroundColor(Theme.cream)
  }
}
