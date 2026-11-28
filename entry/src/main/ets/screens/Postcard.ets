import { PostcardData, PostcardNgo } from '../models/Donor';
import { copyPostcardSummary, savePostcard } from '../platform/PostcardExport';
import { ApiClient } from '../services/ApiClient';
import { CabinScene } from '../ui/CabinScene';
import { ActionButton, Feedback, PageHeader } from '../ui/Controls';
import { euros, Theme } from '../ui/Theme';
import { ActionState } from '../viewmodels/ActionState';

const POSTCARD_ID: string = 'postcard-render';

@ComponentV2
export struct Postcard {
  @Require @Param api: ApiClient;
  @Event onBack: () => void = () => {};
  @Event onSessionExpired: () => void = () => {};
  @Local private state: ActionState = new ActionState();
  @Local private data?: PostcardData = undefined;
  @Local private loaded: string[] = [];
  @Local private missing: string[] = [];

  aboutToAppear(): void {
    void this.load();
  }

  private async load(): Promise<void> {
    await this.state.run(async () => {
      this.data = await this.api.get<PostcardData>('/share');
    }, this.onSessionExpired);
  }

  private ready(): boolean {
    return !!this.data && this.loaded.length >= this.data.layers.length + 2 && this.missing.length === 0;
  }

  private async save(): Promise<void> {
    if (!this.ready()) {
      return;
    }
    await this.state.run(async () => {
      const result = await savePostcard(this.getUIContext(), POSTCARD_ID);
      this.state.notice = result ? 'Postcard saved as PNG.' : 'Save canceled.';
    }, this.onSessionExpired);
  }

  private async copy(data: PostcardData): Promise<void> {
    await this.state.run(async () => {
      const names = data.stats.ngos.map((org: PostcardNgo) => org.name).join(', ');
      await copyPostcardSummary('My Charity Cabin has grown with ' + euros(data.stats.totalCents) + ' in monthly gifts.' +
        (names ? ' Supporting ' + names + '.' : ''));
      this.state.notice = 'Impact summary copied.';
    }, this.onSessionExpired);
  }

  @Builder
  card(data: PostcardData) {
    Column({ space: 8 }) {
      Row({ space: 7 }) {
        Image($rawfile('cabin-mark.svg')).width(23).height(23).accessibilityLevel('no')
        Text('Charity Cabin').fontFamily(Theme.headingFont).fontSize(19).fontColor(Theme.cocoa)
      }
      CabinScene({ api: this.api, layers: data.layers, onMediaLoad: (id: string) => {
        if (!this.loaded.includes(id)) {
          this.loaded = [...this.loaded, id];
        }
      }, onMediaError: (id: string) => { this.missing = [...this.missing, id]; } })
        .width('100%').backgroundColor('#F8E7D3').borderRadius(16).clip(true)
      Text(euros(data.stats.totalCents) + ' given')
        .fontFamily(Theme.headingFont).fontSize(31).fontColor(Theme.cocoa)
      Text(data.stats.name + '’s cabin').fontFamily(Theme.boldFont).fontSize(16).fontColor(Theme.cocoa)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      if (data.stats.since) {
        Text('Giving since ' + new Date(data.stats.since).toLocaleDateString())
          .fontFamily(Theme.bodyFont).fontSize(14).fontColor(Theme.muted)
      }
      if (data.stats.ngos.length) {
        Text(data.stats.ngos.map((org: PostcardNgo) => org.name).join('  •  '))
          .fontFamily(Theme.boldFont).fontSize(14).fontColor(Theme.sage).textAlign(TextAlign.Center)
          .maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })
      }
    }.width('100%').constraintSize({ maxWidth: 330 }).padding(17)
      .borderRadius(20).border({ width: 1, color: Theme.border }).backgroundColor(Theme.paper)
      .id(POSTCARD_ID)
  }

  build() {
    Column() {
      PageHeader({ label: 'Share your cabin', onBack: () => this.onBack() })
      Scroll() {
        Column({ space: 13 }) {
          if (this.data) {
            this.card(this.data)
            Text('Your postcard includes your name, cabin, giving total and organisations.')
              .fontFamily(Theme.bodyFont).fontSize(14).fontColor(Theme.muted).textAlign(TextAlign.Center)
            if (this.missing.length) {
              Text('Some cabin art could not load. Copy the summary or reopen the postcard to try again.')
                .fontFamily(Theme.bodyFont).fontSize(14).fontColor(Theme.clay)
            }
            ActionButton({ label: 'Save postcard', testId: 'save-postcard', active: !this.state.busy && this.ready(),
              onAction: () => { void this.save(); } })
            ActionButton({ label: 'Copy impact summary', testId: 'copy-postcard', active: !this.state.busy,
              secondary: true, onAction: () => { if (this.data) void this.copy(this.data); } })
          } else if (this.state.error) {
            ActionButton({ label: 'Try again', secondary: true, onAction: () => { void this.load(); } })
          }
          Feedback({ busy: this.state.busy, error: this.state.error, notice: this.state.notice })
        }.width('100%').constraintSize({ maxWidth: 480 }).padding({ left: 18, right: 18, top: 12, bottom: 24 })
      }.width('100%').layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
    }.width('100%').height('100%').backgroundColor(Theme.cream)
  }
}
