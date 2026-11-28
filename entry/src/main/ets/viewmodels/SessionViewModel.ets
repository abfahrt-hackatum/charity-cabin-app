import { common } from '@kit.AbilityKit';
import { http } from '@kit.NetworkKit';
import { Account, Credentials, Health, LoginResult, Registration, Session } from '../models/Account';
import { SessionStore } from '../platform/SessionStore';
import { ApiClient, ApiError, backendOrigin, DEFAULT_ORIGIN, errorMessage } from '../services/ApiClient';

@ObservedV2
export class SessionViewModel {
  @Trace user: Account | null = null;
  @Trace phase: string = 'starting';
  @Trace busy: boolean = false;
  @Trace error: string = '';
  @Trace notice: string = '';
  @Trace origin: string = DEFAULT_ORIGIN;
  api: ApiClient = new ApiClient();
  private store?: SessionStore;

  async open(context: common.UIAbilityContext): Promise<void> {
    this.phase = 'starting';
    this.error = '';
    try {
      this.store = new SessionStore(context);
      this.origin = backendOrigin(this.store.origin());
      this.api = new ApiClient(this.origin);
      const token = await this.store.load(this.origin);
      if (token) {
        this.api.setToken(token);
        await this.refresh();
      }
      this.phase = 'ready';
    } catch (error) {
      if (error instanceof ApiError && error.status === 401) {
        await this.expire();
        this.phase = 'ready';
      } else if (error instanceof ApiError) {
        this.error = error.message;
        this.phase = 'unavailable';
      } else {
        this.error = 'Secure session storage is unavailable. Sign in for this visit.';
        this.phase = 'ready';
      }
    }
  }

  async connect(origin: string): Promise<boolean> {
    if (this.busy) {
      return false;
    }
    this.busy = true;
    this.error = '';
    this.notice = '';
    try {
      const address = backendOrigin(origin);
      const api = new ApiClient(address);
      const health = await api.get<Health>('/health');
      if (health.status !== 'ok') {
        throw new ApiError(0, 'bad_server', 'This server did not return Charity Cabin health data.');
      }
      await this.store?.clear();
      await this.store?.setOrigin(address);
      this.origin = address;
      this.api = api;
      this.phase = 'ready';
      this.notice = 'Server connected.';
      return true;
    } catch (error) {
      this.error = errorMessage(error as Error);
      return false;
    } finally {
      this.busy = false;
    }
  }

  async authenticate(name: string, email: string, password: string, register: boolean): Promise<void> {
    if (this.busy) {
      return;
    }
    this.error = '';
    this.notice = '';
    if (!email.trim() || !password || (register && !name.trim())) {
      this.error = register ? 'Enter your name, email and password.' : 'Enter your email and password.';
      return;
    }
    this.busy = true;
    try {
      const credentials: Credentials = { email: email.trim(), password: password };
      const registration: Registration = { name: name.trim(), email: credentials.email, password: password };
      const result = await this.api.send<LoginResult>(
        register ? '/auth/register' : '/auth/login', http.RequestMethod.POST, register ? registration : credentials
      );
      this.api.setToken(result.token);
      try {
        await this.store?.save(this.origin, result.token);
      } catch (_) {
        this.notice = 'This device could not remember the session. Sign in again after restarting.';
      }
      this.user = result.user;
    } catch (error) {
      this.error = errorMessage(error as Error);
    } finally {
      this.busy = false;
    }
  }

  async refresh(): Promise<void> {
    const session = await this.api.get<Session>('/auth/session');
    this.user = session.user;
  }

  async signOut(): Promise<void> {
    if (this.busy) {
      return;
    }
    this.busy = true;
    this.notice = '';
    this.error = '';
    try {
      await this.store?.clear();
      try {
        await this.api.delete('/auth/session');
      } catch (error) {
        if (!(error instanceof ApiError && error.status === 401)) {
          this.notice = 'Signed out on this device. The server could not be reached to revoke the session.';
        }
      }
      this.api.setToken('');
      this.user = null;
    } catch (_) {
      this.notice = 'The device could not clear the saved session. Try signing out again.';
    } finally {
      this.busy = false;
    }
  }

  async expire(): Promise<void> {
    this.api.setToken('');
    this.user = null;
    try {
      await this.store?.clear();
    } catch (_) {
      // The server already rejected this token. Never continue using it.
    }
    this.error = 'Your session ended. Sign in again.';
  }
}
