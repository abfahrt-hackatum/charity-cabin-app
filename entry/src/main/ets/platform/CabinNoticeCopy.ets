import { CabinSummary } from './CabinSummary';

export const NOTICE_ID: number = 7001;
export const INACTIVITY_DAYS: number = 3;
export const NOTICE_WINDOW_MS: number = 24 * 60 * 60 * 1000;
export const FAST_FORWARD_SUPPRESS_MS: number = 60 * 1000;

export type NoticeTrigger = 'inactivity' | 'fast-forward' | 'preview';

export interface NoticeCopy {
  title: string;
  text: string;
}

function daysLabel(days: number): string {
  const safe = Math.max(0, Math.floor(days));
  return safe + (safe === 1 ? ' day' : ' days');
}

export function selectCopy(summary: CabinSummary, trigger: NoticeTrigger, days: number): NoticeCopy {
  if (summary.claimable > 0) {
    const count = Math.floor(summary.claimable);
    const who = summary.name ? summary.name + ', you have ' : 'You have ';
    return {
      title: 'Your Glimmers are ready',
      text: who + count + (count === 1 ? ' Glimmer' : ' Glimmers') + ' waiting in your cabin. Come collect them.'
    };
  }
  if (trigger === 'inactivity') {
    return {
      title: 'Mochi is missing you',
      text: 'Your cabin has been quiet for ' + daysLabel(days) + '. Come say hello.'
    };
  }
  if (trigger === 'fast-forward') {
    return {
      title: 'Mochi is missing you',
      text: 'Your cabin moved forward ' + daysLabel(days) + '. Come see what is new.'
    };
  }
  return {
    title: 'Mochi is missing you',
    text: 'Come see what is new in your cabin.'
  };
}

export function shouldNotifyInactivity(now: number, inactiveDays: number, lastNoticeAt: number,
  lastNoticeTrigger: string, enabled: boolean): boolean {
  if (!enabled || inactiveDays < INACTIVITY_DAYS) {
    return false;
  }
  if (lastNoticeAt > 0 && now - lastNoticeAt < NOTICE_WINDOW_MS) {
    return false;
  }
  if (lastNoticeTrigger === 'fast-forward' && lastNoticeAt > 0 &&
    now - lastNoticeAt < FAST_FORWARD_SUPPRESS_MS) {
    return false;
  }
  return true;
}
