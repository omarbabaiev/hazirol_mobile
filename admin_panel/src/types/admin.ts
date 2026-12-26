// Hazır Ol · İzi Admin Studio — Domain Types
// Aligns 1:1 with docs/izi-greenfield-backend-blueprint.md & docs/backend-service-specification.md

export type AdminRole = 'SUPER_ADMIN' | 'CONTENT_EDITOR' | 'ESSAY_REVIEWER' | 'SUPPORT_AGENT' | 'FINANCE_VIEWER';

export type TrackCode = 'MAGISTRATURA' | 'DOVLET_QULLUGU' | 'ABITURIYENT' | 'MIQ' | (string & {});
export type SubjectAccentKey = 'logic' | 'informatics' | 'azerbaijani' | 'english' | 'general';

export type QuestionType = 'MCQ' | 'OPEN_ENDED' | 'LISTENING' | 'ESSAY';
export type QuestionDifficulty = 'EASY' | 'MEDIUM' | 'HARD';
export type ContentStatus = 'DRAFT' | 'IN_REVIEW' | 'PUBLISHED' | 'ARCHIVED';

export type LeagueTier =
  | 'BRONZE'
  | 'SILVER'
  | 'GOLD'
  | 'EMERALD'
  | 'DIAMOND'
  | 'RUBY'
  | 'SAPPHIRE'
  | 'AMETHYST'
  | 'OBSIDIAN'
  | 'IZI';

export type DiamondTxReason =
  | 'IAP_PURCHASE'
  | 'AD_REWARD'
  | 'REFERRAL'
  | 'DAILY_CHEST'
  | 'GOAL_CHEST'
  | 'TOPIC_CHEST'
  | 'SHOP_FREEZE'
  | 'SHOP_XP_BOOST'
  | 'SHOP_HINT'
  | 'STREAK_REPAIR'
  | 'ENERGY_REFILL'
  | 'EXAM_PURCHASE'
  | 'CUSTOM_PRACTICE'
  | 'ADMIN_ADJUST'
  | 'REFUND';

export type ExamProductType = 'DIAGNOSTIC' | 'CUSTOM_PRACTICE' | 'TOPIC_MOCK' | 'TOPIC_BUNDLE_3' | 'GENERAL_MOCK' | 'ESSAY_STAGE';
export type EssayStatus = 'PENDING_REVIEW' | 'IN_REVIEW' | 'GRADED' | 'RETURNED';
export type ReportStatus = 'OPEN' | 'IN_PROGRESS' | 'RESOLVED' | 'DISMISSED';
export type SupportStatus = 'OPEN' | 'ANSWERED' | 'CLOSED';
export type BannerLinkType = 'IN_APP' | 'EXTERNAL';

export type NavSection =
  | 'dashboard'
  | 'catalog'
  | 'questions'
  | 'exams'
  | 'essays'
  | 'reports'
  | 'users'
  | 'economy'
  | 'gamification'
  | 'notifications'
  | 'system';

export interface AdminActor {
  id: string;
  name: string;
  email: string;
  role: AdminRole;
  mfaEnabled: boolean;
}

export interface Track {
  id: string;
  code: TrackCode;
  name: string;
  subtitle: string;
  accentKey: SubjectAccentKey;
  iconKey: string;
  ordinal: number;
  published: boolean;
  comingSoon: boolean;
  subjectsCount: number;
  learnersCount: number;
}

export interface Subject {
  id: string;
  trackId: string;
  code: string;
  name: string;
  description: string;
  accentKey: SubjectAccentKey;
  iconKey: string;
  ordinal: number;
  published: boolean;
  topicsCount: number;
  publishedQuestions: number;
  targetDimQuestions: number;
}

export interface LessonQuiz {
  id: string;
  topicId: string;
  title: string;
  ordinal: number;
  estimatedMinutes: number;
  questionCount: number;
  published: boolean;
  passThresholdPct: number; // default 50 (1 star), 70 (2 stars), 90 (3 stars)
  averageScorePct: number;
}

export interface Topic {
  id: string;
  subjectId: string;
  title: string;
  subtitle: string;
  ordinal: number;
  published: boolean;
  hasTopicChest: boolean; // odd-indexed non-last topics give +25 diamonds once
  topicChestDiamonds: number;
  quizzes: LessonQuiz[];
  mockVariantsCount: number;
  publishedQuestions: number;
}

