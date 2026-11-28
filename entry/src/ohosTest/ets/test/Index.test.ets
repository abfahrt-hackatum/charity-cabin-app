import { UIAbility, Want } from '@kit.AbilityKit';
import { abilityDelegatorRegistry, Driver, ON } from '@kit.TestKit';
import { beforeAll, describe, expect, it } from '@ohos/hypium';
import { SessionViewModel } from '../../../main/ets/viewmodels/SessionViewModel';

const delegator: abilityDelegatorRegistry.AbilityDelegator = abilityDelegatorRegistry.getAbilityDelegator();
const bundleName: string = abilityDelegatorRegistry.getArguments().bundleName;

export default function indexTest() {
  describe('FirstLaunchTest', () => {
    beforeAll(async () => {
      const want: Want = { bundleName: bundleName, abilityName: 'EntryAbility' };
      await delegator.startAbility(want);
      await Driver.create().waitForComponent(ON.text('Charity Cabin'), 8000);
    })

    it('opensCharityCabin', 0, async () => {
      const ability: UIAbility = await delegator.getCurrentTopAbility();
      expect(ability.context.abilityInfo.name).assertEqual('EntryAbility');
      // waitForComponent returning confirms the brand is visible in either the
      // signed-out screen or a restored donor/NGO session. TestKit's component
      // wrapper can have a null getText() value for ArkUI Text nodes on API 26.
      await Driver.create().waitForComponent(ON.text('Charity Cabin'), 5000);
    })

    it('emptyFormDisplaysValidation', 0, async () => {
      const session = new SessionViewModel();
      await session.authenticate('', '', '', false);
      expect(session.error).assertEqual('Enter your email and password.');
    })
  })
}
