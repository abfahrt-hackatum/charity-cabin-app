import { Context } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { fileIo } from '@kit.CoreFileKit';
import { RoomData } from '../models/Donor';

export interface WidgetStats {
  totalGiven: string;
  glimmers: string;
  nextGift: string;
  updatedAt: number;
}

export function emptyStats(): WidgetStats {
  return { totalGiven: '—', glimmers: '—', nextGift: '—', updatedAt: 0 };
}

function money(cents: number): string {
  if (!Number.isFinite(cents) || cents <= 0) {
    return '€0';
  }
  return cents % 100 === 0 ? '€' + Math.round(cents / 100) : '€' + (cents / 100).toFixed(2);
}

export function statsFromRoom(room: RoomData, totalGivenCents: number): WidgetStats {
  const next = room.clock ? Math.max(0, 30 - room.clock.dayInMonth) : 0;
  return {
    totalGiven: money(totalGivenCents),
    glimmers: String(room.wallet.balance),
    nextGift: next > 0 ? String(next) + (next === 1 ? ' day' : ' days') : 'Today',
    updatedAt: Date.now()
  };
}


function statsPath(context: Context): string {
  return context.filesDir + '/cabin-widget-stats.json';
}

export function readStatsFile(context: Context): WidgetStats {
  try {
    const file = fileIo.openSync(statsPath(context), fileIo.OpenMode.READ_ONLY);
    try {
      const buffer = new ArrayBuffer(4096);
      const read = fileIo.readSync(file.fd, buffer);
      if (read <= 0) {
        return emptyStats();
      }
      const raw = new util.TextDecoder().decodeToString(new Uint8Array(buffer.slice(0, read)));
      const parsed = JSON.parse(raw) as WidgetStats;
      return {
        totalGiven: typeof parsed.totalGiven === 'string' ? parsed.totalGiven : '—',
        glimmers: typeof parsed.glimmers === 'string' ? parsed.glimmers : '—',
        nextGift: typeof parsed.nextGift === 'string' ? parsed.nextGift : '—',
        updatedAt: Number.isFinite(parsed.updatedAt) ? parsed.updatedAt : 0
      };
    } finally {
      fileIo.closeSync(file.fd);
    }
  } catch (_) {
    return emptyStats();
  }
}

export async function writeStatsFile(context: Context, stats: WidgetStats): Promise<void> {
  const file = fileIo.openSync(statsPath(context),
    fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
  try {
    fileIo.writeSync(file.fd, JSON.stringify(stats));
  } finally {
    fileIo.closeSync(file);
  }
}
