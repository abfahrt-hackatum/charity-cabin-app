import { common } from '@kit.AbilityKit';
import { image } from '@kit.ImageKit';
import { http } from '@kit.NetworkKit';
import { Box } from '../../models/Donor';
import {
  StudioCatalogLayer, StudioCatalogResult, StudioImpactInput, StudioOverview,
  StudioPost, StudioPostResult, StudioPostsResult, StudioReward, StudioRewardResult, StudioRewardSprite, StudioRewardSummary
} from '../../models/Studio';
import {
  StudioFile, StudioLayerUpload, chooseStudioFile, cropStudioLayer, prepareStudioThumbnail, studioField, studioUpload
} from '../../platform/StudioMedia';
import { ApiClient, ApiError } from '../../services/ApiClient';

export type StudioPage = 'overview' | 'posts' | 'post' | 'rewards' | 'reward';
export type StudioTab = 'overview' | 'posts' | 'rewards';

const POST_PAGE_SIZE: number = 30;

@ObservedV2
export class StudioViewModel {
  @Trace page: StudioPage = 'overview';
  @Trace busy: boolean = false;
  @Trace error: string = '';
  @Trace notice: string = '';
  @Trace overview: StudioOverview | null = null;
  @Trace impactEuros: string = '';
  @Trace impactOne: string = '';
  @Trace impactMany: string = '';
  @Trace impactSource: string = '';
  @Trace posts: StudioPost[] = [];
  @Trace hasMorePosts: boolean = false;
  @Trace post: StudioPost | null = null;
  @Trace postTitle: string = '';
  @Trace postBody: string = '';
  @Trace postPicked: StudioFile | null = null;
  @Trace postRemoveImage: boolean = false;
  @Trace confirmDelete: boolean = false;
  @Trace rewards: StudioRewardSummary[] = [];
  @Trace catalog: StudioCatalogLayer[] = [];
  @Trace reward: StudioReward | null = null;
  @Trace rewardName: string = '';
  @Trace rewardDescription: string = '';
  @Trace rewardPrice: string = '30';
  @Trace rewardMonths: string = '5';
  @Trace rewardKind: string = 'floor';
  @Trace rewardZ: string = '10000';
  @Trace rewardActive: boolean = true;
  @Trace rewardThumb: StudioFile | null = null;
  @Trace rewardRemoveThumb: boolean = false;
  @Trace rewardLayers: (StudioLayerUpload | null)[] = [null, null, null];
  @Trace rewardRemoveLayer: boolean[] = [false, false, false];

  private api: ApiClient | null = null;
  private onSessionExpired: () => void = () => {};
  private manuallySetLayerOrder: boolean = false;
  private disposed: boolean = false;

  connect(api: ApiClient, onSessionExpired: () => void): void {
    this.api = api;
    this.onSessionExpired = onSessionExpired;
    this.disposed = false;
  }

  dispose(): void {
    this.disposed = true;
    this.releaseLayers();
  }

  media(path: string | null | undefined): string {
    return this.api?.media(path) ?? '';
  }

  activeTab(): StudioTab {
    if (this.page === 'post') {
      return 'posts';
    }
    if (this.page === 'reward') {
      return 'rewards';
    }
    return this.page;
  }

  async open(tab: StudioTab, keepNotice: boolean = false): Promise<void> {
    await this.run(async (api: ApiClient) => {
      this.confirmDelete = false;
      this.releaseLayers();
      this.page = tab;
      if (!keepNotice) {
        this.notice = '';
      }
      if (tab === 'overview') {
        await this.fetchOverview(api);
      } else if (tab === 'posts') {
        await this.fetchPosts(api, false);
      } else {
        await this.fetchRewards(api);
      }
    });
  }

  async nextPosts(): Promise<void> {
    await this.run(async (api: ApiClient) => {
      await this.fetchPosts(api, true);
    });
  }

