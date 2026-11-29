import { common } from '@kit.AbilityKit';
import { image } from '@kit.ImageKit';
import { RoomData, RoomLayer } from '../models/Donor';
import { disableWallpaperSync, installCabinWallpaper, renderCabinWallpaper, saveCabinWallpaper,
  wallpaperSyncEnabled } from '../platform/CabinWallpaper';
import { exportLiveCabin } from '../platform/LiveCabinTheme';
import { ApiClient } from '../services/ApiClient';
import { ActionButton, Feedback, PageHeader } from '../ui/Controls';
import { Theme } from '../ui/Theme';
import { ActionState } from '../viewmodels/ActionState';

@ComponentV2
export struct Wallpaper {
  @Require @Param api: ApiClient;
  @Require @Param owner: string;
  @Event onBack: () => void = () => {};
  @Event onSessionExpired: () => void = () => {};
  @Local private state: ActionState = new ActionState();
  @Local private preview?: image.PixelMap;
  @Local private syncing: boolean = false;
  @Local private manualOnly: boolean = false;
  private layers: RoomLayer[] = [];
  private visible: boolean = false;

  aboutToAppear(): void {
    this.visible = true;
    void this.load();
  }

  aboutToDisappear(): void {
    this.visible = false;
    void this.preview?.release().catch(() => {});
    this.preview = undefined;
  }

  private context(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  private async load(): Promise<void> {
    const context = this.context();
    await this.state.run(async () => {
      const room = await this.api.get<RoomData>('/room');
      const preview = await renderCabinWallpaper(context, this.api, room.layers);
      if (!this.visible) {
        await preview.release();
        return;
      }
      this.layers = room.layers;
      this.preview = preview;
      this.syncing = await wallpaperSyncEnabled(context, this.owner);
    }, this.onSessionExpired);
  }

  private async apply(): Promise<void> {
    const pixelMap = this.preview;
    if (!pixelMap) {
      return;
    }
    const context = this.context();
    await this.state.run(async () => {
      const result = await installCabinWallpaper(context, this.owner, this.layers, pixelMap);
      this.syncing = result === 'sync';
      this.manualOnly = result === 'unavailable';
      if (this.syncing) {
        this.state.notice = 'Wallpaper set. It will refresh as you use Charity Cabin.';
      } else if (this.manualOnly) {
        this.state.notice = 'This device requires you to set it from Gallery.';
      } else {
        this.state.notice = 'Wallpaper set. This device supports one-time updates.';
      }
    }, this.onSessionExpired);
  }

  private async stop(): Promise<void> {
    await this.state.run(async () => {
      await disableWallpaperSync(this.context());
      this.syncing = false;
      this.state.notice = 'Updates paused. The current wallpaper stays in place.';
    }, this.onSessionExpired);
  }

  private async exportTheme(): Promise<void> {
    const preview = this.preview;
    if (!preview) return;
    const context = this.context();
    await this.state.run(async () => {
      const saved = await exportLiveCabin(context, this.api, this.layers, preview);
      this.state.notice = saved ? 'Saved theme sources. Use Huawei Theme Studio Pro to apply the animated home.' :
        'Export canceled.';
    }, this.onSessionExpired);
  }

  private async save(): Promise<void> {
    const pixelMap = this.preview;
    if (!pixelMap) {
      return;
    }
    const context = this.context();
    await this.state.run(async () => {
      const saved = await saveCabinWallpaper(context, pixelMap);
      this.state.notice = saved
        ? 'Saved to Gallery. Open the image and choose Set as wallpaper → Home screen.'
        : 'Save canceled.';
    }, this.onSessionExpired);
  }

  build() {
    Column() {
      PageHeader({ label: 'Cabin wallpaper', onBack: this.onBack })
      Scroll() {
        Column({ space: 15 }) {
          if (this.preview) {
            Image(this.preview).objectFit(ImageFit.Contain).width('100%').height('45%')
              .constraintSize({ minHeight: 288, maxHeight: 380 }).borderRadius(21)
              .backgroundColor(Theme.sand).alt('Your whole cabin, centered in a home-screen wallpaper')
              .id('cabin-wallpaper-preview')
            ActionButton({ label: 'Export live wallpaper for Themes', active: !this.state.busy,
              testId: 'export-live-cabin', onAction: () => { void this.exportTheme(); } })
            Text('For Huawei theme creators. Export the room, Mochi’s hops and any animated fireplace. Applying the home requires Huawei’s theme tools.')
              .fontFamily(Theme.bodyFont).fontSize(14).fontColor(Theme.muted).textAlign(TextAlign.Center)
            Text(this.syncing ? 'Your home-screen wallpaper updates when Charity Cabin syncs your room.'
              : 'Put your cabin on your home screen. Your entire room fits in the center.')
              .fontFamily(Theme.bodyFont).fontSize(15).fontColor(Theme.muted).textAlign(TextAlign.Center)
            if (this.syncing) {
              ActionButton({ label: 'Stop automatic updates', active: !this.state.busy, secondary: true,
                testId: 'stop-wallpaper-sync', onAction: () => { void this.stop(); } })
            } else if (!this.manualOnly) {
              ActionButton({ label: 'Set still wallpaper', secondary: true, active: !this.state.busy,
                testId: 'apply-cabin-wallpaper', onAction: () => { void this.apply(); } })
            }
            ActionButton({ label: 'Save still image to Gallery', secondary: !this.manualOnly, active: !this.state.busy,
              testId: 'save-cabin-wallpaper', onAction: () => { void this.save(); } })
          }
          Feedback({ busy: this.state.busy, error: this.state.error, notice: this.state.notice })
          if (!this.preview && this.state.error) {
            ActionButton({ label: 'Try again', secondary: true, onAction: () => { void this.load(); } })
          }
        }.width('100%').constraintSize({ maxWidth: 400 }).padding({ left: 20, right: 20, bottom: 24 })
      }.width('100%').layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
    }.width('100%').height('100%').backgroundColor(Theme.cream)
  }
}
