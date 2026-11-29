import { describe, expect, it } from '@ohos/hypium';
import { RoomData } from '../../../main/ets/models/Donor';
import { emptySummary, summaryBinding, summaryFromRoom } from '../../../main/ets/platform/CabinSummary';
import { selectCopy, shouldNotifyInactivity } from '../../../main/ets/platform/CabinNoticeCopy';

function room(): RoomData {
  return {
    layers: [],
    unreadNews: 3,
    wallet: { earned: 300, claimable: 25, balance: 221, spendable: 275 },
    clock: { currentMonth: 2, dayInMonth: 18, elapsedDays: 48 },
    user: { name: 'Alex Rivera', monthlyAmount: 10, signupBonus: 50, timeOffsetDays: 0 }
  };
}

export default function cabinSummaryTest() {
  describe('CabinSummary', () => {
    it('mapsRoomToSafeSummary', 0, () => {
      const summary = summaryFromRoom(room());
      expect(summary.signedIn).assertTrue();
      expect(summary.name).assertEqual('Alex');
      expect(summary.balance).assertEqual(221);
      expect(summary.claimable).assertEqual(25);
      expect(summary.nextGiftDays).assertEqual(12);
      expect(summaryBinding(summary).balance).assertEqual('221');
    });

    it('signedOutSummaryHasNoDonorData', 0, () => {
      const summary = emptySummary();
      expect(summary.signedIn).assertFalse();
      expect(summaryBinding(summary).name).assertEqual('');
    });

    it('prefersReadyGlimmers', 0, () => {
      const copy = selectCopy(summaryFromRoom(room()), 'inactivity', 3);
      expect(copy.title).assertEqual('Your Glimmers are ready');
      expect(copy.text).assertContain('25 Glimmers');
    });

    it('inactivityNeedsThreeDaysAndIsDeduped', 0, () => {
      const now = 10 * 24 * 60 * 60 * 1000;
      expect(shouldNotifyInactivity(now, 2, 0, '', true)).assertFalse();
      expect(shouldNotifyInactivity(now, 3, 0, '', true)).assertTrue();
      expect(shouldNotifyInactivity(now, 3, now - 60 * 60 * 1000, 'inactivity', true)).assertFalse();
      expect(shouldNotifyInactivity(now, 3, now - 60 * 1000, 'fast-forward', true)).assertFalse();
    });
  });
}
