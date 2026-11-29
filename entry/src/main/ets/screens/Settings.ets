import { common } from '@kit.AbilityKit';
import { http } from '@kit.NetworkKit';
import { Allocation, CheckoutStatus, GivingBody, GivingNgo, GivingResult, PaymentConfirmation,
  SettingsData, TimeResult, TimeStep, UnlockedReward } from '../models/Donor';
import { openCheckout } from '../platform/ExternalLink';
import { CabinNotice } from '../platform/CabinNotice';
import { ApiClient } from '../services/ApiClient';
import { ActionButton, Feedback, Field, PageHeader, SectionTitle } from '../ui/Controls';
import { AllocationSliders } from '../ui/GivingControls';
import { Theme } from '../ui/Theme';
import { ActionState } from '../viewmodels/ActionState';
import { equalSplit, SplitEditor } from '../viewmodels/GivingSplit';

@ComponentV2
export struct Settings {
  @Require @Param api: ApiClient;
  @Param accountNote: string = '';
  @Param signingOut: boolean = false;
  @Event onWallpaper: () => void = () => {};
  @Event onBack: () => void = () => {};
  @Event onSignOut: () => void = () => {};
  @Event onSessionExpired: () => void = () => {};
  @Local private state: ActionState = new ActionState();
  @Local private split: SplitEditor = new SplitEditor();
  @Local private data?: SettingsData = undefined;
  @Local private amount: string = '';
  @Local private showOrgs: boolean = false;
  @Local private confirm?: PaymentConfirmation = undefined;
  @Local private checkoutUrl: string = '';
  @Local private remindersEnabled: boolean = false;

  aboutToAppear(): void {
    this.remindersEnabled = CabinNotice.isEnabled(this.getUIContext().getHostContext() as common.UIAbilityContext);
    void this.load();
  }

  private accept(data: SettingsData): void {
    this.data = data;
    this.amount = String(data.monthlyAmount);
    this.split.reset(data.allocations);
  }

  private async load(): Promise<void> {
    await this.state.run(async () => {
      this.accept(await this.api.get<SettingsData>('/settings'));
    }, this.onSessionExpired);
  }

  private toggle(id: string): void {
    const ids = this.split.values.map((entry: Allocation) => entry.ngoId);
    if (ids.includes(id)) {
      this.split.reset(equalSplit(ids.filter((key: string) => key !== id)));
    } else if (ids.length < 4) {
      this.split.reset(equalSplit([...ids, id]));
    }
    this.confirm = undefined;
  }

  private async save(payment: string, confirmAmount?: number): Promise<void> {
    const amount = confirmAmount ?? Number(this.amount);
    if (!Number.isInteger(amount) || amount < 1 || amount > 1000 || this.split.values.length < 1 ||
      this.split.values.length > 4) {
      this.state.error = 'Choose €1 to €1,000 a month and up to four organisations.';
      return;
    }
    await this.state.run(async () => {
      const body: GivingBody = { amount: amount, payment: payment, allocations: this.split.values,
        confirmAmount: confirmAmount };
      const result = await this.api.send<GivingResult>('/settings', http.RequestMethod.PUT, body);
      if (result.confirm) {
        this.confirm = result.confirm;
      } else if (result.checkoutUrl) {
        this.checkoutUrl = result.checkoutUrl;
        await openCheckout(this.getUIContext().getHostContext() as common.UIAbilityContext, result.checkoutUrl);
        this.state.notice = 'Return here after completing checkout.';
      } else if (result.saved) {
        this.confirm = undefined;
        this.accept(await this.api.get<SettingsData>('/settings'));
        this.state.notice = 'Monthly gift saved.';
      }
    }, this.onSessionExpired);
  }

