import { ActionButton, Feedback, Field } from '../ui/Controls';
import { Theme } from '../ui/Theme';
import { SessionViewModel } from '../viewmodels/SessionViewModel';

@ComponentV2
export struct SignIn {
  @Require @Param session: SessionViewModel;
  @Event onRetry: () => void = () => {};
  @Local register: boolean = false;
  @Local serverOpen: boolean = false;
  @Local server: string = '';
  @Local name: string = '';
  @Local email: string = '';
  @Local password: string = '';

  private showServer(): void {
    this.server = this.session.origin;
    this.serverOpen = !this.serverOpen;
    this.session.error = '';
    this.session.notice = '';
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

        if (this.session.phase !== 'starting') {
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
