import { ApplicationStateChangeCallback, common } from '@kit.AbilityKit';
import { Cabin } from '../screens/Cabin';
import { Impact } from '../screens/Impact';
import { Onboarding } from '../screens/Onboarding';
import { Postcard } from '../screens/Postcard';
import { Settings } from '../screens/Settings';
import { OfferPreview, Shop } from '../screens/Shop';
import { SignIn } from '../screens/SignIn';
import { Studio } from '../screens/Studio';
import { Vinyl } from '../screens/Vinyl';
import { Wallpaper } from '../screens/Wallpaper';
import { disableWallpaperSync } from '../platform/CabinWallpaper';
import { CabinNotice } from '../platform/CabinNotice';
import { RouteIntent } from '../platform/RouteIntent';
import { publishSignedOut } from '../platform/WidgetPublisher';
import { ApiError, errorMessage } from '../services/ApiClient';
import { CabinAnimation } from '../ui/CabinScene';
import { Feedback } from '../ui/Controls';
import { Theme } from '../ui/Theme';
import { SessionViewModel } from '../viewmodels/SessionViewModel';

@Entry
@ComponentV2
struct Index {
  @Local private session: SessionViewModel = new SessionViewModel();
  @Local private stack: NavPathStack = new NavPathStack();
  @Local private revision: number = 0;
  @Local private cabinVisible: boolean = true;
  @Local private foreground: boolean = true;
  @Local private cabinNote: string = '';
  @Local private cabinAnimation?: CabinAnimation;
  @Local private inactiveDays: number = 0;
  private onboardingBack: () => boolean = () => false;
  private cabinBack: () => boolean = () => false;
  private routeEvent: (route: string) => void = (route: string) => { this.applyRoute(route); };

  onBackPress(): boolean {
    return this.onboardingBack() || (this.stack.size() === 0 && this.cabinBack());
  }

  private appState: ApplicationStateChangeCallback = {
    onApplicationForeground: () => {
      this.foreground = true;
      this.inactiveDays = CabinNotice.markForeground(this.context());
      void CabinNotice.clear(this.context());
      if (this.session.user?.onboarded && this.session.user.role === 'donor' && this.stack.size() === 0) {
        this.cabinNote = '';
        this.cabinAnimation = undefined;
        this.revision++;
      }
    },
    onApplicationBackground: () => {
      this.foreground = false;
      CabinNotice.markActive(this.context());
    }
  };

  aboutToAppear(): void {
    const fonts = this.getUIContext().getFont();
    fonts.registerFont({ familyName: Theme.headingFont, familySrc: $rawfile('fredoka-600.ttf') });
    fonts.registerFont({ familyName: Theme.bodyFont, familySrc: $rawfile('nunito-400.ttf') });
    fonts.registerFont({ familyName: Theme.boldFont, familySrc: $rawfile('nunito-700.ttf') });
    this.context().getApplicationContext().on('applicationStateChange', this.appState);
    this.context().eventHub.on('charitycabin.route', this.routeEvent);
    void this.restore();
  }

  aboutToDisappear(): void {
    this.context().getApplicationContext().off('applicationStateChange', this.appState);
    this.context().eventHub.off('charitycabin.route', this.routeEvent);
  }