export interface AnswerOption {
  id: string; // 'A' | 'B' | 'C' | 'D' | 'E'
  text: string;
}

export interface Question {
  id: string;
  trackId: string;
  subjectId: string;
  topicId: string;
  quizId?: string;
  type: QuestionType;
  difficulty: QuestionDifficulty;
  status: ContentStatus;
  prompt: string;
  options: AnswerOption[];
  correctOptionId?: string; // for MCQ / LISTENING
  correctOpenAnswer?: string; // for OPEN_ENDED
  hint?: string;
  explanation: string;
  audioUrl?: string;
  imageUrl?: string;
  minWords?: number; // for ESSAY
  maxWords?: number; // for ESSAY
  rubricMaxScore?: number; // default 5 for DİM 2026 essay
  isExamBankOnly: boolean; // keeps paid exam questions out of free practice map
  poolTag: 'PRACTICE' | 'DIAGNOSTIC' | 'CUSTOM_PRACTICE' | 'TOPIC_MOCK' | 'GENERAL_MOCK';
  usageCount: number;
  accuracyPct: number;
  updatedAt: string;
  updatedBy: string;
}

export interface ExamSectionBlueprint {
  subjectId: string;
  subjectName: string;
  totalQuestions: number;
  openEndedCount: number;
  hasListening: boolean;
  maxScore: number;
  readyQuestions: number;
}

export interface ExamProduct {
  id: string;
  trackId: string;
  type: ExamProductType;
  title: string;
  subtitle: string;
  topicId?: string;
  variantLabel?: string;
  questionCount: number;
  durationMinutes: number;
  priceDiamonds: number;
  originalPriceDiamonds?: number;
  includesEssay: boolean;
  freeOnce?: boolean;
  published: boolean;
  readyQuestions: number;
  requiredQuestions: number;
  attemptsCount: number;
  avgScorePct: number;
  sections?: ExamSectionBlueprint[];
}

export interface EssaySubmission {
  id: string;
  attemptId: string;
  userCode: string; // anonymized for unbiased grading
  trackName: string;
  variantTitle: string;
  prompt: string;
  answerText: string;
  wordCount: number;
  minWords: number;
  maxWords: number;
  status: EssayStatus;
  score?: number; // 0..5
  rubricBreakdown?: {
    content: number; // 0..2
    structure: number; // 0..1.5
    language: number; // 0..1.5
  };
  feedback?: string;
  reviewerName?: string;
  submittedAt: string;
  reviewedAt?: string;
}

export type QuestionReportReason =
  | 'WRONG_ANSWER'
  | 'UNCLEAR_QUESTION'
  | 'TYPO'
  | 'BROKEN_MEDIA'
  | 'UNCLEAR_EXPLANATION'
  | 'DUPLICATE';

export interface QuestionReport {
  id: string;
  questionId: string;
  questionPreview: string;
  subjectId: string;
  topicTitle: string;
  reporterDisplayName: string;
  reason: QuestionReportReason;
  note: string;
  status: ReportStatus;
  createdAt: string;
  resolvedBy?: string;
  resolutionNote?: string;
}

export interface SupportTicket {
  id: string;
  userDisplayName: string;
  userEmail: string;
  category: 'PAYMENT' | 'ACCOUNT' | 'CONTENT' | 'BUG' | 'GENERAL';
  subject: string;
  message: string;
  status: SupportStatus;
  adminReply?: string;
  createdAt: string;
  updatedAt: string;
}

export interface FaqItem {
  id: string;
  category: string;
  question: string;
  answer: string;
  ordinal: number;
  published: boolean;
}

export interface LegalDocument {
  type: 'privacy' | 'terms' | 'refund' | 'deletion';
  title: string;
  version: string;
  content: string;
  updatedAt: string;
}

