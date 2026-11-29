import { Cause, MatchNgo } from '../models/Donor';
import { ApiClient } from '../services/ApiClient';
import { ActionButton } from './Controls';
import { NgoMark } from './GivingControls';
import { Theme } from './Theme';

interface CauseVisual {
  id: string;
  tint: string;
  path: string;
}

// The room's web onboarding uses these same 24 × 24 line icons.
const CAUSE_VISUALS: CauseVisual[] = [
  { id: 'climate', tint: '#E2EFE4',
    path: 'M12 15.5a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7ZM12 3.5v2M12 18.5v2M3.5 12h2M18.5 12h2M6 6l1.4 1.4M16.6 16.6 18 18M6 18l1.4-1.4M16.6 7.4 18 6' },
  { id: 'animals', tint: '#F8E4D8',
    path: 'M8.5 10a1.5 2 0 1 0 0-.01M15.5 10a1.5 2 0 1 0 0-.01M5.5 13.5a1.3 1.7 0 1 0 0-.01M18.5 13.5a1.3 1.7 0 1 0 0-.01M12 13c-3 0-4.5 3-4.5 4.5S9 19.5 12 19.5s4.5-.5 4.5-2S15 13 12 13Z' },
  { id: 'education', tint: '#E4E8F8',
    path: 'M3 9.5 12 5l9 4.5-9 4.5-9-4.5ZM7 11.5V16c1.5 1.3 3 2 5 2s3.5-.7 5-2v-4.5M21 9.5v4.5' },
  { id: 'health', tint: '#F9E0E3',
    path: 'M12 19s-7-4.4-7-9.5A3.8 3.8 0 0 1 12 7a3.8 3.8 0 0 1 7 2.5C19 14.6 12 19 12 19Z' },
  { id: 'food', tint: '#FBF0D0',
    path: 'M7 4v5.5a2 2 0 0 0 4 0V4M9 4v16M16.5 20V4c-2 1-3 3.5-3 6.5 0 1.5.7 2.5 3 2.5' },
  { id: 'oceans', tint: '#DCEEF4',
    path: 'M4 9c1.5-1.3 3-1.3 4.5 0s3 1.3 4.5 0 3-1.3 4.5 0 2.5 1.3 2.5 1.3M4 15c1.5-1.3 3-1.3 4.5 0s3 1.3 4.5 0 3-1.3 4.5 0 2.5 1.3 2.5 1.3' },
  { id: 'inclusion', tint: '#ECE3F6',
    path: 'M9 11a3 3 0 1 0 0-6 3 3 0 0 0 0 6Zm-5 8c0-3 2.2-5 5-5s5 2 5 5M16 5.5a3 3 0 0 1 0 5.5M17.5 14c1.5.6 2.5 2.4 2.5 5' },
  { id: 'disaster', tint: '#F1E5D8',
    path: 'M4 11.5 12 5l8 6.5M6.5 9.5V19h11V9.5M12 11.5v5M9.5 14h5' }
];
const DEFAULT_VISUAL: CauseVisual = { id: '', tint: '#FBE9D4', path: 'M5 19C5 11 10 6 19 5 18 14 12 19 5 19Zm0 0 7-7' };
const SELECTED_TILE: string = '#F8E9DF';
const UNSELECTED_MATCH: string = '#FBF1E4';
const MAX_ORGANISATIONS: number = 12;

function visualFor(id: string): CauseVisual {
  return CAUSE_VISUALS.find((visual: CauseVisual) => visual.id === id) ?? DEFAULT_VISUAL;
}

@Builder
function choiceIcon(commands: string, color: ResourceColor, iconSize: number, weight: number) {
  Shape() {
    Path().commands(commands).fill(Color.Transparent).stroke(color).strokeWidth(weight)
      .strokeLineCap(LineCapStyle.Round).strokeLineJoin(LineJoinStyle.Round)
  }
  .viewPort({ x: 0, y: 0, width: 24, height: 24 })
  .width(iconSize).height(iconSize)
  .accessibilityLevel('no').hitTestBehavior(HitTestMode.None)
}