  private async checkPayment(): Promise<void> {
    await this.state.run(async () => {
      const status = await this.api.get<CheckoutStatus>('/payments/checkout');
      if (status.status === 'completed') {
        this.checkoutUrl = '';
        this.accept(await this.api.get<SettingsData>('/settings'));
        this.state.notice = 'Payment confirmed.';
      } else {
        this.state.notice = 'Checkout status: ' + status.status + '.';
      }
    }, this.onSessionExpired);
  }

  private async advance(days: number): Promise<void> {
    await this.state.run(async () => {
      const body: TimeStep = { days: days };
      const result = await this.api.send<TimeResult>('/settings/time', http.RequestMethod.POST, body);
      const data = await this.api.get<SettingsData>('/settings');
      this.data = data;
      const unlocked = result.unlocked.map((reward: UnlockedReward) => reward.name).join(', ');
      this.state.notice = 'Demo clock moved forward ' + days + (days === 1 ? ' day.' : ' days.') +
        (unlocked ? ' Unlocked ' + unlocked + '.' : '');
      try {
        await CabinNotice.onFastForward(this.getUIContext().getHostContext() as common.UIAbilityContext,
          this.api, days);
      } catch (_) {
        // The clock jump succeeded; a reminder failure must not break Settings.
      }
    }, this.onSessionExpired);
  }

  private async toggleReminders(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    if (this.remindersEnabled) {
      await CabinNotice.setEnabled(context, false);
      this.remindersEnabled = false;
      this.state.notice = 'Cabin reminders are off.';
      return;
    }
    const granted = await CabinNotice.setEnabled(context, true);
    this.remindersEnabled = granted;
    this.state.notice = granted ? 'Cabin reminders are on.' :
      'Notifications are off. Enable them in the system settings.';
  }

  private async previewReminder(): Promise<void> {
    try {
      const shown = await CabinNotice.preview(this.getUIContext().getHostContext() as common.UIAbilityContext,
        this.api);
      this.state.notice = shown ? 'Reminder sent.' : 'Enable cabin reminders first.';
    } catch (_) {
      this.state.error = 'Could not send the reminder.';
    }
  }

  @Builder
  giving(data: SettingsData) {
    SectionTitle({ title: 'Your monthly gift', description: 'Edit the amount and split for future gifts.' })
    if (data.payments.subscription) {
      Text('€' + data.payments.subscription.amount + ' active subscription. Next payment ' +
        new Date(data.payments.subscription.nextPayment).toLocaleDateString())
        .fontFamily(Theme.bodyFont).fontSize(15).fontColor(Theme.muted)
    }
    Field({ label: 'Monthly amount in euros', value: this.amount, type: InputType.Number, maxLength: 4,
      testId: 'settings-amount', onEdit: (value: string) => { this.amount = value; this.confirm = undefined; } })
    AllocationSliders({ orgs: data.ngos, api: this.api, split: this.split })
    ActionButton({ label: this.showOrgs ? 'Hide organisations' : 'Change organisations', secondary: true,
      onAction: () => { this.showOrgs = !this.showOrgs; } })
    if (this.showOrgs) {
      ForEach(data.ngos, (ngo: GivingNgo) => {
        Button(ngo.shortName + (this.split.values.some((entry: Allocation) => entry.ngoId === ngo.id) ? '  ✓' : '  +'))
          .width('100%').height(44).fontFamily(Theme.boldFont).fontColor(Theme.cocoa)
          .backgroundColor(Theme.paper).border({ width: 1, color: Theme.border })
          .onClick(() => this.toggle(ngo.id))
      }, (ngo: GivingNgo) => ngo.id)
    }
    if (this.confirm) {
      SectionTitle({ title: 'Confirm a gift change',
        description: 'Change €' + this.confirm.from + ' to €' + this.confirm.to + ' on ' +
          new Date(this.confirm.nextPayment).toLocaleDateString() + '.' })
      ActionButton({ label: 'Confirm next payment', active: !this.state.busy,
        onAction: () => { void this.save('checkout', this.confirm?.to); } })
      ActionButton({ label: 'Cancel change', secondary: true, onAction: () => { this.confirm = undefined; } })
    } else {
      if (data.payments.skippable && !data.payments.subscribed) {
        ActionButton({ label: 'Save demo gift', testId: 'save-demo-gift', active: !this.state.busy,
          onAction: () => { void this.save('demo'); } })
      }
      if (data.payments.enabled) {
        ActionButton({ label: 'Save gift and payment', active: !this.state.busy,
          secondary: data.payments.skippable && !data.payments.subscribed,
          onAction: () => { void this.save('checkout'); } })
        if (this.checkoutUrl) {
          ActionButton({ label: 'Reopen Stripe checkout', secondary: true, active: !this.state.busy, onAction: () => {
            void this.state.run(async () => {
              await openCheckout(this.getUIContext().getHostContext() as common.UIAbilityContext, this.checkoutUrl);
            }, this.onSessionExpired);
          } })
        }
        ActionButton({ label: 'Check payment status', secondary: true, active: !this.state.busy,
          onAction: () => { void this.checkPayment(); } })
      }
    }
  }

