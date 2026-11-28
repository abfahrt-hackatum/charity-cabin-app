import { Box } from './Donor';

export interface StudioOrganisation {
  id: string;
  shortName: string;
  color: string;
  logoUrl: string | null;
  impactCents: number | null;
  impactUnitOne: string | null;
  impactUnit: string | null;
  impactSource: string | null;
}

export interface StudioStats {
  totalCents: number;
  donors: number;
  activeSupporters: number;
  posts: number;
  rewards: number;
}

export interface StudioRetentionBucket {
  label: string;
  n: number;
}

export interface StudioOverview {
  ngo: StudioOrganisation;
  stats: StudioStats;
  buckets: StudioRetentionBucket[];
}

export interface StudioImpactInput {
  costCents: number | null;
  one: string;
  many: string;
  source: string;
}

export interface StudioPost {
  id: string;
  ngoId: string;
  title: string;
  body: string;
  imageUrl: string | null;
  createdAt: string;
  updatedAt: string | null;
}

export interface StudioPostResult {
  post: StudioPost;
}

export interface StudioPostsResult {
  posts: StudioPost[];
  hasMore: boolean;
}

export interface StudioCatalogLayer {
  id: string;
  name: string;
  z: number;
  box: Box;
  url: string;
}

export interface StudioRewardSprite extends Box {
  level: number;
  url: string;
}

export interface StudioRewardFields {
  id: string;
  name: string;
  description: string;
  price: number;
  requiredMonths: number;
  kind: string;
  z: number;
  active: boolean;
  thumbUrl: string | null;
}

export interface StudioReward extends StudioRewardFields {
  sprites: StudioRewardSprite[];
}

export interface StudioRewardSummary extends StudioRewardFields {
  url: string;
  owners: number;
}

export interface StudioRewardResult {
  asset: StudioReward;
  catalog: StudioCatalogLayer[];
}

export interface StudioCatalogResult {
  items: StudioRewardSummary[];
  catalog: StudioCatalogLayer[];
}

export const STUDIO_ROOM_WIDTH: number = 1798;
export const STUDIO_ROOM_HEIGHT: number = 1876;