/** Matches Flutter `AvatarStyle` (13 persisted features, schemaVersion = 1). */
export interface AvatarConfigDto {
  version: number;
  look: number;      // 0..1 (Oğlan, Qız)
  fabric: number;    // 0..4
  skin: number;      // 0..14
  shirt: number;     // 0..9
  top: number;       // 0..5
  eyes: number;      // 0..5
  mouth: number;     // 0..5
  hairColor: number; // 0..9
  hair: number;      // 0..9
  glasses: number;   // 0..5
  detail: number;    // 0..5
  backdrop: number;  // 0..9
  outfit: number;    // 0..19 (4=Kosmonavt >=250 XP, 5=Çempion >=1000 XP)
}

export interface AdminUser {
  id: string;
  name: string;
  surname: string;
  displayName: string; // STRICT RULE: name + " " + surname (never username!)
  username: string;
  email: string;
  activeTrackId: string;
  provider: 'EMAIL' | 'GOOGLE' | 'APPLE';
  status: 'ACTIVE' | 'BLOCKED' | 'PENDING_DELETION';
  xp: number;
  weeklyXp: number;
  leagueTier: LeagueTier;
  leagueEligible: boolean;
  completedDistinctQuizzes: number;
  streak: number;
  longestStreak: number;
  freezeCount: number;
  hintCount: number;
  energy: number;
  maxEnergy: number;
  diamonds: number;
  subscription: 'FREE' | 'IZI_PLUS_MONTHLY' | 'IZI_PLUS_YEARLY';
  subscriptionEndsAt?: string;
  ownedExamVariants: number;
  dailyGoalQuestions: 10 | 20 | 30;
  registeredAt: string;
  lastActiveAt: string;
  devicesCount: number;
  shadowFlagged: boolean;
  avatarColor: string;
  initials: string;
  avatar: AvatarConfigDto;
  xpHistory: { date: string; delta: number; source: string }[];
  entitlements: { id: string; label: string; type: 'SUBSCRIPTION' | 'EXAM_VARIANT' | 'BUNDLE'; grantedAt: string; source: 'IAP' | 'ADMIN_GRANT' | 'DIAMOND_PURCHASE' }[];
}

export interface DiamondTransaction {
  id: string;
  userId: string;
  userDisplayName: string;
  delta: number;
  balanceAfter: number;
  reason: DiamondTxReason;
  refLabel: string;
  idempotencyKey: string;
  provider?: 'APPLE' | 'GOOGLE' | 'ADMOB' | 'ADMIN';
  createdAt: string;
}

export interface ShopItemConfig {
  id: string;
  key: 'STREAK_FREEZE' | 'XP_BOOST' | 'HINT' | 'STREAK_REPAIR' | 'ENERGY_REFILL' | 'EXTRA_TIME';
  name: string;
  description: string;
  priceDiamonds: number;
  effectSummary: string;
  active: boolean;
  comingSoon?: boolean;
  salesLast7d: number;
}

export interface DiamondPackConfig {
  sku: string;
  name: string;
  diamonds: number;
  targetPriceAzn: string;
  active: boolean;
  badge?: string;
  purchasesLast30d: number;
}

export interface PromoCode {
  id: string;
  code: string;
  rewardType: 'DIAMONDS' | 'XP_BOOST_MIN' | 'IZI_PLUS_DAYS' | 'DISCOUNT_PCT';
  value: number;
  maxUses: number;
  usedCount: number;
  expiresAt: string;
  active: boolean;
}

export interface EconomySettings {
  maxEnergy: number;
  initialEnergy: number;
  rechargeMinutesPerPoint: number;
  dailyFreeEnergyClaim: number;
  comboBonusEvery: number;
  comboBonusEnergy: number;
  dailyChestDiamonds: number;
  goalChestDiamonds: number;
  goalChestBoostMinutes: number;
  topicChestDiamonds: number;
  rewardedAdDiamonds: number;
  rewardedAdDailyLimit: number;
  referralBonusDiamonds: number;
  customPracticePriceAB: '50' | '60';
  timezone: 'Asia/Baku';
}

export type BannerDeepLink =
  | 'store'
  | 'mock-exam'
  | 'subjects'
  | 'subscription'
  | 'promo'
  | 'mistakes'
  | 'stats'
  | 'saved'
  | 'achievements'
  | 'referral'
  | 'leaderboard'
  | 'profile';

