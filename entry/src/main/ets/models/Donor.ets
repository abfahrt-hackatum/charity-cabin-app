export interface Box {
  x: number;
  y: number;
  w: number;
  h: number;
}

export interface Sprite {
  url: string;
  box: Box;
}

export interface VinylArt {
  id: string;
  title: string;
  ngoName: string;
  color: string;
  logoUrl: string | null;
}

export interface Vinyl extends VinylArt {
  description: string;
  price: number;
  ngoId: string;
}

export interface VinylShelf {
  store: Vinyl[];
  collection: Vinyl[];
  onPlayer: string | null;
}

export interface UpgradeStep {
  level: number;
  cost: number;
  readyAt: number;
  ready: boolean;
  daysLeft: number;
  buildDays: number;
  progress: number;
}

export interface Upgrade {
  level: number;
  maxLevel: number;
  next: UpgradeStep | null;
}

export interface Exclusive {
  ngoName: string;
  color: string;
  logoUrl: string | null;
  requiredMonths: number;
}

export interface RoomLayer extends Sprite {
  id: string;
  name: string;
  z: number;
  upgrade?: Upgrade;
  exclusive?: Exclusive;
  vinyl?: VinylArt | null;
}

export interface Wallet {
  earned: number;
  claimable: number;
  balance: number;
  spendable: number;
}

export interface Clock {
  currentMonth: number;
  dayInMonth: number;
  elapsedDays: number;
}

export interface RoomUser {
  name: string;
  monthlyAmount: number;
  signupBonus: number;
  timeOffsetDays: number;
}

export interface RoomData {
  layers: RoomLayer[];
  unreadNews: number;
  unlockedRewards?: number;
  wallet: Wallet;
  clock: Clock | null;
  user: RoomUser;
}

export interface Loyalty {
  ngoId: string;
  ngoName: string;
  ngoColor: string;
  ngoLogoUrl: string | null;
  supporting: boolean;
  months: number;
  required: number;
  unlocked: boolean;
  remaining: number;
  ratio: number;
}

export interface Offer {
  id: string;
  name: string;
  description: string;
  price: number;
  z: number;
  art: Sprite;
  thumbUrl: string | null;
  owned: boolean;
  available: boolean;
  levels: number;
  loyalty: Loyalty | null;
}

export interface Reward {
  id: string;
  name: string;
  url: string;
  thumbUrl: string | null;
  owned: boolean;
  loyalty: Loyalty;
}

export interface ShopData {
  offers: Offer[];
  rewards: Reward[];
  wallet: Wallet;
}

export interface OfferData {
  item: Offer;
  layers: RoomLayer[];
  parentName: string | null;
  wallet: Wallet;
  monthlyAmount?: number;
}

export interface EmptyBody {}

export interface CollectResult {
  collected: number;
}

export interface UpgradeResult {
  upgraded: string;
  name: string;
  level: number;
}

export interface PurchaseResult {
  purchased: string;
}

export interface VinylPurchase {
  bought: string;
}

export interface Playing {
  vinylId: string | null;
}

export interface Cause {
  id: string;
  name: string;
  description: string;
}

export interface GivingNgo {
  id: string;
  shortName: string;
  color: string;
  logoUrl: string | null;
}

export interface MatchNgo extends GivingNgo {
  categoryId: string;
  tagline: string;
}

export interface PaymentOptions {
  enabled: boolean;
  skippable: boolean;
}

export interface Subscription {
  amount: number;
  nextPayment: number;
}

export interface SettingsPaymentOptions extends PaymentOptions {
  subscribed: boolean;
  stripeDonor: boolean;
  subscription: Subscription | null;
}

export interface OnboardingData {
  categories: Cause[];
  ngos: MatchNgo[];
  payments: PaymentOptions;
}

export interface Allocation {
  ngoId: string;
  percent: number;
}

export interface GivingBody {
  amount: number;
  allocations: Allocation[];
  payment: string;
  confirmAmount?: number;
}

export interface PaymentConfirmation {
  from: number;
  to: number;
  nextPayment: number;
}

export interface GivingResult {
  started?: boolean;
  saved?: boolean;
  changed?: Subscription | null;
  confirm?: PaymentConfirmation;
  checkoutUrl?: string;
}

export interface CheckoutStatus {
  status: string;
}

export interface SettingsData {
  allocations: Allocation[];
  ngos: GivingNgo[];
  email: string;
  monthlyAmount: number;
  timeOffsetDays: number;
  payments: SettingsPaymentOptions;
}

export interface TimeStep {
  days: number;
}

export interface UnlockedReward {
  id: string;
  name: string;
  ngoName: string;
}

export interface TimeResult {
  skipped: number;
  unlocked: UnlockedReward[];
}

export interface GivingSplit {
  id: string;
  shortName: string;
  color: string;
  cents: number;
}

export interface ImpactUnit {
  one: string;
  many: string;
  source: string | null;
}

export interface ImpactEstimate {
  count: number;
  progress: number;
}

export interface ImpactNgo extends GivingNgo {
  name: string;
  website: string;
  percent: number;
  months: number;
  cents: number;
  unit: ImpactUnit | null;
  impact: ImpactEstimate | null;
}

export interface NewsNgo {
  id: string;
  shortName: string;
  color: string;
}

export interface NewsPost {
  id: string;
  ngoId: string;
  ngoName: string;
  ngoColor: string;
  ngoLogo: string | null;
  title: string;
  body: string;
  imageUrl: string | null;
  createdAt: string;
  updatedAt: string | null;
  isNew: boolean;
}

export interface HistoryPart {
  ngoId: string;
  cents: number;
}

export interface History {
  month: number;
  date: string;
  parts: HistoryPart[];
}

export interface ImpactData {
  totalCents: number;
  monthsGiving: number;
  monthlyAmount: number;
  nextGiftInDays: number | null;
  split: GivingSplit[];
  current: ImpactNgo[];
  past: ImpactNgo[];
  history: History[];
  news: NewsPost[];
  newsNgos: NewsNgo[];
}

export interface PostcardNgo {
  name: string;
  color: string;
}

export interface PostcardStats {
  name: string;
  totalCents: number;
  since: number | null;
  ngos: PostcardNgo[];
}

export interface PostcardData {
  layers: RoomLayer[];
  stats: PostcardStats;
}