  private async fetchOverview(api: ApiClient): Promise<void> {
    const overview = await api.get<StudioOverview>('/ngo');
    this.overview = overview;
    this.impactEuros = overview.ngo.impactCents === null ? '' : (overview.ngo.impactCents / 100).toString();
    this.impactOne = overview.ngo.impactUnitOne ?? '';
    this.impactMany = overview.ngo.impactUnit ?? '';
    this.impactSource = overview.ngo.impactSource ?? '';
  }

  private async fetchPosts(api: ApiClient, append: boolean): Promise<void> {
    const offset = append ? this.posts.length : 0;
    const data = await api.get<StudioPostsResult>('/ngo/posts?limit=' + POST_PAGE_SIZE + '&offset=' + offset);
    this.posts = append ? this.posts.concat(data.posts) : data.posts;
    this.hasMorePosts = data.hasMore;
  }

  private async fetchRewards(api: ApiClient): Promise<void> {
    const data = await api.get<StudioCatalogResult>('/ngo/assets');
    this.rewards = data.items;
    this.catalog = data.catalog;
  }

  async saveImpact(): Promise<void> {
    const euros = this.impactEuros.trim().replace(',', '.');
    if (euros.length > 0 && (!/^\d+(\.\d{1,2})?$/.test(euros) || Number(euros) <= 0)) {
      this.error = 'Add a cost above €0 using up to two decimal places.';
      return;
    }
    const input: StudioImpactInput = {
      costCents: euros.length === 0 ? null : Math.round(Number(euros) * 100),
      one: this.impactOne.trim(),
      many: this.impactMany.trim(),
      source: this.impactSource.trim()
    };
    await this.run(async (api: ApiClient) => {
      await api.send<Object>('/ngo/impact', http.RequestMethod.PUT, input);
      this.notice = input.costCents === null ? 'Impact unit cleared.' : 'Impact unit saved.';
      await this.fetchOverview(api);
    });
  }

  async editPost(id: string = ''): Promise<void> {
    await this.run(async (api: ApiClient) => {
      const post = id.length > 0 ? (await api.get<StudioPostResult>(postPath(id))).post : null;
      this.post = post;
      this.postTitle = post?.title ?? '';
      this.postBody = post?.body ?? '';
      this.postPicked = null;
      this.postRemoveImage = false;
      this.confirmDelete = false;
      this.notice = '';
      this.page = 'post';
    });
  }

  async choosePostImage(context: common.UIAbilityContext): Promise<void> {
    await this.run(async () => {
      const file = await chooseStudioFile(context, ['.png', '.jpg', '.jpeg', '.webp']);
      if (file !== null) {
        this.postPicked = file;
        this.postRemoveImage = false;
      }
    });
  }

  togglePostImage(): void {
    if (this.postPicked !== null) {
      this.postPicked = null;
      return;
    }
    this.postRemoveImage = !this.postRemoveImage;
  }

  async savePost(): Promise<void> {
    if (!this.postTitle.trim() || !this.postBody.trim()) {
      this.error = 'Add a title and some text.';
      return;
    }
    const current = this.post;
    const parts: http.MultiFormData[] = [
      studioField('title', this.postTitle.trim()),
      studioField('body', this.postBody.trim())
    ];
    if (this.postPicked !== null) {
      parts.push(studioUpload('image', this.postPicked));
    } else if (this.postRemoveImage) {
      parts.push(studioField('removeImage', 'on'));
    }
    await this.run(async (api: ApiClient) => {
      await api.sendForm<StudioPostResult>(
        current === null ? '/ngo/posts' : postPath(current.id),
        current === null ? http.RequestMethod.POST : http.RequestMethod.PUT, parts);
      this.postPicked = null;
      this.notice = current === null ? 'Update published.' : 'Update saved.';
      this.page = 'posts';
      await this.fetchPosts(api, false);
    });
  }

  async deletePost(): Promise<void> {
    const id = this.post?.id ?? '';
    if (!this.confirmDelete || id.length === 0) {
      return;
    }
    await this.run(async (api: ApiClient) => {
      await api.delete(postPath(id));
      this.confirmDelete = false;
      this.notice = 'Update deleted.';
      this.page = 'posts';
      await this.fetchPosts(api, false);
    });
  }

