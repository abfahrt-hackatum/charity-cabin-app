import { UIAbility, Want } from '@kit.AbilityKit';
import { abilityDelegatorRegistry, Driver, ON, PointerMatrix } from '@kit.TestKit';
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

    it('nativeGesturesZoomPanSelectAndResetCabin', 0, async () => {
      const driver = Driver.create();
      await driver.waitForComponent(ON.id('cabin-item-bookshelf'), 8000);
      const beforeSprite = await driver.findComponent(ON.id('cabin-item-bookshelf'));
      const before = await beforeSprite.getBounds();
      const spread = PointerMatrix.create(2, 5);
      spread.setPoint(0, 0, { x: 190, y: 320 });
      spread.setPoint(0, 1, { x: 175, y: 320 });
      spread.setPoint(0, 2, { x: 160, y: 320 });
      spread.setPoint(0, 3, { x: 145, y: 320 });
      spread.setPoint(0, 4, { x: 130, y: 320 });
      spread.setPoint(1, 0, { x: 230, y: 320 });
      spread.setPoint(1, 1, { x: 245, y: 320 });
      spread.setPoint(1, 2, { x: 260, y: 320 });
      spread.setPoint(1, 3, { x: 275, y: 320 });
      spread.setPoint(1, 4, { x: 290, y: 320 });
      expect(await driver.injectMultiPointerAction(spread)).assertEqual(true);
      await driver.delayMs(400);
      const zoomed = await (await driver.findComponent(ON.id('cabin-item-bookshelf'))).getBounds();
      expect(zoomed.right - zoomed.left > (before.right - before.left) * 1.3).assertTrue();

      // A drag that starts on the furnishing pans the cabin and must not be
      // interpreted as a tap when the finger lifts.
      const startX = Math.round((zoomed.left + zoomed.right) / 2);
      const startY = Math.round((zoomed.top + zoomed.bottom) / 2);
      const pan = PointerMatrix.create(1, 5);
      pan.setPoint(0, 0, { x: startX, y: startY });
      pan.setPoint(0, 1, { x: startX + 12, y: startY + 8 });
      pan.setPoint(0, 2, { x: startX + 24, y: startY + 16 });
      pan.setPoint(0, 3, { x: startX + 36, y: startY + 24 });
      pan.setPoint(0, 4, { x: startX + 48, y: startY + 32 });
      expect(await driver.injectMultiPointerAction(pan)).assertEqual(true);
      await driver.delayMs(400);
      const panned = await (await driver.findComponent(ON.id('cabin-item-bookshelf'))).getBounds();
      const movedX = Math.abs((panned.left + panned.right) - (zoomed.left + zoomed.right));
      const movedY = Math.abs((panned.top + panned.bottom) - (zoomed.top + zoomed.bottom));
      expect(movedX + movedY > 36).assertTrue();
      const detailBeforeTap = await driver.findComponents(ON.text('Bookshelf'));
      expect(detailBeforeTap === null || detailBeforeTap.length === 0).assertTrue();

      // A stationary touch on the same furnishing still opens its native
      // detail panel, proving that drag suppression does not disable taps.
      await (await driver.findComponent(ON.id('cabin-item-bookshelf'))).click();
      await driver.waitForComponent(ON.text('Level 2 of 3'), 4000);
      await (await driver.findComponent(ON.text('Close'))).click();
      await driver.delayMs(250);

      const reset = PointerMatrix.create(2, 5);
      reset.setPoint(0, 0, { x: 130, y: 320 });
      reset.setPoint(0, 1, { x: 150, y: 320 });
      reset.setPoint(0, 2, { x: 170, y: 320 });
      reset.setPoint(0, 3, { x: 190, y: 320 });
      reset.setPoint(0, 4, { x: 210, y: 320 });
      reset.setPoint(1, 0, { x: 290, y: 320 });
      reset.setPoint(1, 1, { x: 270, y: 320 });
      reset.setPoint(1, 2, { x: 250, y: 320 });
      reset.setPoint(1, 3, { x: 230, y: 320 });
      reset.setPoint(1, 4, { x: 210, y: 320 });
      expect(await driver.injectMultiPointerAction(reset)).assertEqual(true);
      await driver.delayMs(400);
      const restored = await (await driver.findComponent(ON.id('cabin-item-bookshelf'))).getBounds();
      expect(Math.abs((restored.right - restored.left) - (before.right - before.left)) < 4).assertTrue();
    })

    it('mochiTapAcknowledgesAndReturnsToRest', 0, async () => {
      const driver = Driver.create();
      await driver.waitForComponent(ON.id('cabin-item-mochi'), 8000);
      await (await driver.findComponent(ON.id('cabin-item-mochi'))).click();
      await driver.waitForComponent(ON.id('cabin-item-mochi-happy'), 1500);
      await driver.waitForComponent(ON.id('cabin-item-mochi'), 3000);
    })

    it('clearsCabinNewsBadgeAfterVisitingImpact', 0, async () => {
      const driver = Driver.create();
      await driver.waitForComponent(ON.id('cabin-unread-news'), 3000);
      await (await driver.findComponent(ON.id('cabin-impact'))).click();
      await driver.waitForComponent(ON.id('impact-total'), 4000);
      await (await driver.findComponent(ON.id('back'))).click();
      await driver.waitForComponent(ON.id('cabin-impact'), 3000);
      for (let attempt = 0; attempt < 6; attempt++) {
        const badges = await driver.findComponents(ON.id('cabin-unread-news'));
        if (badges === null || badges.length === 0) {
          return;
        }
        await driver.delayMs(400);
      }
      expect(false).assertTrue();
    })

    it('shopPagerMovesForwardAndBack', 0, async () => {
      const driver = Driver.create();
      await driver.waitForComponent(ON.id('cabin-shop'), 3000);
      await driver.waitForComponent(ON.id('cabin-unlocked-rewards'), 3000);
      await (await driver.findComponent(ON.id('cabin-shop'))).click();
      await driver.waitForComponent(ON.id('preview-hanging-plant-left'), 4000);
      expect(await (await driver.findComponent(ON.id('offer-previous'))).isEnabled()).assertFalse();
      await (await driver.findComponent(ON.id('offer-next'))).click();
      await driver.delayMs(500);
      const previous = await driver.findComponent(ON.id('offer-previous'));
      expect(await previous.isEnabled()).assertTrue();
      await previous.click();
      await driver.delayMs(500);
      await driver.waitForComponent(ON.id('preview-hanging-plant-left'), 3000);
      expect(await (await driver.findComponent(ON.id('offer-previous'))).isEnabled()).assertFalse();
      await (await driver.findComponent(ON.id('back'))).click();
    })

    it('switchesCabinLightsOffAndOn', 0, async () => {
      const driver = Driver.create();
      await driver.waitForComponent(ON.id('cabin-lights-on'), 3000);
      await (await driver.findComponent(ON.id('cabin-lights-on'))).click();
      await driver.waitForComponent(ON.id('cabin-lights-off'), 3000);
      await (await driver.findComponent(ON.id('cabin-lights-off'))).click();
      await driver.waitForComponent(ON.id('cabin-lights-on'), 3000);
    })

    it('settingsGivingSliderRespondsToNativeDrag', 0, async () => {
      const driver = Driver.create();
      await driver.waitForComponent(ON.id('cabin-settings'), 8000);
      await (await driver.findComponent(ON.id('cabin-settings'))).click();
      await driver.waitForComponent(ON.id('allocation-wwf'), 5000);
      await driver.waitForComponent(ON.text('40%'), 3000);

      const slider = await driver.findComponent(ON.id('allocation-wwf'));
      const bounds = await slider.getBounds();
      const width = bounds.right - bounds.left;
      const y = Math.round((bounds.top + bounds.bottom) / 2);
      // Slider's painted track leaves thumb insets inside its ArkUI bounds.
      const startX = Math.round(bounds.left + width * 0.408);
      const endX = Math.round(bounds.left + width * 0.582);
      const drag = PointerMatrix.create(1, 6);
      for (let index = 0; index < 6; index++) {
        const x = Math.round(startX + (endX - startX) * index / 5);
        drag.setPoint(0, index, { x: x, y: y });
      }
      expect(await driver.injectMultiPointerAction(drag)).assertEqual(true);
      await driver.waitForComponent(ON.text('60%'), 3000);
      await driver.waitForComponent(ON.text('13%'), 3000);
      await (await driver.findComponent(ON.id('save-demo-gift'))).click();
      await driver.waitForComponent(ON.text('Monthly gift saved.'), 5000);
      // End-of-gesture normalization settles at the slider's final touch value;
      // assert the server-read values after save rather than the transient peak.
      await driver.waitForComponent(ON.text('56%'), 5000);
      await driver.waitForComponent(ON.text('14.7%'), 5000);
    })
  })
}
