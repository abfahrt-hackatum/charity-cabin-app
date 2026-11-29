import { MOCHI_ART, MOCHI_HEIGHT, MOCHI_WIDTH } from '../models/MochiGeometry';
import { MochiMotion } from '../viewmodels/MochiMotion';
import { Theme } from './Theme';

@ComponentV2
export struct Mochi {
  @Require @Param motion: MochiMotion;
  @Require @Param unit: number;

  build() {
    Stack() {
      Stack() {
        Stack() {
          Image($rawfile(MOCHI_ART)).width('100%').height('100%').objectFit(ImageFit.Fill)
          if (this.motion.happy || this.motion.blinking || this.motion.asleep) {
            Image($rawfile(this.motion.happy ? 'mochi-happy-eyes.svg' : 'mochi-closed-eyes.svg'))
              .width('100%').height('100%').objectFit(ImageFit.Fill)
          }
        }.width('100%').height('100%')
          .scale({
            x: this.motion.face * (this.motion.busy ? this.motion.bodyX : this.motion.breathX),
            y: this.motion.busy ? this.motion.bodyY : this.motion.breathY, centerX: '50%', centerY: '100%'
          })
      }.width('100%').height('100%').clip(false).translate({ y: this.motion.lift * this.unit })
    }.width(MOCHI_WIDTH * this.unit).height(MOCHI_HEIGHT * this.unit)
      .clip(false).translate({
        x: (this.motion.box().x + this.motion.shiftX) * this.unit,
        y: (this.motion.box().y + this.motion.shiftY) * this.unit
      })
      .rotate({ angle: this.motion.wiggle, centerX: '50%', centerY: '100%' })
      .id(this.motion.happy ? 'cabin-item-mochi-happy' : 'cabin-item-mochi')
      .accessibilityText(this.motion.happy ? 'Mochi is happy' : (this.motion.asleep ? 'Mochi is asleep' : 'Mochi'))
      .hitTestBehavior(HitTestMode.None)
  }
}

@ComponentV2
export struct MochiSleepGlyph {
  @Require @Param index: number;
  @Require @Param unit: number;
  @Require @Param still: boolean;
  @Local private opacityValue: number = 0;
  @Local private glyphScale: number = 0.6;
  @Local private driftX: number = 0;
  @Local private driftY: number = 0;
  private timer: number = -1;
  private running: boolean = false;

  aboutToAppear(): void {
    this.running = true;
    this.restart();
  }

  aboutToDisappear(): void {
    this.running = false;
    clearTimeout(this.timer);
  }

  @Monitor('still')
  restart(): void {
    clearTimeout(this.timer);
    if (this.running && !this.still) {
      this.timer = setTimeout(() => this.drift(), 20 + this.index * 1000);
    }
  }

  private drift(): void {
    if (!this.running || this.still) {
      return;
    }
    this.glyphScale = 0.6;
    this.driftX = 0;
    this.driftY = 0;
    this.opacityValue = 0;
    this.getUIContext().keyframeAnimateTo({
      onFinish: () => { if (this.running && !this.still) this.timer = setTimeout(() => this.drift(), 20); }
    }, [
      { duration: 600, curve: Curve.EaseOut, event: () => {
        this.opacityValue = 1;
        this.glyphScale = 0.75;
        this.driftX = 5.2;
        this.driftY = -8;
      } },
      { duration: 1500, curve: Curve.EaseOut, event: () => {
        this.opacityValue = 0.9;
        this.glyphScale = 1;
        this.driftX = 18.2;
        this.driftY = -28;
      } },
      { duration: 900, curve: Curve.EaseOut, event: () => {
        this.opacityValue = 0;
        this.glyphScale = 1.15;
        this.driftX = 26;
        this.driftY = -40;
      } }
    ]);
  }

  build() {
    Text('z').fontFamily(Theme.headingFont).fontColor(Theme.paper).fontSize((20 + this.index * 4) * this.unit)
      .shadow({ radius: 1, color: '#3B2418' })
      .translate({ x: (this.still ? this.index * 12 : this.driftX) * this.unit,
        y: (this.still ? -this.index * 16 : this.driftY) * this.unit })
      .scale({ x: this.still ? 1 : this.glyphScale, y: this.still ? 1 : this.glyphScale })
      .opacity(this.still ? 1 : this.opacityValue).accessibilityLevel('no').hitTestBehavior(HitTestMode.None)
  }
}