  async editReward(id: string = ''): Promise<void> {
    await this.run(async (api: ApiClient) => {
      let asset: StudioReward | null = null;
      if (id.length > 0) {
        const data = await api.get<StudioRewardResult>(rewardPath(id));
        asset = data.asset;
        this.catalog = data.catalog;
      } else if (this.catalog.length === 0) {
        await this.fetchRewards(api);
      }
      this.releaseLayers();
      this.reward = asset;
      this.rewardName = asset?.name ?? '';
      this.rewardDescription = asset?.description ?? '';
      this.rewardPrice = (asset?.price ?? 30).toString();
      this.rewardMonths = (asset?.requiredMonths ?? 5).toString();
      this.rewardKind = asset?.kind ?? 'floor';
      this.rewardZ = (asset?.z ?? 10000).toString();
      this.rewardActive = asset?.active ?? true;
      this.rewardThumb = null;
      this.rewardRemoveThumb = false;
      this.rewardRemoveLayer = [false, false, false];
      this.manuallySetLayerOrder = false;
      this.notice = '';
      this.page = 'reward';
    });
  }

  async chooseRewardLayer(context: common.UIAbilityContext, level: number): Promise<void> {
    await this.run(async () => {
      const file = await chooseStudioFile(context, ['.png', '.svg']);
      if (file === null) {
        return;
      }
      const upload = await cropStudioLayer(file);
      if (this.disposed) {
        this.releasePixelMap(upload.pixelMap);
        return;
      }
      const selected = this.rewardLayers.slice();
      const previous = selected[level - 1];
      selected[level - 1] = upload;
      this.rewardLayers = selected;
      this.setRemoveLayer(level, false);
      this.releasePixelMap(previous?.pixelMap);
      if (level === 1 && !this.manuallySetLayerOrder) {
        this.applySuggestedLayerOrder();
      }
    });
  }

  async chooseRewardThumbnail(context: common.UIAbilityContext): Promise<void> {
    await this.run(async () => {
      const file = await chooseStudioFile(context, ['.png', '.svg', '.webp']);
      if (file !== null) {
        this.rewardThumb = await prepareStudioThumbnail(file);
        this.rewardRemoveThumb = false;
      }
    });
  }

  toggleRewardThumbnail(): void {
    if (this.rewardThumb !== null) {
      this.rewardThumb = null;
      return;
    }
    this.rewardRemoveThumb = !this.rewardRemoveThumb;
  }

  savedLayer(level: number): StudioRewardSprite | undefined {
    return this.reward?.sprites.find((sprite) => sprite.level === level);
  }

  toggleRewardLayer(level: number): void {
    const selected = this.rewardLayers.slice();
    const previous = selected[level - 1];
    if (previous !== null) {
      selected[level - 1] = null;
      this.rewardLayers = selected;
      this.releasePixelMap(previous.pixelMap);
      return;
    }
    if (level > 1 && this.savedLayer(level) !== undefined) {
      this.setRemoveLayer(level, !this.rewardRemoveLayer[level - 1]);
    }
  }

  setRewardPlacement(kind: string): void {
    this.rewardKind = kind;
    if (!this.manuallySetLayerOrder) {
      this.applySuggestedLayerOrder();
    }
  }

  setRewardLayerOrder(value: string): void {
    this.rewardZ = value;
    this.manuallySetLayerOrder = true;
  }

  currentBox(): Box | undefined {
    return this.rewardLayers[0]?.box ?? this.savedLayer(1);
  }

  suggestedLayerOrder(): number {
    const base = this.rewardKind === 'wall' ? 0 : this.rewardKind === 'rug' ? 5000 : 10000;
    const box = this.currentBox();
    return box === undefined ? base : base + box.y + box.h;
  }

  applySuggestedLayerOrder(): void {
    this.manuallySetLayerOrder = false;
    this.rewardZ = this.suggestedLayerOrder().toString();
  }

