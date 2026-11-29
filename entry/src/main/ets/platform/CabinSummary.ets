import { RoomData } from '../models/Donor';

/** Small, privacy-safe room summary shared by the widget and notifications. */
export interface CabinSummary {
  signedIn: boolean;
  name: string;
  balance: number;
  claimable: number;
  unread: number;
  monthlyAmount: number;
  nextGiftDays: number;
  updatedAt: number;
}

export function emptySummary(): CabinSummary {
  return {
    signedIn: false,
    name: '',
    balance: 0,
    claimable: 0,
    unread: 0,
    monthlyAmount: 0,
    nextGiftDays: 0,
    updatedAt: 0
  };
}

export function summaryFromRoom(room: RoomData): CabinSummary {
  const fullName = room.user.name.trim();
  const firstSpace = fullName.indexOf(' ');
  return {
    signedIn: true,
    name: firstSpace > 0 ? fullName.substring(0, firstSpace) : fullName,
    balance: room.wallet.balance,
    claimable: room.wallet.claimable,
    unread: room.unreadNews,
    monthlyAmount: room.user.monthlyAmount,
    nextGiftDays: room.clock ? Math.max(0, 30 - room.clock.dayInMonth) : 0,
    updatedAt: Date.now()
  };
}

export function normalizeSummary(value: CabinSummary): CabinSummary {
  return {
    signedIn: value.signedIn === true,
    name: typeof value.name === 'string' ? value.name : '',
    balance: Number.isFinite(value.balance) ? value.balance : 0,
    claimable: Number.isFinite(value.claimable) ? value.claimable : 0,
    unread: Number.isFinite(value.unread) ? value.unread : 0,
    monthlyAmount: Number.isFinite(value.monthlyAmount) ? value.monthlyAmount : 0,
    nextGiftDays: Number.isFinite(value.nextGiftDays) ? value.nextGiftDays : 0,
    updatedAt: Number.isFinite(value.updatedAt) ? value.updatedAt : 0
  };
}

export function summaryBinding(summary: CabinSummary): Record<string, string> {
  return {
    'signedIn': summary.signedIn ? '1' : '0',
    'name': summary.name,
    'balance': String(summary.balance),
    'claimable': String(summary.claimable),
    'unread': String(summary.unread),
    'monthly': String(summary.monthlyAmount),
    'nextGift': String(summary.nextGiftDays),
    'updated': String(summary.updatedAt)
  };
}
