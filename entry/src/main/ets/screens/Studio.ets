import { common } from '@kit.AbilityKit';
import {
  STUDIO_ROOM_HEIGHT, STUDIO_ROOM_WIDTH, StudioCatalogLayer, StudioPost, StudioRetentionBucket, StudioRewardSummary
} from '../models/Studio';
import { ApiClient } from '../services/ApiClient';
import { xPercent, yPercent } from '../ui/CabinScene';
import { ActionButton, Feedback, SectionTitle } from '../ui/Controls';
import { Theme, euros } from '../ui/Theme';
import { StudioTab, StudioViewModel } from './studio/StudioViewModel';

const PLACEMENT_OPTIONS: SelectOption[] = [
  { value: 'Stands on the floor' },
  { value: 'Lies flat like a rug' },
  { value: 'Hangs on the wall' }
];
const PLACEMENTS: string[] = ['floor', 'rug', 'wall'];
const LEVELS: number[] = [1, 2, 3];

@ComponentV2
export struct Studio {
  @Require @Param api: ApiClient;
  @Require @Param name: string;
  @Event onSignOut: () => void = () => {};
  @Event onSessionExpired: () => void = () => {};
  @Local vm: StudioViewModel = new StudioViewModel();
  private scroller: Scroller = new Scroller();

  aboutToAppear(): void {
    this.vm.connect(this.api, () => this.onSessionExpired());
    this.openTab('overview');
  }

  aboutToDisappear(): void {
    this.vm.dispose();
  }

  private async openTab(tab: StudioTab): Promise<void> {
    await this.vm.open(tab);
    this.scroller.scrollEdge(Edge.Top);
  }

  private async openPost(id: string = ''): Promise<void> {
    await this.vm.editPost(id);
    this.scroller.scrollEdge(Edge.Top);
  }

  private async openReward(id: string = ''): Promise<void> {
    await this.vm.editReward(id);
    this.scroller.scrollEdge(Edge.Top);
  }