export interface MobileBanner {
  id: string;
  title: string;
  subtitle: string;
  ctaLabel: string;
  linkType: BannerLinkType;
  deepLink: string;
  accentColor: string;
  placement: 'HOME_TOP' | 'SHOP_TOP' | 'EXAMS_TOP';
  enabled: boolean;
  priority: number;
  clicks: number;
  impressions: number;
  startsAt?: string;
  endsAt?: string;
}

export interface PushCampaign {
  id: string;
  key: 'DAILY_REMINDER' | 'STREAK_DANGER' | 'WEEKLY_LEAGUE' | 'ESSAY_REVIEWED' | 'CUSTOM';
  name: string;
  channelId: 'hazirol_push_v2' | 'daily_study_v2';
  iosCategory: 'izi_push' | 'izi_reminder';
  titleTemplate: string;
  bodyTemplate: string;
  scheduleBaku: string;
  screen: BannerDeepLink;
  enabled: boolean;
  lastRunAt?: string;
  sentCount: number;
  openRatePct: number;
}

export interface SocialPostPreview {
  id: string;
  type: 'DAILY_QUESTION' | 'STREAK_MILESTONE' | 'WEEKLY_XP' | 'DAILY_XP' | 'PERFECT_QUIZ' | 'LEAGUE_PROMOTION' | 'MEDAL_EARNED';
  authorDisplayName: string;
  authorInitials: string;
  authorColor: string;
  summary: string;
  kudosCount: number;
  createdAt: string;
  hidden: boolean;
}

export interface FraudSignal {
  id: string;
  userId: string;
  userDisplayName: string;
  type: 'RAPID_CORRECT_ANSWERS' | 'REFERRAL_SAME_DEVICE' | 'AD_REPLAY_ATTEMPT' | 'SESSION_ABUSE';
  severity: 'HIGH' | 'MEDIUM' | 'LOW';
  detail: string;
  status: 'OPEN' | 'SHADOW_FLAGGED' | 'CLEARED';
  detectedAt: string;
}

export interface AuditLogEntry {
  id: string;
  actorName: string;
  actorRole: AdminRole;
  action: string;
  entityType: string;
  entityId: string;
  summary: string;
  ipMasked: string;
  createdAt: string;
}

export interface AdminDashboardSnapshot {
  activeLearnersToday: number;
  activeLearnersDeltaPct: number;
  publishedQuestions: number;
  targetDimQuestions: number;
  pendingEssays: number;
  openReports: number;
  openTickets: number;
  diamondsCirculatedToday: number;
  diamondsSpentToday: number;
  iziPlusSubscribers: number;
  iziPlusSubscribersTotalSeed: number;
  ledgerDiscrepancy: number; // 0 = healthy
  dailyActivitySeries: { day: string; lessons: number; exams: number; activeUsers: number }[];
  economyFlowSeries: { name: string; earned: number; spent: number }[];
  dimReadiness: {
    subject: string;
    accent: string;
    current: number;
    targetFirstRelease: number;
    targetFull3Variants: number;
  }[];
  recentAudit: AuditLogEntry[];
}

export interface ApiContractEndpoint {
  module: string;
  method: 'GET' | 'POST' | 'PUT' | 'PATCH' | 'DELETE';
  greenfieldPath: string;
  legacySwaggerPath?: string;
  status: 'READY_IN_SPEC' | 'EXTEND_LEGACY' | 'NEW_GREENFIELD';
  notes: string;
}

export interface AdminStoreState {
  actor: AdminActor;
  tracks: Track[];
  subjects: Subject[];
  topics: Topic[];
  questions: Question[];
  examProducts: ExamProduct[];
  essays: EssaySubmission[];
  reports: QuestionReport[];
  tickets: SupportTicket[];
  faqs: FaqItem[];
  legalDocs: LegalDocument[];
  users: AdminUser[];
  transactions: DiamondTransaction[];
  shopItems: ShopItemConfig[];
  diamondPacks: DiamondPackConfig[];
  promoCodes: PromoCode[];
  economySettings: EconomySettings;
  banners: MobileBanner[];
  campaigns: PushCampaign[];
  socialPosts: SocialPostPreview[];
  fraudSignals: FraudSignal[];
  auditLogs: AuditLogEntry[];
}