  build() {
    Column() {
      PageHeader({ label: 'Settings', onBack: () => this.onBack() })
      Scroll() {
        Column({ space: 14 }) {
          ActionButton({ label: 'Cabin wallpaper', testId: 'cabin-wallpaper', secondary: true,
            onAction: () => this.onWallpaper() })
          Feedback({ busy: this.state.busy || this.signingOut, error: this.state.error,
            notice: this.state.notice || this.accountNote })
          if (this.data) {
            this.giving(this.data)
            if (this.data.payments.skippable && !this.data.payments.stripeDonor) {
              Divider().color(Theme.border).margin({ top: 8 })
              SectionTitle({ title: 'Demo time machine', description: 'Advance your demo account’s clock and see rewards arrive.' })
              ActionButton({ label: 'Skip a day', testId: 'skip-day', secondary: true, active: !this.state.busy,
                onAction: () => { void this.advance(1); } })
              ActionButton({ label: 'Skip a week', testId: 'skip-week', secondary: true, active: !this.state.busy,
                onAction: () => { void this.advance(7); } })
              ActionButton({ label: 'Skip a month', testId: 'skip-month', secondary: true, active: !this.state.busy,
                onAction: () => { void this.advance(30); } })
            }
            Divider().color(Theme.border).margin({ top: 8 })
            SectionTitle({ title: 'Cabin reminders',
              description: 'A gentle nudge when Glimmers are waiting. One reminder per fast-forward.' })
            ActionButton({ label: this.remindersEnabled ? 'Turn off cabin reminders' : 'Turn on cabin reminders',
              testId: 'toggle-reminders', secondary: true, active: !this.state.busy,
              onAction: () => { void this.toggleReminders(); } })
            ActionButton({ label: 'Preview reminder', testId: 'preview-reminder', secondary: true,
              active: !this.state.busy, onAction: () => { void this.previewReminder(); } })
            if (!this.remindersEnabled) {
              ActionButton({ label: 'Open notification settings', testId: 'notification-settings', secondary: true,
                active: !this.state.busy, onAction: () => {
                  void CabinNotice.openSettings(this.getUIContext().getHostContext() as common.UIAbilityContext);
                } })
            }
            Divider().color(Theme.border).margin({ top: 8 })
            SectionTitle({ title: 'Account', description: this.data.email })
          } else if (this.state.error) {
            ActionButton({ label: 'Try again', secondary: true, onAction: () => { void this.load(); } })
          }
          ActionButton({ label: 'Log out', testId: 'logout', secondary: true, active: !this.signingOut && !this.state.busy,
            onAction: () => this.onSignOut() })
        }.width('100%').constraintSize({ maxWidth: 560 }).alignItems(HorizontalAlign.Start)
          .padding({ left: 18, right: 18, top: 12, bottom: 24 })
      }.width('100%').layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
    }.width('100%').height('100%').backgroundColor(Theme.cream)
  }
}
