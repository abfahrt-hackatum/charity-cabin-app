import { ApiError, errorMessage } from '../services/ApiClient';

@ObservedV2
export class ActionState {
  @Trace busy: boolean = false;
  @Trace error: string = '';
  @Trace notice: string = '';

  async run(action: () => Promise<void>, onSessionExpired: () => void): Promise<void> {
    if (this.busy) {
      return;
    }
    this.busy = true;
    this.error = '';
    this.notice = '';
    try {
      await action();
    } catch (error) {
      if (error instanceof ApiError && error.status === 401) {
        onSessionExpired();
      } else {
        this.error = errorMessage(error as Error);
      }
    } finally {
      this.busy = false;
    }
  }
}
