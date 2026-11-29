import { ActionButton, Feedback, Field } from '../ui/Controls';
import { Theme } from '../ui/Theme';
import { SessionViewModel } from '../viewmodels/SessionViewModel';

const DEMO_PASSWORD: string = 'cabin-demo';

interface DemoAccount {
  label: string;
  email: string;
}

const DEMO_ACCOUNTS: DemoAccount[] = [
  { label: 'Demo donor', email: 'demo@charitycabin.app' },
  { label: 'Maxed cabin', email: 'maxed@charitycabin.app' }
];

@ComponentV2
export struct SignIn {
  @Require @Param session: SessionViewModel;
  @Event onRetry: () => void = () => {};
  @Local register: boolean = false;
  @Local serverOpen: boolean = false;
  @Local secretOpen: boolean = false;
  @Local server: string = '';
  @Local name: string = '';
  @Local email: string = '';
  @Local password: string = '';
  private tapCount: number = 0;
  private lastTap: number = 0;

  private showServer(): void {
    this.server = this.session.origin;
    this.serverOpen = !this.serverOpen;
    this.session.error = '';
    this.session.notice = '';
  }

  private tapHero(): void {
    const now = Date.now();
    this.tapCount = now - this.lastTap <= 700 ? this.tapCount + 1 : 1;
    this.lastTap = now;
    if (this.tapCount >= 5) {
      this.tapCount = 0;
      this.secretOpen = true;
    }
  }

  private async connect(): Promise<void> {
    if (await this.session.connect(this.server)) {
      this.serverOpen = false;
    }
  }

  private submit(): void {
    const password = this.password;
    void this.session.authenticate(this.name, this.email, password, this.register);
  }

  private demoLogin(email: string): void {
    if (this.session.busy) {
      return;
    }
    this.register = false;
    this.name = '';
    this.email = email;
    this.password = DEMO_PASSWORD;
    void this.session.authenticate('', email, DEMO_PASSWORD, false);
  }

  private newDonor(): void {
    if (this.session.busy) {
      return;
    }
    const suffix = Date.now().toString(36) + Math.floor(Math.random() * 1679616).toString(36);
    const email = 'demo+' + suffix + '@charitycabin.app';
    const password = 'cabin-' + suffix;
    this.register = false;
    this.name = 'New donor';
    this.email = email;
    this.password = password;
    void this.session.authenticate('New donor', email, password, true);
  }

  build() {
    Scroll() {
      Column({ space: 16 }) {
        Row({ space: 8 }) {
          Image($rawfile('cabin-mark.svg')).width(34).height(34).accessibilityText('Charity Cabin logo')
          Text('Charity Cabin')
            .fontFamily(Theme.headingFont)
            .fontSize(25)
            .fontColor(Theme.cocoa)
            .id('charity-cabin-brand')
        }.width('100%')

        if (!this.serverOpen && this.session.phase === 'ready') {
          Image($rawfile('hero.webp'))
            .width('84%').constraintSize({ maxWidth: 260, maxHeight: 240 })
            .objectFit(ImageFit.Contain)
            .alignSelf(ItemAlign.Center)
            .accessibilityText('An isometric furnished cabin')
            .onClick(() => this.tapHero())
          Column({ space: 4 }) {
            Text(this.register ? 'Build your cabin' : 'Welcome back')
              .fontFamily(Theme.headingFont).fontSize(32).fontColor(Theme.cocoa).id('account-title')
            Text(this.register ? 'Make monthly giving something to look forward to.' : 'Your cabin missed you.')
              .fontFamily(Theme.bodyFont).fontSize(16).fontColor(Theme.muted)
          }.width('100%').alignItems(HorizontalAlign.Start)
          if (this.register) {
            Field({ label: 'Name', value: this.name, testId: 'account-name',
              onEdit: (value: string) => { this.name = value; } })
          }
          Field({ label: 'Email', value: this.email, type: InputType.Email, testId: 'account-email',
            onEdit: (value: string) => { this.email = value; } })
          Field({ label: 'Password', value: this.password, type: InputType.Password, testId: 'account-password',
            onEdit: (value: string) => { this.password = value; } })
          Feedback({ busy: this.session.busy, error: this.session.error, notice: this.session.notice })
          ActionButton({ label: this.register ? 'Create account' : 'Log in', testId: 'account-submit',
            active: !this.session.busy, onAction: () => this.submit() })
          Button(this.register ? 'Already have a cabin? Log in' : 'New here? Build your cabin')
            .height(46).backgroundColor(Color.Transparent).fontColor(Theme.clay).fontFamily(Theme.boldFont)
            .onClick(() => {
              this.register = !this.register;
              this.session.error = '';
              this.password = '';
            })
          if (this.secretOpen) {
            Column({ space: 7 }) {
              Text('Demo accounts · password cabin-demo')
                .fontFamily(Theme.boldFont).fontSize(13).fontColor(Theme.muted)
              Row({ space: 8 }) {
                ForEach(DEMO_ACCOUNTS, (account: DemoAccount) => {
                  Button(account.label, { type: ButtonType.Capsule })
                    .layoutWeight(1)
                    .height(42)
                    .fontFamily(Theme.boldFont)
                    .fontSize(13)
                    .fontColor(Theme.cocoa)
                    .backgroundColor(Theme.paper)
                    .border({ width: 1, color: Theme.border })
                    .enabled(!this.session.busy)
                    .id('demo-login-' + account.email)
                    .onClick(() => this.demoLogin(account.email))
                }, (account: DemoAccount) => account.email)
                Button('New donor', { type: ButtonType.Capsule })
                  .layoutWeight(1)
                  .height(42)
                  .fontFamily(Theme.boldFont)
                  .fontSize(13)
                  .fontColor(Theme.cocoa)
                  .backgroundColor(Theme.paper)
                  .border({ width: 1, color: Theme.border })
                  .enabled(!this.session.busy)
                  .id('demo-login-new-donor')
                  .onClick(() => this.newDonor())
              }.width('100%')
            }
            .width('100%')
            .margin({ top: 2 })
          }
        } else if (this.session.phase === 'starting') {
          Feedback({ busy: true, notice: 'Opening Charity Cabin' })
        } else if (this.serverOpen) {
          Text('Server connection').fontFamily(Theme.headingFont).fontSize(28).fontColor(Theme.cocoa)
          Field({ label: 'Server address', value: this.server, testId: 'server-origin',
            onEdit: (value: string) => { this.server = value; } })
          Feedback({ busy: this.session.busy, error: this.session.error })
          ActionButton({ label: 'Connect', active: !this.session.busy, onAction: () => { void this.connect(); } })
        } else {
          Feedback({ error: this.session.error })
          ActionButton({ label: 'Retry connection', onAction: () => this.onRetry() })
        }

        if (this.session.phase !== 'starting' && (this.secretOpen || this.serverOpen)) {
          Button(this.serverOpen ? 'Back to account' : 'Server connection')
            .height(44).backgroundColor(Color.Transparent).fontColor(Theme.muted).fontFamily(Theme.boldFont)
            .id('server-settings')
            .enabled(!this.session.busy)
            .onClick(() => this.showServer())
        }
      }
      .width('100%')
      .constraintSize({ maxWidth: 470 })
      .padding({ top: 20, bottom: 22, left: 24, right: 24 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%').height('100%').align(Alignment.Top)
    .scrollBar(BarState.Off)
    .backgroundColor(Theme.cream)
  }
}
