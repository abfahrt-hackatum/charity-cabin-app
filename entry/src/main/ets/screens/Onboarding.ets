import { common } from '@kit.AbilityKit';
import { http } from '@kit.NetworkKit';
import { CheckoutStatus, GivingBody, GivingResult, MatchNgo, OnboardingData } from '../models/Donor';
import { openCheckout } from '../platform/ExternalLink';
import { ApiClient } from '../services/ApiClient';
import { ActionButton, Feedback, SectionTitle } from '../ui/Controls';
import { AllocationSliders } from '../ui/GivingControls';
import { CauseChoices, MatchChoices } from '../ui/OnboardingChoices';
import { OnboardingAmount } from '../ui/OnboardingAmount';
import { Theme } from '../ui/Theme';
import { ActionState } from '../viewmodels/ActionState';
import { equalSplit, findMatches, SplitEditor } from '../viewmodels/GivingSplit';

const STEPS: string[] = ['Causes', 'Organisations', 'Split', 'Monthly gift'];

@ComponentV2
export struct Onboarding {
  @Require @Param api: ApiClient;
  @Event onCompleted: () => void = () => {};
  @Event onBackHandler: (handler: () => boolean) => void = () => {};
  @Event onSessionExpired: () => void = () => {};
  @Local private data?: OnboardingData = undefined;
  @Local private state: ActionState = new ActionState();
  @Local private split: SplitEditor = new SplitEditor();
  @Local private step: number = 0;
  @Local private causes: string[] = [];
  @Local private offered: string[] = [];
  @Local private selected: string[] = [];
  private scroller: Scroller = new Scroller();
  @Local private amount: string = '10';
  @Local private confirmDemo: boolean = false;
  @Local private paid: boolean = false;
  @Local private checkoutUrl: string = '';

  aboutToAppear(): void {
    this.onBackHandler((): boolean => {
      if (this.state.busy) return true;
      if (this.step === 0) return false;
      this.back();
      return true;
    });
    void this.load();
  }

