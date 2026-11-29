import { describe, expect, it } from '@ohos/hypium';
import { CabinSummary } from '../main/ets/platform/CabinSummary';
import { selectCopy, shouldNotifyInactivity } from '../main/ets/platform/CabinNoticeCopy';

function summary(claimable: number): CabinSummary {
  return {
    signedIn: true,
    name: 'Alex',
    balance: 221,
    claimable: claimable,
    unread: 0,
    monthlyAmount: 10,
    nextGiftDays: 12,
    updatedAt: 1
  };
}

export default function cabinNoticeCopyTest() {
  describe('CabinNoticeCopy', () => {
    it('prefersReadyGlimmers', 0, () => {
      const copy = selectCopy(summary(25), 'inactivity', 3);
      expect(copy.title).assertEqual('Your Glimmers are ready');
      expect(copy.text).assertContain('25 Glimmers');
    });

    it('usesMochiWhenNothingIsClaimable', 0, () => {
      const copy = selectCopy(summary(0), 'inactivity', 3);
      expect(copy.title).assertEqual('Mochi is missing you');
      expect(copy.text).assertContain('3 days');
    });

    it('fastForwardHasOneCopyForTheWholeSkip', 0, () => {
      const copy = selectCopy(summary(0), 'fast-forward', 30);
      expect(copy.text).assertContain('30 days');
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
