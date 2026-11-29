import { common, Context, Want, WantAgent, wantAgent } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { notificationManager } from '@kit.NotificationKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { PostcardData, RoomData } from '../models/Donor';
import { ApiClient } from '../services/ApiClient';
import { CabinSummary, summaryFromRoom } from './CabinSummary';
import {
  NOTICE_ID,
  selectCopy,
  shouldNotifyInactivity
} from './CabinNoticeCopy';
import { publishCabin } from './WidgetPublisher';
import { statsFromRoom } from './WidgetStats';

const DOMAIN: number = 0x0000;
const TAG: string = 'CabinNotice';
const STORE_NAME: string = 'charity_cabin_notice';
const ENABLED_KEY: string = 'enabled';
const ACTIVE_KEY: string = 'lastActiveAt';
const NOTICE_AT_KEY: string = 'lastNoticeAt';
const NOTICE_TRIGGER_KEY: string = 'lastNoticeTrigger';
const DAY_MS: number = 24 * 60 * 60 * 1000;

function settings(context: Context): preferences.Preferences {
  return preferences.getPreferencesSync(context, { name: STORE_NAME });
}

async function updateCabinWidget(context: common.UIAbilityContext, api: ApiClient, room: RoomData): Promise<void> {
  try {
    const postcard = await api.get<PostcardData>('/share');
    await publishCabin(context, api, room.layers, statsFromRoom(room, postcard.stats.totalCents));
  } catch (_) {
    // Leave the last rendered card in place when the share summary is unavailable.
  }
}

async function settlePermission(): Promise<void> {
  await new Promise<void>((resolve: () => void) => {
    setTimeout(() => resolve(), 250);
  });
}

export class CabinNotice {
  /** Records the last time the app was active; returns the gap in whole days. */
  static markForeground(context: Context): number {
    const store = settings(context);
    const lastActive = store.getSync(ACTIVE_KEY, 0) as number;
    const now = Date.now();
    const days = lastActive > 0 ? Math.floor((now - lastActive) / DAY_MS) : 0;
    store.putSync(ACTIVE_KEY, now);
    void store.flush();
    return days;
  }

  /** Records activity without changing the inactivity gap. */
  static markActive(context: Context): void {
    const store = settings(context);
    store.putSync(ACTIVE_KEY, Date.now());
    void store.flush();
  }

  static isEnabled(context: Context): boolean {
    try {
      const optedIn = settings(context).getSync(ENABLED_KEY, false) as boolean;
      return optedIn && notificationManager.isNotificationEnabledSync();
    } catch (_) {
      return false;
    }
  }

  static async setEnabled(context: common.UIAbilityContext, enabled: boolean): Promise<boolean> {
    const store = settings(context);
    if (!enabled) {
      store.putSync(ENABLED_KEY, false);
      await store.flush();
      await CabinNotice.clear(context);
      return false;
    }
    let granted = false;
    try {
      granted = notificationManager.isNotificationEnabledSync();
      if (!granted) {
        await notificationManager.requestEnableNotification(context);
        for (let attempt = 0; attempt < 4 && !granted; attempt++) {
          await settlePermission();
          granted = notificationManager.isNotificationEnabledSync();
        }
      }
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'notification permission failed: %{public}s', JSON.stringify(error));
      granted = false;
    }
    store.putSync(ENABLED_KEY, granted);
    await store.flush();
    return granted;
  }

  static async openSettings(context: common.UIAbilityContext): Promise<void> {
    try {
      await notificationManager.openNotificationSettings(context);
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'openNotificationSettings failed: %{public}s', JSON.stringify(error));
    }
  }

  static async evaluate(context: common.UIAbilityContext, summary: CabinSummary, inactiveDays: number): Promise<boolean> {
    const store = settings(context);
    const lastNoticeAt = store.getSync(NOTICE_AT_KEY, 0) as number;
    const lastTrigger = store.getSync(NOTICE_TRIGGER_KEY, '') as string;
    if (!shouldNotifyInactivity(Date.now(), inactiveDays, lastNoticeAt, lastTrigger,
      CabinNotice.isEnabled(context))) {
      return false;
    }
    return CabinNotice.publish(context, summary, 'inactivity', inactiveDays);
  }

  static async onFastForward(context: common.UIAbilityContext, api: ApiClient, days: number): Promise<boolean> {
    const room = await api.get<RoomData>('/room');
    const summary = summaryFromRoom(room);
    await updateCabinWidget(context, api, room);
    if (!CabinNotice.isEnabled(context)) {
      return false;
    }
    return CabinNotice.publish(context, summary, 'fast-forward', days);
  }

  static async preview(context: common.UIAbilityContext, api: ApiClient): Promise<boolean> {
    if (!CabinNotice.isEnabled(context)) {
      return false;
    }
    const room = await api.get<RoomData>('/room');
    const summary = summaryFromRoom(room);
    await updateCabinWidget(context, api, room);
    return CabinNotice.publish(context, summary, 'preview', 0);
  }

  static async clear(context: Context): Promise<void> {
    try {
      await notificationManager.cancel(NOTICE_ID);
    } catch (_) {
      // No current notification.
    }
  }

  private static async publish(context: common.UIAbilityContext, summary: CabinSummary,
    trigger: 'inactivity' | 'fast-forward' | 'preview', days: number): Promise<boolean> {
    if (!CabinNotice.isEnabled(context)) {
      return false;
    }
    const copy = selectCopy(summary, trigger, days);
    const agent = await CabinNotice.buildAgent();
    try {
      await notificationManager.addSlot(notificationManager.SlotType.SERVICE_INFORMATION);
    } catch (_) {
      // The slot may already exist.
    }
    const request: notificationManager.NotificationRequest = {
      id: NOTICE_ID,
      notificationSlotType: notificationManager.SlotType.SERVICE_INFORMATION,
      content: {
        notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
        normal: {
          title: copy.title,
          text: copy.text
        }
      },
      wantAgent: agent,
      actionButtons: [
        {
          title: 'Open cabin',
          wantAgent: agent
        }
      ]
    };
    try {
      await notificationManager.publish(request);
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'publish failed: %{public}s', JSON.stringify(error));
      return false;
    }
    const store = settings(context);
    store.putSync(NOTICE_AT_KEY, Date.now());
    store.putSync(NOTICE_TRIGGER_KEY, trigger);
    await store.flush();
    hilog.info(DOMAIN, TAG, 'published %{public}s', trigger);
    return true;
  }

  private static async buildAgent(): Promise<WantAgent> {
    const want: Want = {
      bundleName: 'org.charitycabin.app',
      abilityName: 'EntryAbility',
      parameters: {
        'charitycabin.route': 'cabin',
        'charitycabin.source': 'notification'
      }
    };
    const info: wantAgent.WantAgentInfo = {
      wants: [want],
      actionType: wantAgent.OperationType.START_ABILITY,
      requestCode: NOTICE_ID,
      actionFlags: [wantAgent.WantAgentFlags.CONSTANT_FLAG]
    };
    return await wantAgent.getWantAgent(info);
  }
}