  async saveReward(): Promise<void> {
    if (!this.rewardName.trim() || !this.rewardDescription.trim()) {
      this.error = 'Add a name and description.';
      return;
    }
    const price = Number(this.rewardPrice);
    const months = Number(this.rewardMonths);
    const z = Number(this.rewardZ);
    if (!Number.isInteger(price) || price < 1 || price > 500 ||
      !Number.isInteger(months) || months < 1 || months > 36 ||
      this.rewardZ.trim().length === 0 || !Number.isInteger(z) || z < 0 || z > 100000) {
      this.error = 'Check the price (1–500), months (1–36), and layer order (0–100000).';
      return;
    }
    if (!this.hasRewardLayer(1)) {
      this.error = 'Choose a room layer for level 1.';
      return;
    }
    if (this.hasRewardLayer(3) && !this.hasRewardLayer(2)) {
      this.error = 'Level 3 art needs level 2 art.';
      return;
    }
    const fields: http.MultiFormData[] = [
      studioField('name', this.rewardName.trim()), studioField('description', this.rewardDescription.trim()),
      studioField('price', this.rewardPrice), studioField('requiredMonths', this.rewardMonths),
      studioField('kind', this.rewardKind), studioField('z', this.rewardZ)
    ];
    if (this.rewardActive) {
      fields.push(studioField('active', 'on'));
    }
    if (this.rewardThumb !== null) {
      fields.push(studioUpload('thumb', this.rewardThumb));
    } else if (this.rewardRemoveThumb) {
      fields.push(studioField('removeThumb', 'on'));
    }
    for (let level = 1; level <= 3; level++) {
      this.addLayerFields(fields, level);
    }
    const current = this.reward;
    await this.run(async (api: ApiClient) => {
      await api.sendForm<StudioRewardResult>(
        current === null ? '/ngo/assets' : rewardPath(current.id),
        current === null ? http.RequestMethod.POST : http.RequestMethod.PUT, fields);
      this.notice = current === null ? 'Reward created.' : 'Reward saved.';
      this.page = 'rewards';
      this.releaseLayers();
      await this.fetchRewards(api);
    });
  }

  private addLayerFields(parts: http.MultiFormData[], level: number): void {
    const suffix = level.toString();
    const picked = this.rewardLayers[level - 1];
    if (picked !== null) {
      parts.push(studioUpload('layer' + suffix, picked.file));
      parts.push(studioField('x' + suffix, picked.box.x.toString()));
      parts.push(studioField('y' + suffix, picked.box.y.toString()));
      parts.push(studioField('w' + suffix, picked.box.w.toString()));
      parts.push(studioField('h' + suffix, picked.box.h.toString()));
    } else if (this.rewardRemoveLayer[level - 1]) {
      parts.push(studioField('removeLayer' + suffix, 'on'));
    }
  }

  private hasRewardLayer(level: number): boolean {
    return this.rewardLayers[level - 1] !== null ||
      (!this.rewardRemoveLayer[level - 1] && this.savedLayer(level) !== undefined);
  }

  private setRemoveLayer(level: number, remove: boolean): void {
    const options = this.rewardRemoveLayer.slice();
    options[level - 1] = remove;
    this.rewardRemoveLayer = options;
  }

  private releaseLayers(): void {
    const layers = this.rewardLayers;
    this.rewardLayers = [null, null, null];
    for (const layer of layers) {
      this.releasePixelMap(layer?.pixelMap);
    }
  }

  private releasePixelMap(pixels: image.PixelMap | undefined): void {
    if (pixels !== undefined) {
      pixels.release().catch(() => {});
    }
  }

  private async run(work: (api: ApiClient) => Promise<void>): Promise<void> {
    if (this.busy || this.api === null || this.disposed) {
      return;
    }
    this.busy = true;
    this.error = '';
    try {
      await work(this.api);
    } catch (error) {
      if (error instanceof ApiError && error.status === 401) {
        this.onSessionExpired();
      } else if (error instanceof Error && error.message.length > 0) {
        this.error = error.message;
      } else {
        this.error = 'The operation could not be completed. Please try again.';
      }
    } finally {
      this.busy = false;
    }
  }
}

function postPath(id: string): string {
  return '/ngo/posts/' + encodeURIComponent(id);
}

function rewardPath(id: string): string {
  return '/ngo/assets/' + encodeURIComponent(id);
}
