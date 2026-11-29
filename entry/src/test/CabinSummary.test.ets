import { describe, expect, it } from '@ohos/hypium';
import { RoomData } from '../main/ets/models/Donor';
import { emptySummary, summaryBinding, summaryFromRoom } from '../main/ets/platform/CabinSummary';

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
      expect(summary.unread).assertEqual(3);
      expect(summary.monthlyAmount).assertEqual(10);
      expect(summary.nextGiftDays).assertEqual(12);
      expect(summaryBinding(summary).balance).assertEqual('221');
    });

    it('signedOutSummaryHasNoDonorData', 0, () => {
      const summary = emptySummary();
      expect(summary.signedIn).assertFalse();
      expect(summary.balance).assertEqual(0);
      expect(summaryBinding(summary).name).assertEqual('');
    });
  });
}