  private context(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  private wallpaperOwner(): string {
    return this.session.user ? this.session.api.address() + '|' + this.session.user.id : '';
  }

  private async restore(): Promise<void> {
    this.inactiveDays = CabinNotice.markForeground(this.context());
    await this.session.open(this.context());
    this.applyRoute(RouteIntent.take());
  }

  private applyRoute(route: string): void {
    const user = this.session.user;
    if (!route || !user || user.role !== 'donor' || !user.onboarded) {
      return;
    }
    if (route === 'cabin') {
      this.toCabin('');
    } else if (route === 'impact') {
      this.navigate('impact');
    }
  }

  private navigate(path: string, parameter: string = ''): void {
    this.cabinNote = '';
    this.cabinAnimation = undefined;
    this.stack.pushPathByName(path, parameter);
    this.cabinVisible = false;
  }

  private back(): void {
    this.stack.pop();
    this.cabinVisible = this.stack.size() === 0;
    this.revision++;
  }

  private toCabin(note: string, animation?: CabinAnimation): void {
    this.cabinNote = note;
    this.cabinAnimation = animation;
    this.stack.clear();
    this.cabinVisible = true;
    this.revision++;
  }

  private async signOut(): Promise<void> {
    await this.session.signOut();
    if (!this.session.user) {
      await CabinNotice.clear(this.context());
      await publishSignedOut(this.context());
      void disableWallpaperSync(this.context()).catch(() => {});
      this.stack.clear();
      this.cabinVisible = true;
    }
  }

  private expire(): void {
    this.stack.clear();
    this.cabinVisible = true;
    void CabinNotice.clear(this.context());
    void publishSignedOut(this.context());
    void this.session.expire();
  }

  private async completeOnboarding(): Promise<void> {
    try {
      await this.session.refresh();
      this.cabinNote = 'Welcome! Mochi just moved in. Collect your first glimmers below.';
    } catch (error) {
      if (error instanceof ApiError && error.status === 401) {
        this.expire();
      } else {
        this.session.notice = errorMessage(error as Error);
      }
    }
  }

  @Builder
  destination(route: string, parameter: Object) {
    NavDestination() {
      if (route === 'shop') {
        Shop({ api: this.session.api, onBack: () => this.back(),
          openOffer: (id: string) => this.navigate('offer', id), onSessionExpired: () => this.expire() })
      } else if (route === 'offer') {
        OfferPreview({ api: this.session.api, itemId: parameter as string,
          onBack: () => this.back(), onPlaced: (id: string, note: string) => {
            this.toCabin(note, id ? { id: id, kind: 'place' } : undefined);
          },
          onSessionExpired: () => this.expire() })
      } else if (route === 'vinyl') {
        Vinyl({ api: this.session.api, onBack: () => this.back(),
          onPlayed: (note: string) => this.toCabin(note, { id: 'record-player', kind: 'focus' }), onSessionExpired: () => this.expire() })
      } else if (route === 'impact') {
        Impact({ api: this.session.api, onBack: () => this.back(), onSettings: () => this.navigate('settings'),
          onPostcard: () => this.navigate('postcard'), onSessionExpired: () => this.expire() })
      } else if (route === 'postcard') {
        Postcard({ api: this.session.api, onBack: () => this.back(), onSessionExpired: () => this.expire() })
      } else if (route === 'wallpaper') {
        Wallpaper({ api: this.session.api, owner: this.wallpaperOwner(), onBack: () => this.back(),
          onSessionExpired: () => this.expire() })
      } else if (route === 'settings') {
        Settings({ api: this.session.api, accountNote: this.session.notice, signingOut: this.session.busy,
          onWallpaper: () => this.navigate('wallpaper'), onBack: () => this.back(), onSignOut: () => { void this.signOut(); },
          onSessionExpired: () => this.expire() })
      }
    }.hideTitleBar(true).backgroundColor(Theme.cream)
      .onBackPressed(() => { this.back(); return true; })
  }

  build() {
    Column() {
      if (this.session.user?.role === 'ngo') {
        Studio({ api: this.session.api, name: this.session.user.name,
          onSignOut: () => { void this.signOut(); }, onSessionExpired: () => this.expire() })
      } else if (this.session.user?.onboarded) {
        Navigation(this.stack) {
          Cabin({ api: this.session.api, revision: this.revision, noticeDays: this.inactiveDays,
            wallpaperOwner: this.wallpaperOwner(),
            roomVisible: this.cabinVisible && this.foreground, returnNote: this.cabinNote, returnAnimation: this.cabinAnimation, onNavigate: (route: string, parameter: string) => this.navigate(route, parameter),
            onBackHandler: (handler: () => boolean) => { this.cabinBack = handler; },
            onSessionExpired: () => this.expire() })
        }.hideTitleBar(true).mode(NavigationMode.Stack).navDestination(this.destination)
          .width('100%').height('100%').backgroundColor(Theme.cream)
      } else if (this.session.user) {
        if (this.session.notice) {
          Feedback({ notice: this.session.notice })
        }
        Onboarding({ api: this.session.api, onCompleted: () => { void this.completeOnboarding(); },
          onBackHandler: (handler: () => boolean) => { this.onboardingBack = handler; }, onSessionExpired: () => this.expire() })
      } else {
        SignIn({ session: this.session, onRetry: () => this.restore() })
      }
    }.width('100%').height('100%').backgroundColor(Theme.cream)
  }
}