  aboutToDisappear(): void {
    this.onBackHandler((): boolean => false);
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

    } else if (this.step === 1) {
      this.split.reset(equalSplit(this.offered.filter((id: string) => this.selected.includes(id))));
    }
    this.state.error = '';
    this.scroller.scrollEdge(Edge.Top);
    this.step++;
  }

  private back(): void {
    if (this.confirmDemo) {
      this.confirmDemo = false;
    } else if (this.step > 0) {
      if (this.step < 3) this.scroller.scrollEdge(Edge.Top);
      this.checkoutUrl = '';
      this.step--;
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
        if (this.confirmDemo) {
          this.paid = true;
          await new Promise<void>((resolve: () => void) => { setTimeout(resolve, 450); });
          this.confirmDemo = false;
          this.paid = false;
        }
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
        if (result.status !== 'pending') this.checkoutUrl = '';
        this.state.notice = result.status === 'expired' ? 'Checkout expired. Start a new payment.' :
          (result.status === 'pending' ? 'Checkout is still pending.' : 'No active checkout.');
      }
    }, this.onSessionExpired);
  }

  @Builder
  body(data: OnboardingData) {
    if (this.step === 0) {
      CauseChoices({ categories: data.categories, selectedIds: this.causes,
        onToggle: (id: string) => { this.causes = this.toggle(this.causes, id); } })
    } else if (this.step === 1) {
      MatchChoices({ api: this.api, categories: data.categories, orgs: data.ngos, causeIds: this.causes,
        offeredIds: this.offered, selectedIds: this.selected,
        onToggle: (id: string) => {
          if (this.selected.includes(id) || this.selected.length < 12) this.selected = this.toggle(this.selected, id);
        },
        onAdd: (id: string) => {
          if (this.selected.length < 12 && !this.offered.includes(id)) {
            this.offered = [...this.offered, id];
            this.selected = [...this.selected, id];
          }
        } })
    } else if (this.step === 2) {
      SectionTitle({ title: 'Share your 100%', description: this.selected.length > 1 ?
        'Drag a slider and the others adjust, so it always adds up to 100%.' :
        'All of your donation goes to ' + (data.ngos.find((org: MatchNgo) => org.id === this.selected[0])?.shortName ?? '') + '.' })
      AllocationSliders({ orgs: data.ngos, split: this.split, api: this.api })
    }
  }

  @Builder
  amountStep(data: OnboardingData) {
      OnboardingAmount({ amount: this.amount, orgs: data.ngos, allocations: this.split.values, payments: data.payments,
        showDemo: this.confirmDemo, paid: this.paid, busy: this.state.busy, pendingCheckout: this.checkoutUrl.length > 0, error: this.state.error,
        onAmountChange: (value: string) => { if (this.amount !== value) this.checkoutUrl = ''; this.amount = value; },
        onDemoChange: (show: boolean) => { this.confirmDemo = show; },
        onConfirmDemo: () => { void this.submit('demo'); },
        onStripe: () => {
          if (this.checkoutUrl) {
            void this.state.run(async () => { await this.visitCheckout(); }, this.onSessionExpired);
          } else {
            void this.submit('checkout');
          }
        }, onPaymentStatus: () => { void this.paymentStatus(); } })
  }

  build() {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        if (this.step === 0) {
          Image($rawfile('cabin-mark.svg')).width(36).height(36).accessibilityText('Charity Cabin')
        } else {
          Button('‹').width(40).height(40).fontSize(30).fontColor(Theme.cocoa).backgroundColor(Color.Transparent)
            .accessibilityText('Back').enabled(!this.state.busy).onClick(() => this.back())
        }
        ForEach(STEPS, (_: string, index: number) => {
          Blank().height(10).layoutWeight(1).borderRadius(6).color(index <= this.step ? Theme.clay : Theme.sand)
        }, (label: string) => label)
        Text((this.step + 1) + ' / ' + STEPS.length).fontFamily(Theme.headingFont).fontColor(Theme.muted)
      }.width('100%').padding({ left: 20, right: 20, top: 18 }).id('onboarding-step')
      if (this.step === 3 && this.data) {
        Feedback({ error: this.confirmDemo ? '' : this.state.error, notice: this.state.notice })
        Column() {
          this.amountStep(this.data)
        }.width('100%').layoutWeight(1)
      } else {
        Scroll(this.scroller) {
          Column({ space: 14 }) {
            Feedback({ busy: this.state.busy, error: this.state.error, notice: this.state.notice })
            if (this.data) {
              this.body(this.data)
            } else if (this.state.error) {
              ActionButton({ label: 'Try again', onAction: () => { void this.load(); } })
            }
          }.width('100%').constraintSize({ maxWidth: 560 }).alignItems(HorizontalAlign.Start)
            .padding({ left: 22, right: 22, top: 10, bottom: 12 })
        }.width('100%').layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
      }
      if (this.data && this.step < 3) {
        Column({ space: 8 }) {
          if (this.step < 2) {
            Text(this.step === 1 ? this.selected.length + ' of ' + this.offered.length + ' selected' :
              (this.causes.length ? this.causes.length + (this.causes.length === 1 ? ' cause selected' : ' causes selected') :
              'Pick at least one cause')).fontFamily(Theme.boldFont).fontColor(Theme.muted)
          }
          ActionButton({ label: ['Find my NGOs', 'Split my donation', 'Continue'][this.step],
            testId: ['find-matches', 'set-split', 'choose-gift'][this.step],
            active: this.step === 0 ? this.causes.length > 0 : this.selected.length > 0,
            onAction: () => this.next() })
        }.width('100%').constraintSize({ maxWidth: 560 }).padding({ left: 22, right: 22, bottom: 20 })
      }
    }.width('100%').height('100%').backgroundColor(Theme.cream)
  }
}