  private context(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  build() {
    Column({ space: 12 }) {
      Row({ space: 10 }) {
        if (this.vm.overview?.ngo.logoUrl) {
          Image(this.vm.media(this.vm.overview?.ngo.logoUrl))
            .width(40)
            .height(40)
            .borderRadius(12)
            .objectFit(ImageFit.Contain)
            .backgroundColor(Theme.paper)
            .alt('')
        }
        Column({ space: 3 }) {
          Text(this.vm.overview?.ngo.shortName ?? this.name)
            .fontFamily(Theme.headingFont).fontSize(24).fontWeight(FontWeight.Bold)
            .fontColor(Theme.cocoa).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          Text('NGO Studio')
            .fontFamily(Theme.bodyFont).fontSize(13).fontColor(Theme.muted)
        }.alignItems(HorizontalAlign.Start).layoutWeight(1)
        Button('Sign out')
          .height(44)
          .padding({ left: 12, right: 12 })
          .fontSize(14)
          .fontColor(Theme.clay)
          .backgroundColor(Theme.paper)
          .enabled(!this.vm.busy)
          .onClick(() => this.onSignOut())
      }.width('100%').padding({ left: 16, right: 16 })

      Row({ space: 6 }) {
        this.tab('Overview', 'overview')
        this.tab('Posts', 'posts')
        this.tab('Rewards', 'rewards')
      }.width('100%').padding({ left: 16, right: 16 })

      if (this.vm.busy || this.vm.error || this.vm.notice) {
        Column() {
          Feedback({ busy: this.vm.busy, error: this.vm.error, notice: this.vm.notice })
        }.width('100%').padding({ left: 16, right: 16 })
      }

      Scroll(this.scroller) {
        Column({ space: 12 }) {
          if (this.vm.page === 'overview') {
            this.overview()
          } else if (this.vm.page === 'posts') {
            this.posts()
          } else if (this.vm.page === 'post') {
            this.postEditor()
          } else if (this.vm.page === 'rewards') {
            this.rewards()
          } else {
            this.rewardEditor()
          }
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
        .constraintSize({ maxWidth: 600 })
        .padding({ left: 16, right: 16, bottom: 24 })
      }
      .layoutWeight(1)
      .width('100%')
      .align(Alignment.Top)
      .scrollBar(BarState.Auto)
    }
    .padding({ top: 12 })
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.cream)
  }

  @Builder
  private tab(label: string, tab: StudioTab) {
    Button(label)
      .height(44)
      .layoutWeight(1)
      .fontFamily(Theme.bodyFont)
      .fontWeight(FontWeight.Bold)
      .fontSize(14)
      .fontColor(this.vm.activeTab() === tab ? '#FFFFFF' : Theme.cocoa)
      .backgroundColor(this.vm.activeTab() === tab ? Theme.clay : Theme.paper)
      .enabled(!this.vm.busy)
      .accessibilitySelected(this.vm.activeTab() === tab)
      .onClick(() => this.openTab(tab))
  }

  @Builder
  private overview() {
    if (this.vm.overview !== null) {
      Row({ space: 8 }) {
        this.metric('Received', euros(this.vm.overview?.stats.totalCents ?? 0))
        this.metric('Monthly supporters', (this.vm.overview?.stats.activeSupporters ?? 0).toString())
      }.width('100%').alignItems(VerticalAlign.Top)
      Row({ space: 8 }) {
        this.metric('Total donors', (this.vm.overview?.stats.donors ?? 0).toString())
        this.metric('Updates and rewards', (this.vm.overview?.stats.posts ?? 0).toString() +
          ' posts, ' + (this.vm.overview?.stats.rewards ?? 0).toString() + ' rewards')
      }.width('100%').alignItems(VerticalAlign.Top)

      Column({ space: 10 }) {
        this.heading('How long supporters stay')
        Text('Supporters by number of monthly donations.')
          .fontSize(14).fontColor(Theme.muted)
        ForEach(this.vm.overview?.buckets ?? [], (bucket: StudioRetentionBucket) => {
          Row({ space: 8 }) {
            Text(bucket.label).width(100).fontSize(14).fontColor(Theme.cocoa)
            Progress({ value: bucket.n, total: largestBucket(this.vm.overview?.buckets ?? []) })
              .color(this.vm.overview?.ngo.color ?? Theme.sage)
              .backgroundColor(Theme.sand)
              .layoutWeight(1)
            Text(bucket.n.toString()).width(26).fontSize(14).fontColor(Theme.cocoa)
          }.width('100%').accessibilityText(bucket.label + ', ' + bucket.n + ' supporters')
        }, (bucket: StudioRetentionBucket): string => bucket.label)
      }.width('100%').alignItems(HorizontalAlign.Start).padding(16)
      .borderRadius(16).backgroundColor(Theme.paper)

      Column({ space: 10 }) {
        this.heading('Impact unit')
        Text('Show donors an estimate, such as 12 school meals. Leave the cost empty to clear the estimate.')
          .fontSize(14).fontColor(Theme.muted)
        this.field('One unit costs (€)', '0.70', this.vm.impactEuros, 10,
          InputType.Normal, 'studioImpactPrice', (value: string) => { this.vm.impactEuros = value; })
        this.field('One unit', 'school meal', this.vm.impactOne, 80,
          InputType.Normal, 'studioImpactSingular', (value: string) => { this.vm.impactOne = value; })
        this.field('Plural', 'school meals', this.vm.impactMany, 80,
          InputType.Normal, 'studioImpactPlural', (value: string) => { this.vm.impactMany = value; })
        this.field('Source link (optional)', 'https://', this.vm.impactSource, 500,
          InputType.Normal, 'studioImpactSource', (value: string) => { this.vm.impactSource = value; })
        this.primary('Save impact unit', 'studioSaveImpact', () => this.vm.saveImpact())
      }.width('100%').alignItems(HorizontalAlign.Start).padding(16)
      .borderRadius(16).backgroundColor(Theme.paper)
      this.secondary('Write an update', () => this.openPost())
    } else if (!this.vm.busy && this.vm.error.length > 0) {
      this.primary('Retry overview', 'studioRetryOverview', () => this.openTab('overview'))
    }
  }

  @Builder
  private posts() {
    this.heading('Updates')
    this.primary('New update', 'studioNewPost', () => this.openPost())
    if (!this.vm.busy && this.vm.error.length === 0 && this.vm.posts.length === 0) {
      this.empty('Share what monthly donors made possible.')
    }
    ForEach(this.vm.posts, (post: StudioPost) => {
      Column({ space: 8 }) {
        if (post.imageUrl) {
          Image(this.vm.media(post.imageUrl)).height(132).width('100%')
            .objectFit(ImageFit.Cover).borderRadius(12).alt('')
        }
        Text(post.title).fontFamily(Theme.headingFont).fontWeight(FontWeight.Bold)
          .fontSize(19).fontColor(Theme.cocoa)
        Text(post.body).fontFamily(Theme.bodyFont).fontSize(14).fontColor(Theme.muted)
          .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(post.createdAt.substring(0, 10)).fontSize(12).fontColor(Theme.muted)
        this.secondary('Edit update', () => this.openPost(post.id))
      }.width('100%').alignItems(HorizontalAlign.Start).padding(14)
      .borderRadius(16).backgroundColor(Theme.paper)
    }, (post: StudioPost): string => post.id)
    if (this.vm.hasMorePosts) {
      this.secondary('Load more updates', () => this.vm.nextPosts())
    }
  }

  @Builder
  private postEditor() {
    this.secondary('Back to posts', () => this.openTab('posts'))
    this.heading(this.vm.post === null ? 'New update' : 'Edit update')
    this.field('Title', 'A new update from your organisation', this.vm.postTitle, 120,
      InputType.Normal, 'studioPostTitle', (value: string) => { this.vm.postTitle = value; })
    this.paragraph('Update', 'What did monthly supporters make possible?', this.vm.postBody, 4000,
      140, 'studioPostBody', (value: string) => { this.vm.postBody = value; })
    Column({ space: 8 }) {
      this.heading('Image')
      Text('Optional. PNG, JPG or WebP, up to 4 MB.').fontSize(14).fontColor(Theme.muted)
      if (this.vm.postPicked !== null) {
        Image(this.vm.postPicked.uri).width('100%').height(140).objectFit(ImageFit.Cover)
          .borderRadius(12).alt('Image selected for upload')
        Text(this.vm.postPicked.name).fontSize(14).fontColor(Theme.muted)
      } else if (!this.vm.postRemoveImage && this.vm.post?.imageUrl) {
        Image(this.vm.media(this.vm.post?.imageUrl)).width('100%').height(140)
          .objectFit(ImageFit.Cover).borderRadius(12).alt('Current update image')
      }
      this.secondary('Choose image', () => this.vm.choosePostImage(this.context()))
      if (this.vm.postPicked !== null || this.vm.post?.imageUrl) {
        this.secondary(this.vm.postRemoveImage ? 'Keep current image' : 'Remove image',
          () => this.vm.togglePostImage())
      }
    }.width('100%').alignItems(HorizontalAlign.Start).padding(14)
    .borderRadius(16).backgroundColor(Theme.paper)
    this.primary(this.vm.post === null ? 'Publish update' : 'Save changes', 'studioSavePost',
      () => this.savePost())
    if (this.vm.post !== null) {
      if (this.vm.confirmDelete) {
        Text('Delete this update for all supporters?').fontSize(14).fontColor(Theme.clay)
        this.primary('Confirm delete', 'studioConfirmDelete', () => this.deletePost())
        this.secondary('Keep update', () => { this.vm.confirmDelete = false; })
      } else {
        this.secondary('Delete update', () => { this.vm.confirmDelete = true; })
      }
    }
  }

  @Builder
  private rewards() {
    this.heading('Loyalty rewards')
    this.primary('New reward', 'studioNewReward', () => this.openReward())
    if (!this.vm.busy && this.vm.error.length === 0 && this.vm.rewards.length === 0) {
      this.empty('Create a reward to thank long-term supporters.')
    }
    ForEach(this.vm.rewards, (reward: StudioRewardSummary) => {
      Row({ space: 12 }) {
        if (reward.thumbUrl || reward.url) {
          Image(this.vm.media(reward.thumbUrl || reward.url))
            .width(88).height(96).objectFit(ImageFit.Contain).borderRadius(12)
            .backgroundColor(Theme.sand).alt('')
        }
        Column({ space: 6 }) {
          Text(reward.name).fontFamily(Theme.headingFont).fontSize(19)
            .fontWeight(FontWeight.Bold).fontColor(Theme.cocoa)
          Text(reward.requiredMonths + ' months, ' + reward.price + ' Glimmers')
            .fontSize(13).fontColor(Theme.muted)
          Text((reward.active ? 'In shop' : 'Hidden') + ', ' + reward.owners + ' owners')
            .fontSize(13).fontColor(Theme.muted)
          this.secondary('Edit reward', () => this.openReward(reward.id))
        }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      }.width('100%').padding(14).borderRadius(16).backgroundColor(Theme.paper)
    // Recreate the row when mutable DTO fields change after a save; keyed rows otherwise retained stale text.
    }, (reward: StudioRewardSummary): string => [reward.id, reward.name, reward.requiredMonths,
      reward.price, reward.active, reward.owners, reward.thumbUrl, reward.url].join('|'))
  }

  @Builder
  private rewardEditor() {
    this.secondary('Back to rewards', () => this.openTab('rewards'))
    this.heading(this.vm.reward === null ? 'New reward' : 'Edit reward')
    this.rewardPreview()
    this.field('Name', 'Panda bean bag', this.vm.rewardName, 40,
      InputType.Normal, 'studioRewardName', (value: string) => { this.vm.rewardName = value; })
    this.paragraph('Description', 'Describe the reward', this.vm.rewardDescription, 200, 78,
      'studioRewardDescription', (value: string) => { this.vm.rewardDescription = value; })
    Row({ space: 8 }) {
      Column() {
        this.field('Unlocks after (months)', '5', this.vm.rewardMonths, 2,
          InputType.Number, 'studioRewardMonths', (value: string) => { this.vm.rewardMonths = value; })
      }.layoutWeight(1)
      Column() {
        this.field('Price (Glimmers)', '30', this.vm.rewardPrice, 3,
          InputType.Number, 'studioRewardPrice', (value: string) => { this.vm.rewardPrice = value; })
      }.layoutWeight(1)
    }.width('100%')
    Column({ space: 10 }) {
      this.heading('Room artwork')
      Text('Choose transparent 1798 × 1876 room layers. Only the visible sprite will be saved.')
        .fontSize(14).fontColor(Theme.muted)
      ForEach(LEVELS, (level: number) => {
        this.rewardLayerInput(level)
      }, (level: number): string => level.toString())
    }.width('100%').alignItems(HorizontalAlign.Start).padding(14)
    .borderRadius(16).backgroundColor(Theme.paper)

    Column({ space: 8 }) {
      Text('Placement').fontSize(14).fontWeight(FontWeight.Bold).fontColor(Theme.cocoa)
      Select(PLACEMENT_OPTIONS)
        .selected(PLACEMENTS.indexOf(this.vm.rewardKind))
        .value(PLACEMENT_OPTIONS[PLACEMENTS.indexOf(this.vm.rewardKind)].value)
        .width('100%')
        .enabled(!this.vm.busy)
        .onSelect((index: number) => this.vm.setRewardPlacement(PLACEMENTS[index]))
      this.field('Layer order', '10000', this.vm.rewardZ, 6, InputType.Number, 'studioRewardZ',
        (value: string) => this.vm.setRewardLayerOrder(value))
      Text('Higher numbers appear in front.').fontSize(14).fontColor(Theme.muted)
      if (this.vm.currentBox() !== undefined) {
        this.secondary('Use suggestion (' + this.vm.suggestedLayerOrder() + ')',
          () => this.vm.applySuggestedLayerOrder())
      }
    }.alignItems(HorizontalAlign.Start).width('100%').padding(14)
    .borderRadius(16).backgroundColor(Theme.paper)

    Column({ space: 8 }) {
      this.heading('Shop thumbnail')
      Text('Optional. Level 1 artwork is used when no thumbnail is set.')
        .fontSize(14).fontColor(Theme.muted)
      if (this.vm.rewardThumb !== null) {
        Text(this.vm.rewardThumb.name).fontSize(14).fontColor(Theme.muted)
      } else if (!this.vm.rewardRemoveThumb && this.vm.reward?.thumbUrl) {
        Image(this.vm.media(this.vm.reward?.thumbUrl)).width(100).height(80).objectFit(ImageFit.Contain)
          .alt('Current thumbnail')
      }
      this.secondary('Choose thumbnail', () => this.vm.chooseRewardThumbnail(this.context()))
      if (this.vm.rewardThumb !== null || this.vm.reward?.thumbUrl) {
        this.secondary(this.vm.rewardRemoveThumb ? 'Keep thumbnail' : 'Remove thumbnail',
          () => this.vm.toggleRewardThumbnail())
      }
    }.width('100%').alignItems(HorizontalAlign.Start).padding(14)
    .borderRadius(16).backgroundColor(Theme.paper)

    Row({ space: 10 }) {
      Text('Show in supporters’ shop').fontSize(14).fontWeight(FontWeight.Bold)
        .fontColor(Theme.cocoa).layoutWeight(1)
      Toggle({ type: ToggleType.Switch, isOn: this.vm.rewardActive })
        .selectedColor(Theme.sage)
        .accessibilityText('Show in supporters’ shop')
        .enabled(!this.vm.busy)
        .onChange((active: boolean) => { this.vm.rewardActive = active; })
    }.width('100%').padding(14).borderRadius(16).backgroundColor(Theme.paper)
    this.primary(this.vm.reward === null ? 'Create reward' : 'Save reward', 'studioSaveReward',
      () => this.saveReward())
  }

  @Builder
  private rewardLayerInput(level: number) {
    Column({ space: 5 }) {
      Text(level === 1 ? 'Level 1 room layer' : 'Level ' + level + ' (optional)')
        .fontSize(14).fontWeight(FontWeight.Bold).fontColor(Theme.cocoa)
      if (this.vm.rewardLayers[level - 1] !== null) {
        Text(this.vm.rewardLayers[level - 1]?.file.name ?? '').fontSize(13).fontColor(Theme.muted)
      } else if (!this.vm.rewardRemoveLayer[level - 1] && this.vm.savedLayer(level) !== undefined) {
        Text('Current artwork').fontSize(13).fontColor(Theme.muted)
      }
      this.secondary('Choose level ' + level + ' artwork', () => this.vm.chooseRewardLayer(this.context(), level))
      if (this.vm.rewardLayers[level - 1] !== null || (level > 1 && this.vm.savedLayer(level) !== undefined)) {
        this.secondary(this.vm.rewardRemoveLayer[level - 1] ? 'Keep level ' + level : 'Remove level ' + level,
          () => this.vm.toggleRewardLayer(level))
      }
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  private rewardPreview() {
    Column({ space: 6 }) {
      Stack({ alignContent: Alignment.TopStart }) {
        Image($rawfile('room.webp'))
          .width('100%').height('100%')
          .objectFit(ImageFit.Fill).alt('')
        ForEach(this.vm.catalog, (layer: StudioCatalogLayer) => {
          if (layer.id !== this.vm.reward?.id) {
            Image(this.vm.media(layer.url)).width(xPercent(layer.box.w)).height(yPercent(layer.box.h))
              .position({ x: xPercent(layer.box.x), y: yPercent(layer.box.y) })
              .zIndex(layer.z + 1).opacity(0.3).objectFit(ImageFit.Fill).alt('')
          }
        }, (layer: StudioCatalogLayer): string => layer.id)
        if (this.vm.currentBox() !== undefined) {
          Image(this.vm.rewardLayers[0]?.pixelMap ?? this.vm.media(this.vm.savedLayer(1)?.url))
            .width(xPercent(this.vm.currentBox()?.w ?? 0)).height(yPercent(this.vm.currentBox()?.h ?? 0))
            .position({ x: xPercent(this.vm.currentBox()?.x ?? 0), y: yPercent(this.vm.currentBox()?.y ?? 0) })
            .zIndex((Number(this.vm.rewardZ) || 0) + 1).objectFit(ImageFit.Fill)
            .alt('Reward placement preview')
          Row()
            .width(xPercent(this.vm.currentBox()?.w ?? 0)).height(yPercent(this.vm.currentBox()?.h ?? 0))
            .position({ x: xPercent(this.vm.currentBox()?.x ?? 0), y: yPercent(this.vm.currentBox()?.y ?? 0) })
            .zIndex(100002).border({ color: Theme.clay, width: 1 })
            .hitTestBehavior(HitTestMode.None)
        }
      }.width('100%').aspectRatio(STUDIO_ROOM_WIDTH / STUDIO_ROOM_HEIGHT)
      .clip(true).borderRadius(12).backgroundColor(Theme.sand)
      Text('Your reward appears in full colour against the faded shop catalog.')
        .fontSize(13).fontColor(Theme.muted)
    }.width('100%').alignItems(HorizontalAlign.Start).padding(10)
    .borderRadius(16).backgroundColor(Theme.paper)
  }

  @Builder
  private field(label: string, placeholder: string, value: string, max: number,
    inputType: InputType, id: string, change: (value: string) => void) {
    Column({ space: 5 }) {
      Text(label).fontFamily(Theme.bodyFont).fontWeight(FontWeight.Bold).fontSize(14).fontColor(Theme.cocoa)
      TextInput({ text: value, placeholder })
        .id(id).accessibilityText(label)
        .height(46).width('100%').type(inputType).maxLength(max)
        .fontFamily(Theme.bodyFont).fontColor(Theme.cocoa).backgroundColor(Theme.paper)
        .border({ color: Theme.border, width: 1 }).borderRadius(12)
        .enabled(!this.vm.busy).onChange((text: string) => change(text))
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  private paragraph(label: string, placeholder: string, value: string, max: number,
    height: number, id: string, change: (value: string) => void) {
    Column({ space: 5 }) {
      Text(label).fontFamily(Theme.bodyFont).fontWeight(FontWeight.Bold).fontSize(14).fontColor(Theme.cocoa)
      TextArea({ text: value, placeholder })
        .id(id).accessibilityText(label)
        .height(height).width('100%').maxLength(max)
        .fontFamily(Theme.bodyFont).fontColor(Theme.cocoa).backgroundColor(Theme.paper)
        .border({ color: Theme.border, width: 1 }).borderRadius(12)
        .enabled(!this.vm.busy).onChange((text: string) => change(text))
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  private metric(label: string, value: string) {
    Column({ space: 4 }) {
      Text(label).fontSize(13).fontColor(Theme.muted)
      Text(value).fontFamily(Theme.headingFont).fontSize(21).fontWeight(FontWeight.Bold).fontColor(Theme.cocoa)
    }.layoutWeight(1).constraintSize({ minHeight: 84 }).alignItems(HorizontalAlign.Start)
    .padding(12).borderRadius(14).backgroundColor(Theme.paper)
  }

  @Builder
  private heading(title: string) {
    SectionTitle({ title })
  }

  @Builder
  private empty(value: string) {
    Text(value).fontFamily(Theme.bodyFont).fontSize(15).fontColor(Theme.muted)
      .padding(16).width('100%').backgroundColor(Theme.paper).borderRadius(14)
  }

  @Builder
  private primary(title: string, id: string, action: () => void) {
    ActionButton({ label: title, testId: id, active: !this.vm.busy, onAction: () => action() })
  }

  @Builder
  private secondary(title: string, action: () => void) {
    ActionButton({ label: title, active: !this.vm.busy, secondary: true, onAction: () => action() })
  }

  private async savePost(): Promise<void> {
    await this.vm.savePost();
    this.scroller.scrollEdge(Edge.Top);
  }

  private async deletePost(): Promise<void> {
    await this.vm.deletePost();
    this.scroller.scrollEdge(Edge.Top);
  }

  private async saveReward(): Promise<void> {
    await this.vm.saveReward();
    this.scroller.scrollEdge(Edge.Top);
  }
}

function largestBucket(buckets: StudioRetentionBucket[]): number {
  return buckets.reduce((max: number, bucket: StudioRetentionBucket): number => Math.max(max, bucket.n), 1);
}
