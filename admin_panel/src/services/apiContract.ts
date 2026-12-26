import type {
  AdminDashboardSnapshot,
  AdminStoreState,
  AdminUser,
  ContentStatus,
  DiamondTxReason,
  EconomySettings,
  EssaySubmission,
  ExamProduct,
  FaqItem,
  FraudSignal,
  LegalDocument,
  LessonQuiz,
  MobileBanner,
  PromoCode,
  Question,
  QuestionReport,
  ReportStatus,
  ShopItemConfig,
  Subject,
  SupportTicket,
  Topic,
  Track,
} from '../types/admin';

/**
 * Clean backend-agnostic Admin API contract.
 *
 * The admin panel talks ONLY through this interface.
 * Right now it uses `mockAdminApi` (localStorage-backed, zero network calls).
 * Backend developers simply implement `httpAdminApi` matching these methods
 * and flip the single export in `src/services/index.ts`.
 */
export interface AdminApiAdapter {
  readonly mode: 'mock' | 'http';

  getState(): Promise<AdminStoreState>;
  resetMockData(): Promise<AdminStoreState>;

  // Dashboard
  getDashboard(): Promise<AdminDashboardSnapshot>;

  // Catalog
  createTrack(input: Omit<Track, 'id' | 'subjectsCount' | 'learnersCount' | 'comingSoon'>): Promise<Track>;
  updateTrack(trackId: string, patch: Pick<Track, 'name' | 'subtitle' | 'code' | 'accentKey' | 'iconKey'>): Promise<Track>;
  deleteTrack(trackId: string): Promise<void>;
  toggleTrackPublished(trackId: string, published: boolean): Promise<Track>;
  createSubject(input: Omit<Subject, 'id' | 'topicsCount' | 'publishedQuestions'>): Promise<Subject>;
  updateSubject(subjectId: string, patch: Pick<Subject, 'name' | 'code' | 'description' | 'accentKey' | 'iconKey' | 'targetDimQuestions'>): Promise<Subject>;
  deleteSubject(subjectId: string): Promise<void>;
  toggleSubjectPublished(subjectId: string, published: boolean): Promise<void>;
  createTopic(input: Omit<Topic, 'id' | 'quizzes' | 'mockVariantsCount' | 'publishedQuestions'>): Promise<Topic>;
  updateTopic(topicId: string, patch: Pick<Topic, 'title' | 'subtitle' | 'hasTopicChest'>): Promise<Topic>;
  deleteTopic(topicId: string): Promise<void>;
  moveTopic(topicId: string, direction: 'up' | 'down'): Promise<void>;
  toggleTopicPublished(topicId: string, published: boolean): Promise<Topic>;
  createQuiz(topicId: string, input: Omit<LessonQuiz, 'id' | 'topicId' | 'averageScorePct'>): Promise<LessonQuiz>;
  updateQuiz(topicId: string, quizId: string, patch: Pick<LessonQuiz, 'title' | 'estimatedMinutes' | 'questionCount' | 'passThresholdPct'>): Promise<LessonQuiz>;
  deleteQuiz(topicId: string, quizId: string): Promise<void>;
  toggleQuizPublished(topicId: string, quizId: string, published: boolean): Promise<void>;

  // Questions
  saveQuestion(question: Partial<Question> & Pick<Question, 'trackId' | 'subjectId' | 'topicId' | 'type' | 'difficulty' | 'prompt' | 'explanation' | 'poolTag'>): Promise<Question>;
  updateQuestionStatus(questionId: string, status: ContentStatus): Promise<Question>;
  deleteQuestion(questionId: string): Promise<void>;
  bulkImportQuestions(items: Array<Omit<Question, 'id' | 'usageCount' | 'accuracyPct' | 'updatedAt' | 'updatedBy'>>): Promise<{ imported: number }>;

  // Exams
  saveExamProduct(product: Partial<ExamProduct> & Pick<ExamProduct, 'trackId' | 'type' | 'title' | 'questionCount' | 'durationMinutes' | 'priceDiamonds'>): Promise<ExamProduct>;
  toggleExamPublished(examId: string, published: boolean): Promise<ExamProduct>;
  deleteExamProduct(examId: string): Promise<void>;

  // Essays
  gradeEssay(essayId: string, payload: { score: number; rubricBreakdown: NonNullable<EssaySubmission['rubricBreakdown']>; feedback: string }): Promise<EssaySubmission>;

  // Reports & Support
  updateReportStatus(reportId: string, status: ReportStatus, resolutionNote?: string): Promise<QuestionReport>;
  answerTicket(ticketId: string, reply: string, close?: boolean): Promise<SupportTicket>;
  saveFaq(faq: Partial<FaqItem> & Pick<FaqItem, 'category' | 'question' | 'answer'>): Promise<FaqItem>;
  toggleFaqPublished(faqId: string, published: boolean): Promise<void>;
  saveLegalDoc(doc: LegalDocument): Promise<LegalDocument>;

  // Users
  toggleUserBlock(userId: string, blocked: boolean, reason: string): Promise<AdminUser>;
  toggleUserShadowFlag(userId: string, flagged: boolean): Promise<AdminUser>;
  adjustUserDiamonds(userId: string, delta: number, reason: DiamondTxReason, note: string): Promise<AdminUser>;
  adjustUserXp(userId: string, delta: number, note: string): Promise<AdminUser>;
  grantUserEntitlement(userId: string, label: string, type: 'SUBSCRIPTION' | 'EXAM_VARIANT' | 'BUNDLE'): Promise<AdminUser>;

  // Economy & Shop
  updateShopItem(item: Pick<ShopItemConfig, 'id' | 'priceDiamonds' | 'active'>): Promise<ShopItemConfig>;
  toggleDiamondPack(sku: string, active: boolean): Promise<void>;
  savePromoCode(promo: Omit<PromoCode, 'id' | 'usedCount'>): Promise<PromoCode>;
  togglePromoCode(promoId: string, active: boolean): Promise<void>;
  updateEconomySettings(settings: EconomySettings): Promise<EconomySettings>;

  // Banners & Campaigns
  saveBanner(banner: Partial<MobileBanner> & Pick<MobileBanner, 'title' | 'subtitle' | 'ctaLabel' | 'linkType' | 'deepLink' | 'placement'>): Promise<MobileBanner>;
  toggleBannerEnabled(bannerId: string, enabled: boolean): Promise<void>;
  toggleCampaignEnabled(campaignId: string, enabled: boolean): Promise<void>;
  triggerMockCampaign(campaignId: string): Promise<{ sentTo: number }>;
  sendCustomPush(payload: { title: string; body: string; screen: string; audience: 'ALL' | 'IZI_PLUS' | 'STREAK_RISK' }): Promise<{ sentTo: number }>;

  // Social & Fraud
  toggleSocialPostHidden(postId: string, hidden: boolean): Promise<void>;
  updateFraudSignalStatus(signalId: string, status: FraudSignal['status']): Promise<FraudSignal>;
}