@ComponentV2
struct ChoiceTitle {
  @Require @Param title: string;
  @Require @Param description: string;

  build() {
    Column({ space: 7 }) {
      Text(this.title).fontFamily(Theme.headingFont).fontSize(30).fontColor(Theme.cocoa)
        .accessibilityLevel('yes')
      Text(this.description).fontFamily(Theme.bodyFont).fontSize(15).lineHeight(21)
        .fontColor(Theme.muted)
    }.width('100%').alignItems(HorizontalAlign.Start).margin({ bottom: 7 })
  }
}

@ComponentV2
export struct CauseChoices {
  @Require @Param categories: Cause[];
  @Require @Param selectedIds: string[];
  @Event onToggle: (id: string) => void = (_: string) => {};

  @Builder
  private card(cause: Cause, visual: CauseVisual) {
    Button({ type: ButtonType.Normal, stateEffect: true }) {
      Column({ space: 8 }) {
        Row() {
          Stack() {
            choiceIcon(visual.path, Theme.cocoa, 24, 2)
          }.width(44).height(44).backgroundColor(visual.tint).borderRadius(12)
          Blank().layoutWeight(1)
          if (this.selectedIds.includes(cause.id)) {
            Stack() {
              choiceIcon('M6 12.5 10 16.5 18 8', Color.White, 20, 3)
            }.width(26).height(26).borderRadius(13).backgroundColor(Theme.clay)
          }
        }.width('100%').alignItems(VerticalAlign.Top)
        Text(cause.name).fontFamily(Theme.headingFont).fontSize(17).fontColor(Theme.cocoa)
          .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%').textAlign(TextAlign.Start)
      }.width('100%').alignItems(HorizontalAlign.Start)
    }
    .id('cause-' + cause.id).layoutWeight(1).constraintSize({ minHeight: 108 })
    .padding({ left: 12, right: 12, top: 12, bottom: 12 })
    .border({ width: 2, color: this.selectedIds.includes(cause.id) ? Theme.clay : Theme.border })
    .borderRadius(18).backgroundColor(this.selectedIds.includes(cause.id) ? SELECTED_TILE : Theme.paper)
    .accessibilityText(cause.name).accessibilitySelected(this.selectedIds.includes(cause.id))
    .onClick(() => this.onToggle(cause.id))
  }

  build() {
    Column({ space: 12 }) {
      ChoiceTitle({ title: 'What do you care about?', description: 'Pick at least one cause. We’ll find four NGOs that match.' })
      ForEach(this.categories.filter((_: Cause, index: number) => index % 2 === 0),
        (first: Cause, row: number) => {
          Row({ space: 12 }) {
            this.card(first, visualFor(first.id))
            if (row * 2 + 1 < this.categories.length) {
              this.card(this.categories[row * 2 + 1], visualFor(this.categories[row * 2 + 1].id))
            } else {
              Blank().layoutWeight(1)
            }
          }.width('100%').alignItems(VerticalAlign.Top)
        }, (first: Cause) => first.id)
    }.width('100%').alignItems(HorizontalAlign.Start)
  }
}

@ComponentV2
export struct MatchChoices {
  @Require @Param api: ApiClient;
  @Require @Param categories: Cause[];
  @Require @Param orgs: MatchNgo[];
  @Require @Param causeIds: string[];
  @Require @Param offeredIds: string[];
  @Require @Param selectedIds: string[];
  @Event onToggle: (id: string) => void = (_: string) => {};
  @Event onAdd: (id: string) => void = (_: string) => {};
  @Local private expanded: boolean = false;

  @Computed get remaining(): MatchNgo[] {
    return this.orgs.filter((org: MatchNgo) =>
      this.causeIds.includes(org.categoryId) && !this.offeredIds.includes(org.id));
  }

  @Computed get offered(): MatchNgo[] {
    const matches: MatchNgo[] = [];
    for (const id of this.offeredIds) {
      const org = this.orgs.find((entry: MatchNgo) => entry.id === id);
      if (org !== undefined) {
        matches.push(org);
      }
    }
    return matches;
  }

