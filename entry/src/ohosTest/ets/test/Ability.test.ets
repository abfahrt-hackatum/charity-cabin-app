import { describe, expect, it } from '@ohos/hypium';
import { Allocation } from '../../../main/ets/models/Donor';
import { backendOrigin, DEFAULT_ORIGIN } from '../../../main/ets/services/ApiClient';
import { equalSplit, SplitEditor } from '../../../main/ets/viewmodels/GivingSplit';

export default function abilityTest() {
  describe('DonorRulesTest', () => {
    it('keepsSharesAtOneHundred', 0, () => {
      const split = new SplitEditor();
      split.reset(equalSplit(['first', 'second', 'third']));
      split.adjust('first', 50, true);
      split.adjust('second', 20, true);
      expect(split.values[0].percent).assertEqual(50);
      expect(split.values[1].percent).assertEqual(20);
      expect(split.values[2].percent).assertEqual(30);
      split.adjust('third', 90, true);
      const total = split.values.reduce((previous: number, share: Allocation) => previous + share.percent, 0);
      expect(total).assertEqual(100);
    })

    it('secureOriginDisallowsCredentialsArbitraryCleartextAndPaths', 0, () => {
      expect(backendOrigin(DEFAULT_ORIGIN + '/')).assertEqual(DEFAULT_ORIGIN);
      expect(backendOrigin('https://example.test/')).assertEqual('https://example.test');
      for (const url of ['http://example.test', 'https://example.test@elsewhere.test', 'https://example.test/api']) {
        let rejected = false;
        try {
          backendOrigin(url);
        } catch (_) {
          rejected = true;
        }
        expect(rejected).assertEqual(true);
      }
    })
  })
}
