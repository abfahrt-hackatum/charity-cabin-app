let cabinStatsStorage = new LocalStorage();

@Entry(cabinStatsStorage)
@Component
struct CabinStatsCard {
  @LocalStorageProp('hasCabin') hasCabin: string = '0';
  @LocalStorageProp('statsKey') statsKey: string = 'stats0';

  private openApp(): void {
    postCardAction(this, {
      action: 'router',
      bundleName: 'org.charitycabin.app',
      moduleName: 'entry',
      abilityName: 'EntryAbility',
      params: { 'charitycabin.route': 'cabin' }
    });
  }

  build() {
    Stack() {
      if (this.hasCabin === '1') {
        Image('memory://' + this.statsKey)
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Contain)
          .accessibilityLevel('no')
      } else {
        Image($r('app.media.cabin_widget'))
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Contain)
          .accessibilityLevel('no')
      }
      Button('', { type: ButtonType.Normal })
        .width('100%')
        .height('100%')
        .backgroundColor('#01000000')
        .accessibilityText('Open cabin')
        .onClick(() => this.openApp())
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#FFF7EC')
  }
}