  private categoryName(categoryId: string): string {
    return this.categories.find((cause: Cause) => cause.id === categoryId)?.name ?? '';
  }

  private introduction(): string {
    const names = this.categories.filter((cause: Cause) => this.causeIds.includes(cause.id))
      .map((cause: Cause) => cause.name);
    if (names.length === 0) {
      return 'Keep the organisations you want to support.';
    }
    const list = names.length === 1 ? names[0] : names.slice(0, -1).join(', ') + ' and ' + names[names.length - 1];
    return 'Based on ' + list + '. Keep the ones you want to support.';
  }

  @Builder
  private card(org: MatchNgo, extra: boolean) {
    Button({ type: ButtonType.Normal, stateEffect: true }) {
      Row({ space: 12 }) {
        NgoMark({ label: org.shortName, color: org.color, url: this.api.media(org.logoUrl), iconSize: 46 })
        Column({ space: 4 }) {
          Text(org.shortName).fontFamily(Theme.headingFont).fontSize(18).fontColor(Theme.cocoa)
          Text(org.tagline).fontFamily(Theme.bodyFont).fontSize(14).lineHeight(19).fontColor(Theme.muted)
          if (this.categoryName(org.categoryId).length > 0) {
            Text(this.categoryName(org.categoryId)).fontFamily(Theme.boldFont).fontSize(11)
              .fontColor(Theme.muted).padding({ left: 9, right: 9, top: 3, bottom: 3 })
              .backgroundColor(Theme.cream).borderRadius(10).border({ width: 1, color: Theme.border })
          }
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        if (extra) {
          choiceIcon('M12 6v12M6 12h12', Theme.clay, 24, 2.5)
        } else {
          Stack() {
            if (this.selectedIds.includes(org.id)) {
              choiceIcon('M6 12.5 10 16.5 18 8', Color.White, 22, 3)
            }
          }.width(30).height(30).borderRadius(8)
          .backgroundColor(this.selectedIds.includes(org.id) ? Theme.clay : Theme.paper)
          .border({ width: 2, color: this.selectedIds.includes(org.id) ? Theme.clay : Theme.border })
        }
      }.width('100%')
    }
    .id('onboarding-org-' + org.id).width('100%').constraintSize({ minHeight: 76 })
    .padding(12).borderRadius(18)
    .border({ width: 2, color: this.selectedIds.includes(org.id) ? Theme.clay : Theme.border })
    .backgroundColor(this.selectedIds.includes(org.id) || extra ? Theme.paper : UNSELECTED_MATCH)
    .enabled(this.selectedIds.includes(org.id) || this.selectedIds.length < MAX_ORGANISATIONS)
    .accessibilityText((extra ? 'Add ' : '') + org.shortName + '. ' + org.tagline)
    .accessibilitySelected(this.selectedIds.includes(org.id))
    .onClick(() => {
      if (extra) {
        this.onAdd(org.id);
      } else {
        this.onToggle(org.id);
      }
    })
  }

  build() {
    Column({ space: 12 }) {
      ChoiceTitle({ title: this.offered.length === 4 ? 'Your four matches' : 'Your matches',
        description: this.introduction() })
      ForEach(this.offered, (org: MatchNgo) => {
        this.card(org, false)
      }, (org: MatchNgo) => org.id)
      if (this.remaining.length > 0) {
        if (this.expanded) {
          Text('More for your causes').fontFamily(Theme.headingFont).fontSize(22).fontColor(Theme.cocoa)
            .margin({ top: 8 }).accessibilityLevel('yes')
          ForEach(this.remaining, (org: MatchNgo) => {
            this.card(org, true)
          }, (org: MatchNgo) => org.id)
        }
        ActionButton({
          label: this.expanded ? 'Show fewer organisations' : 'Show ' + this.remaining.length + ' more for your causes',
          secondary: true,
          testId: 'onboarding-more-matches',
          onAction: () => { this.expanded = !this.expanded; }
        })
      }
    }.width('100%').alignItems(HorizontalAlign.Start)
  }
}
