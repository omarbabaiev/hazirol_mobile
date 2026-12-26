import { createInitialMockState } from '../data/mockSeed';
import { isPlaceholderTitle, SUBJECT_VISUAL_MAP } from '../data/constants';
import type {
  AdminDashboardSnapshot,
  AdminStoreState,
  AuditLogEntry,
  ContentStatus,
  DiamondTxReason,
  EconomySettings,
  ExamProduct,
  FaqItem,
  FraudSignal,
  LeagueTier,
  LegalDocument,
  LessonQuiz,
  MobileBanner,
  PromoCode,
  Question,
  ReportStatus,
  Subject,
  Topic,
  Track,
} from '../types/admin';
import type { AdminApiAdapter } from './apiContract';

const STORAGE_KEY = 'izi_admin_studio_mock_v2';

function loadState(): AdminStoreState {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (raw) {
      const parsed = JSON.parse(raw) as Partial<AdminStoreState>;
      const seed = createInitialMockState();
      return {
        ...seed,
        ...parsed,
        economySettings: { ...seed.economySettings, ...(parsed.economySettings ?? {}) },
      };
    }
  } catch {
    // ignore storage errors
  }
  return createInitialMockState();
}

let state: AdminStoreState = loadState();

function persist(): void {
  try {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
  } catch {
    // ignore quota errors
  }
}

function uid(prefix: string): string {
  return `${prefix}_${Math.random().toString(36).slice(2, 8)}`;
}

function leagueFromXp(xp: number): LeagueTier {
  if (xp >= 2500) return 'IZI';
  if (xp >= 2000) return 'OBSIDIAN';
  if (xp >= 1750) return 'AMETHYST';
  if (xp >= 1500) return 'SAPPHIRE';
  if (xp >= 1250) return 'RUBY';
  if (xp >= 1000) return 'DIAMOND';
  if (xp >= 750) return 'EMERALD';
  if (xp >= 500) return 'GOLD';
  if (xp >= 250) return 'SILVER';
  return 'BRONZE';
}

function logAudit(action: string, entityType: string, entityId: string, summary: string): void {
  const entry: AuditLogEntry = {
    id: uid('aud'),
    actorName: state.actor.name,
    actorRole: state.actor.role,
    action,
    entityType,
    entityId,
    summary,
    ipMasked: '127.0.•••.1 (mock)',
    createdAt: new Date().toISOString(),
  };
  state.auditLogs = [entry, ...state.auditLogs].slice(0, 60);
}

function adjustPublishedCount(subjectId: string, topicId: string, delta: number): void {
  if (delta === 0) return;
  const sub = state.subjects.find((s) => s.id === subjectId);
  if (sub) sub.publishedQuestions = Math.max(0, sub.publishedQuestions + delta);
  const topic = state.topics.find((t) => t.id === topicId);
  if (topic) topic.publishedQuestions = Math.max(0, topic.publishedQuestions + delta);
}

const clone = <T,>(v: T): T => JSON.parse(JSON.stringify(v)) as T;

export const mockAdminApi: AdminApiAdapter = {
  mode: 'mock',

  async getState() {
    return clone(state);
  },

  async resetMockData() {
    state = createInitialMockState();
    persist();
    return clone(state);
  },

  async getDashboard(): Promise<AdminDashboardSnapshot> {
    const publishedQuestions = state.subjects.reduce((acc, s) => acc + s.publishedQuestions, 0);
    const targetDimQuestions = state.subjects.reduce((acc, s) => acc + s.targetDimQuestions, 0) || 439;
    const pendingEssays = state.essays.filter((e) => e.status === 'PENDING_REVIEW' || e.status === 'IN_REVIEW').length;
    const openReports = state.reports.filter((r) => r.status === 'OPEN' || r.status === 'IN_PROGRESS').length;
    const openTickets = state.tickets.filter((t) => t.status === 'OPEN').length;
    const earned = state.transactions.filter((t) => t.delta > 0).reduce((a, b) => a + b.delta, 0);
    const spent = state.transactions.filter((t) => t.delta < 0).reduce((a, b) => a + Math.abs(b.delta), 0);
    const activePlusInSample = state.users.filter((u) => u.subscription !== 'FREE' && u.status === 'ACTIVE').length;
    const negativeBalances = state.users.filter((u) => u.diamonds < 0).reduce((a, b) => a + b.diamonds, 0);

    return {
      activeLearnersToday: 1284,
      activeLearnersDeltaPct: 14.6,
      publishedQuestions,
      targetDimQuestions,
      pendingEssays,
      openReports,
      openTickets,
      diamondsCirculatedToday: earned + 3420,
      diamondsSpentToday: spent + 2690,
      iziPlusSubscribers: 416 + activePlusInSample,
      iziPlusSubscribersTotalSeed: 416,
      ledgerDiscrepancy: negativeBalances,
      dailyActivitySeries: [
        { day: 'B.e', lessons: 820, exams: 112, activeUsers: 940 },
        { day: 'Ç.a', lessons: 910, exams: 138, activeUsers: 1020 },
        { day: 'Çər', lessons: 1040, exams: 164, activeUsers: 1150 },
        { day: 'C.a', lessons: 980, exams: 149, activeUsers: 1090 },
        { day: 'Cüm', lessons: 1180, exams: 205, activeUsers: 1260 },
        { day: 'Şən', lessons: 1320, exams: 268, activeUsers: 1410 },
        { day: 'Baz', lessons: 1490, exams: 314, activeUsers: 1580 },
      ],
      economyFlowSeries: [
        { name: 'IAP', earned: 6450, spent: 0 },
        { name: 'Sandıqlar', earned: 2820, spent: 0 },
        { name: 'Reklam', earned: 1140, spent: 0 },
        { name: 'Sınaqlar', earned: 0, spent: 5180 },
        { name: 'Mağaza', earned: 0, spent: 2490 },
        { name: 'Enerji', earned: 0, spent: 1180 },
      ],
      dimReadiness: state.subjects.map((sub) => {
        const vis = SUBJECT_VISUAL_MAP[sub.accentKey];
        const firstTarget = sub.id === 'sub_logic' ? 105 : sub.id === 'sub_inf' ? 75 : sub.id === 'sub_eng' ? 69 : Math.max(10, Math.round(sub.targetDimQuestions * 0.5));
        return {
          subject: sub.name,
          accent: vis?.color ?? '#FF8D22',
          current: sub.publishedQuestions,
          targetFirstRelease: firstTarget,
          targetFull3Variants: sub.targetDimQuestions,
        };
      }),
      recentAudit: clone(state.auditLogs.slice(0, 6)),
    };
  },

  async createTrack(input): Promise<Track> {
    if (isPlaceholderTitle(input.name)) {
      throw new Error('Publish validasiyası: placeholder istiqamət adı istifadə edilə bilməz.');
    }
    const cleanCode = input.code.trim().toUpperCase().replace(/[^A-Z0-9_]/g, '_') || `TRACK_${Date.now()}`;
    const track: Track = {
      ...input,
      id: uid('track'),
      code: cleanCode,
      name: input.name.trim(),
      subtitle: input.subtitle.trim(),
      comingSoon: !input.published,
      subjectsCount: 0,
      learnersCount: 0,
    };
    state.tracks.push(track);
    logAudit('TRACK_CREATED', 'Track', track.id, `Yeni istiqamət yaradıldı: ${track.name}`);
    persist();
    return clone(track);
  },

  async updateTrack(trackId: string, patch): Promise<Track> {
    if (isPlaceholderTitle(patch.name)) {
      throw new Error('Publish validasiyası: placeholder istiqamət adı istifadə edilə bilməz.');
    }
    const track = state.tracks.find((t) => t.id === trackId);
    if (!track) throw new Error('İstiqamət tapılmadı');
    track.name = patch.name.trim();
    track.subtitle = patch.subtitle.trim();
    track.code = patch.code.trim().toUpperCase().replace(/[^A-Z0-9_]/g, '_') || track.code;
    track.accentKey = patch.accentKey;
    track.iconKey = patch.iconKey;
    logAudit('TRACK_UPDATED', 'Track', track.id, `İstiqamət yeniləndi: ${track.name}`);
    persist();
    return clone(track);
  },

  async deleteTrack(trackId: string): Promise<void> {
    const idx = state.tracks.findIndex((t) => t.id === trackId);
    if (idx === -1) return;
    const removed = state.tracks[idx];
    const subjectIds = new Set(state.subjects.filter((s) => s.trackId === trackId).map((s) => s.id));
    state.subjects = state.subjects.filter((s) => s.trackId !== trackId);
    state.topics = state.topics.filter((t) => !subjectIds.has(t.subjectId));
    state.questions = state.questions.filter((q) => q.trackId !== trackId && !subjectIds.has(q.subjectId));
    state.tracks.splice(idx, 1);
    logAudit('TRACK_DELETED', 'Track', removed.id, `İstiqamət silindi: ${removed.name}`);
    persist();
  },

  async toggleTrackPublished(trackId: string, published: boolean): Promise<Track> {
    const track = state.tracks.find((t) => t.id === trackId);
    if (!track) throw new Error('İstiqamət tapılmadı');
    track.published = published;
    track.comingSoon = !published;
    logAudit(published ? 'TRACK_PUBLISHED' : 'TRACK_UNPUBLISHED', 'Track', track.id, `${track.name} istiqaməti ${published ? 'aktiv edildi' : 'tezliklə rejiminə keçirildi'}`);
    persist();
    return clone(track);
  },

  async createSubject(input): Promise<Subject> {
    if (isPlaceholderTitle(input.name)) {
      throw new Error('Publish validasiyası: placeholder fənn adı istifadə edilə bilməz.');
    }
    const cleanCode = input.code.trim().toUpperCase().replace(/[^A-Z0-9_]/g, '_') || `SUB_${Date.now()}`;
    const subject: Subject = {
      ...input,
      id: uid('sub'),
      code: cleanCode,
      name: input.name.trim(),
      description: input.description.trim(),
      topicsCount: 0,
      publishedQuestions: 0,
      targetDimQuestions: Math.max(10, Math.round(input.targetDimQuestions || 100)),
    };
    state.subjects.push(subject);
    const track = state.tracks.find((t) => t.id === input.trackId);
    if (track) track.subjectsCount = state.subjects.filter((s) => s.trackId === track.id).length;
    logAudit('SUBJECT_CREATED', 'Subject', subject.id, `Yeni fənn yaradıldı: ${subject.name}`);
    persist();
    return clone(subject);
  },

  async updateSubject(subjectId: string, patch): Promise<Subject> {
    if (isPlaceholderTitle(patch.name)) {
      throw new Error('Publish validasiyası: placeholder fənn adı istifadə edilə bilməz.');
    }
    const sub = state.subjects.find((s) => s.id === subjectId);
    if (!sub) throw new Error('Fənn tapılmadı');
    sub.name = patch.name.trim();
    sub.code = patch.code.trim().toUpperCase().replace(/[^A-Z0-9_]/g, '_') || sub.code;
    sub.description = patch.description.trim();
    sub.accentKey = patch.accentKey;
    sub.iconKey = patch.iconKey;
    sub.targetDimQuestions = Math.max(10, Math.round(patch.targetDimQuestions || sub.targetDimQuestions));
    logAudit('SUBJECT_UPDATED', 'Subject', sub.id, `Fənn yeniləndi: ${sub.name}`);
    persist();
    return clone(sub);
  },

  async deleteSubject(subjectId: string): Promise<void> {
    const idx = state.subjects.findIndex((s) => s.id === subjectId);
    if (idx === -1) return;
    const removed = state.subjects[idx];
    const topicIds = new Set(state.topics.filter((t) => t.subjectId === subjectId).map((t) => t.id));
    state.topics = state.topics.filter((t) => t.subjectId !== subjectId);
    state.questions = state.questions.filter((q) => q.subjectId !== subjectId && !topicIds.has(q.topicId));
    state.subjects.splice(idx, 1);
    const track = state.tracks.find((t) => t.id === removed.trackId);
    if (track) track.subjectsCount = state.subjects.filter((s) => s.trackId === track.id).length;
    logAudit('SUBJECT_DELETED', 'Subject', removed.id, `Fənn silindi: ${removed.name}`);
    persist();
  },

  async toggleSubjectPublished(subjectId: string, published: boolean): Promise<void> {
    const sub = state.subjects.find((s) => s.id === subjectId);
    if (!sub) throw new Error('Fənn tapılmadı');
    sub.published = published;
    logAudit('SUBJECT_UPDATED', 'Subject', sub.id, `${sub.name} statusu: ${published ? 'Dərc olunub' : 'Qaralama'}`);
    persist();
  },

  async createTopic(input) {
    if (isPlaceholderTitle(input.title)) {
      throw new Error('Publish validasiyası: placeholder mövzu adı ("test", "demo" və s.) istifadə edilə bilməz.');
    }
    const topic: Topic = {
      ...input,
      id: uid('topic'),
      quizzes: [],
      mockVariantsCount: 0,
      publishedQuestions: 0,
    };
    state.topics.push(topic);
    const sub = state.subjects.find((s) => s.id === input.subjectId);
    if (sub) sub.topicsCount = state.topics.filter((t) => t.subjectId === sub.id).length;
    logAudit('TOPIC_CREATED', 'Topic', topic.id, `Yeni mövzu yaradıldı: ${topic.title}`);
    persist();
    return clone(topic);
  },

  async updateTopic(topicId, patch) {
    if (isPlaceholderTitle(patch.title)) {
      throw new Error('Publish validasiyası: placeholder mövzu adı ("test", "demo" və s.) istifadə edilə bilməz.');
    }
    const topic = state.topics.find((t) => t.id === topicId);
    if (!topic) throw new Error('Mövzu tapılmadı');
    topic.title = patch.title.trim();
    topic.subtitle = patch.subtitle.trim();
    topic.hasTopicChest = patch.hasTopicChest;
    logAudit('TOPIC_UPDATED', 'Topic', topic.id, `Mövzu yeniləndi: ${topic.title}`);
    persist();
    return clone(topic);
  },

  async deleteTopic(topicId: string): Promise<void> {
    const idx = state.topics.findIndex((t) => t.id === topicId);
    if (idx === -1) return;
    const removed = state.topics[idx];
    state.topics.splice(idx, 1);
    const remaining = state.topics
      .filter((t) => t.subjectId === removed.subjectId)
      .sort((a, b) => a.ordinal - b.ordinal);
    remaining.forEach((t, i) => {
      t.ordinal = i + 1;
    });
    const removedPub = state.questions.filter((q) => q.topicId === topicId && q.status === 'PUBLISHED').length;
    state.questions = state.questions.filter((q) => q.topicId !== topicId);
    const sub = state.subjects.find((s) => s.id === removed.subjectId);
    if (sub) {
      sub.topicsCount = remaining.length;
      sub.publishedQuestions = Math.max(0, sub.publishedQuestions - removedPub);
    }
    logAudit('TOPIC_DELETED', 'Topic', removed.id, `Mövzu silindi: ${removed.title}`);
    persist();
  },

  async moveTopic(topicId: string, direction: 'up' | 'down'): Promise<void> {
    const target = state.topics.find((t) => t.id === topicId);
    if (!target) return;
    const siblings = state.topics
      .filter((t) => t.subjectId === target.subjectId)
      .sort((a, b) => a.ordinal - b.ordinal);
    const idx = siblings.findIndex((t) => t.id === topicId);
    const swapIdx = direction === 'up' ? idx - 1 : idx + 1;
    if (swapIdx < 0 || swapIdx >= siblings.length) return;
    const temp = siblings[idx];
    siblings[idx] = siblings[swapIdx];
    siblings[swapIdx] = temp;
    siblings.forEach((t, i) => {
      t.ordinal = i + 1;
    });
    logAudit('TOPIC_REORDERED', 'Topic', target.id, `${target.title} sırası yeniləndi (#${swapIdx + 1})`);
    persist();
  },

  async toggleTopicPublished(topicId: string, published: boolean) {
    const topic = state.topics.find((t) => t.id === topicId);
    if (!topic) throw new Error('Mövzu tapılmadı');
    if (published && isPlaceholderTitle(topic.title)) {
      throw new Error('Mövzu başlığı publish validasiyasından keçmədi.');
    }
    topic.published = published;
    logAudit('TOPIC_PUBLISH_TOGGLED', 'Topic', topic.id, `${topic.title} → ${published ? 'Dərc edildi' : 'Gizlədildi'}`);
    persist();
    return clone(topic);
  },

  async createQuiz(topicId: string, input) {
    if (isPlaceholderTitle(input.title)) {
      throw new Error('Dərs başlığı placeholder ola bilməz.');
    }
    const topic = state.topics.find((t) => t.id === topicId);
    if (!topic) throw new Error('Mövzu tapılmadı');
    const quiz: LessonQuiz = {
      ...input,
      id: uid('quiz'),
      topicId,
      averageScorePct: 0,
    };
    topic.quizzes.push(quiz);
    logAudit('QUIZ_CREATED', 'LessonQuiz', quiz.id, `${topic.title} mövzusuna yeni dərs əlavə edildi: ${quiz.title}`);
    persist();
    return clone(quiz);
  },

  async updateQuiz(topicId, quizId, patch) {
    if (isPlaceholderTitle(patch.title)) {
      throw new Error('Dərs başlığı placeholder ola bilməz.');
    }
    const topic = state.topics.find((t) => t.id === topicId);
    const quiz = topic?.quizzes.find((q) => q.id === quizId);
    if (!quiz) throw new Error('Dərs tapılmadı');
    quiz.title = patch.title.trim();
    quiz.estimatedMinutes = Math.max(1, Math.min(60, Math.round(patch.estimatedMinutes)));
    quiz.questionCount = Math.max(1, Math.min(50, Math.round(patch.questionCount)));
    quiz.passThresholdPct = Math.max(10, Math.min(100, Math.round(patch.passThresholdPct)));
    logAudit('QUIZ_UPDATED', 'LessonQuiz', quiz.id, `Dərs yeniləndi: ${quiz.title}`);
    persist();
    return clone(quiz);
  },

  async deleteQuiz(topicId: string, quizId: string): Promise<void> {
    const topic = state.topics.find((t) => t.id === topicId);
    if (!topic) return;
    const removed = topic.quizzes.find((q) => q.id === quizId);
    if (!removed) return;
    topic.quizzes = topic.quizzes.filter((q) => q.id !== quizId);
    topic.quizzes.forEach((q, i) => {
      q.ordinal = i + 1;
    });
    logAudit('QUIZ_DELETED', 'LessonQuiz', removed.id, `Dərs silindi: ${removed.title}`);
    persist();
  },

  async toggleQuizPublished(topicId: string, quizId: string, published: boolean) {
    const topic = state.topics.find((t) => t.id === topicId);
    const quiz = topic?.quizzes.find((q) => q.id === quizId);
    if (!quiz) throw new Error('Dərs tapılmadı');
    quiz.published = published;
    logAudit('QUIZ_PUBLISH_TOGGLED', 'LessonQuiz', quiz.id, `${quiz.title} → ${published ? 'Dərc edildi' : 'Qaralama'}`);
    persist();
  },

  async saveQuestion(input) {
    if (input.id) {
      const idx = state.questions.findIndex((q) => q.id === input.id);
      if (idx === -1) throw new Error('Sual tapılmadı');
      const prev = state.questions[idx];
      const updated: Question = {
        ...prev,
        ...input,
        updatedAt: new Date().toISOString(),
        updatedBy: state.actor.name,
      };
      state.questions[idx] = updated;
      if (prev.status === 'PUBLISHED') adjustPublishedCount(prev.subjectId, prev.topicId, -1);
      if (updated.status === 'PUBLISHED') adjustPublishedCount(updated.subjectId, updated.topicId, 1);
      logAudit('QUESTION_UPDATED', 'Question', updated.id, `${updated.id} sualı yeniləndi (${updated.status})`);
      persist();
      return clone(updated);
    }
    const nextNum = state.questions.length + 1;
    const created: Question = {
      id: `Q-MAG-${String(nextNum).padStart(3, '0')}`,
      trackId: input.trackId,
      subjectId: input.subjectId,
      topicId: input.topicId,
      quizId: input.quizId,
      type: input.type,
      difficulty: input.difficulty,
      status: input.status ?? 'DRAFT',
      prompt: input.prompt,
      options: input.options ?? [],
      correctOptionId: input.correctOptionId,
      correctOpenAnswer: input.correctOpenAnswer,
      hint: input.hint,
      explanation: input.explanation,
      audioUrl: input.audioUrl,
      imageUrl: input.imageUrl,
      minWords: input.minWords,
      maxWords: input.maxWords,
      rubricMaxScore: input.rubricMaxScore,
      isExamBankOnly: input.isExamBankOnly ?? input.poolTag !== 'PRACTICE',
      poolTag: input.poolTag,
      usageCount: 0,
      accuracyPct: 0,
      updatedAt: new Date().toISOString(),
      updatedBy: state.actor.name,
    };
    state.questions.unshift(created);
    if (created.status === 'PUBLISHED') {
      adjustPublishedCount(created.subjectId, created.topicId, 1);
    }
    logAudit('QUESTION_CREATED', 'Question', created.id, `Yeni ${created.type} sualı əlavə edildi (${created.poolTag})`);
    persist();
    return clone(created);
  },

  async updateQuestionStatus(questionId: string, status: ContentStatus) {
    const q = state.questions.find((item) => item.id === questionId);
    if (!q) throw new Error('Sual tapılmadı');
    const wasPublished = q.status === 'PUBLISHED';
    const willBePublished = status === 'PUBLISHED';
    q.status = status;
    q.updatedAt = new Date().toISOString();
    q.updatedBy = state.actor.name;
    if (!wasPublished && willBePublished) adjustPublishedCount(q.subjectId, q.topicId, 1);
    if (wasPublished && !willBePublished) adjustPublishedCount(q.subjectId, q.topicId, -1);
    logAudit('QUESTION_STATUS', 'Question', q.id, `${q.id} statusu dəyişdirildi → ${status}`);
    persist();
    return clone(q);
  },

  async deleteQuestion(questionId: string) {
    const idx = state.questions.findIndex((q) => q.id === questionId);
    if (idx === -1) return;
    const removed = state.questions[idx];
    state.questions.splice(idx, 1);
    if (removed.status === 'PUBLISHED') {
      adjustPublishedCount(removed.subjectId, removed.topicId, -1);
    }
    logAudit('QUESTION_DELETED', 'Question', questionId, `${questionId} sualı silindi`);
    persist();
  },

  async bulkImportQuestions(items) {
    const imported = items.length;
    items.forEach((item, i) => {
      state.questions.unshift({
        ...item,
        id: `Q-IMP-${Date.now().toString().slice(-4)}-${i + 1}`,
        usageCount: 0,
        accuracyPct: 0,
        updatedAt: new Date().toISOString(),
        updatedBy: state.actor.name,
      });
      if (item.status === 'PUBLISHED') adjustPublishedCount(item.subjectId, item.topicId, 1);
    });
    logAudit('QUESTIONS_BULK_IMPORT', 'Question', 'batch', `${imported} sual sandboxed CSV/JSON import ilə əlavə edildi`);
    persist();
    return { imported };
  },

  async saveExamProduct(input) {
    if (input.id) {
      const idx = state.examProducts.findIndex((e) => e.id === input.id);
      if (idx === -1) throw new Error('Sınaq tapılmadı');
      state.examProducts[idx] = { ...state.examProducts[idx], ...input };
      logAudit('EXAM_UPDATED', 'ExamProduct', input.id, `${state.examProducts[idx].title} yeniləndi`);
      persist();
      return clone(state.examProducts[idx]);
    }
    const created: ExamProduct = {
      id: uid('exam'),
      trackId: input.trackId,
      type: input.type,
      title: input.title,
      subtitle: input.subtitle ?? '',
      topicId: input.topicId,
      variantLabel: input.variantLabel,
      questionCount: input.questionCount,
      durationMinutes: input.durationMinutes,
      priceDiamonds: input.priceDiamonds,
      originalPriceDiamonds: input.originalPriceDiamonds,
      includesEssay: input.includesEssay ?? false,
      freeOnce: input.freeOnce ?? false,
      published: false,
      readyQuestions: input.readyQuestions ?? 0,
      requiredQuestions: input.requiredQuestions ?? input.questionCount,
      attemptsCount: 0,
      avgScorePct: 0,
      sections: input.sections,
    };
    state.examProducts.unshift(created);
    logAudit('EXAM_CREATED', 'ExamProduct', created.id, `Yeni sınaq məhsulu: ${created.title}`);
    persist();
    return clone(created);
  },

  async toggleExamPublished(examId: string, published: boolean) {
    const exam = state.examProducts.find((e) => e.id === examId);
    if (!exam) throw new Error('Sınaq tapılmadı');
    if (published && exam.readyQuestions < exam.requiredQuestions) {
      throw new Error(`Satışdan əvvəl bütün suallar hazır olmalıdır (${exam.readyQuestions}/${exam.requiredQuestions}).`);
    }
    exam.published = published;
    logAudit(published ? 'EXAM_PUBLISHED' : 'EXAM_UNPUBLISHED', 'ExamProduct', exam.id, `${exam.title} → ${published ? 'Satışa açıldı' : 'Dayandırıldı'}`);
    persist();
    return clone(exam);
  },

  async deleteExamProduct(examId: string): Promise<void> {
    const idx = state.examProducts.findIndex((e) => e.id === examId);
    if (idx === -1) return;
    const removed = state.examProducts[idx];
    state.examProducts.splice(idx, 1);
    logAudit('EXAM_DELETED', 'ExamProduct', removed.id, `Sınaq məhsulu silindi: ${removed.title}`);
    persist();
  },

  async gradeEssay(essayId: string, payload) {
    const essay = state.essays.find((e) => e.id === essayId);
    if (!essay) throw new Error('Esse tapılmadı');
    essay.score = Math.min(5, Math.max(0, Number(payload.score.toFixed(1))));
    essay.rubricBreakdown = payload.rubricBreakdown;
    essay.feedback = payload.feedback;
    essay.status = 'GRADED';
    essay.reviewerName = state.actor.name;
    essay.reviewedAt = new Date().toISOString();
    logAudit('ESSAY_GRADED', 'EssaySubmission', essay.id, `${essay.userCode} essesi ${essay.score}/5 bal ilə qiymətləndirildi (ESSAY_REVIEWED push)`);
    persist();
    return clone(essay);
  },

  async updateReportStatus(reportId: string, status: ReportStatus, resolutionNote?: string) {
    const rep = state.reports.find((r) => r.id === reportId);
    if (!rep) throw new Error('Şikayət tapılmadı');
    rep.status = status;
    rep.resolvedBy = state.actor.name;
    if (resolutionNote) rep.resolutionNote = resolutionNote;
    logAudit('REPORT_UPDATED', 'QuestionReport', rep.id, `${rep.questionId} şikayəti → ${status}`);
    persist();
    return clone(rep);
  },

  async answerTicket(ticketId: string, reply: string, close?: boolean) {
    const tik = state.tickets.find((t) => t.id === ticketId);
    if (!tik) throw new Error('Müraciət tapılmadı');
    tik.adminReply = reply;
    tik.status = close ? 'CLOSED' : 'ANSWERED';
    tik.updatedAt = new Date().toISOString();
    logAudit('TICKET_ANSWERED', 'SupportTicket', tik.id, `${tik.userDisplayName} müraciəti cavablandırıldı`);
    persist();
    return clone(tik);
  },

  async saveFaq(input) {
    if (input.id) {
      const idx = state.faqs.findIndex((f) => f.id === input.id);
      if (idx !== -1) {
        state.faqs[idx] = { ...state.faqs[idx], ...input };
        persist();
        return clone(state.faqs[idx]);
      }
    }
    const created: FaqItem = {
      id: uid('faq'),
      category: input.category,
      question: input.question,
      answer: input.answer,
      ordinal: state.faqs.length + 1,
      published: input.published ?? true,
    };
    state.faqs.push(created);
    logAudit('FAQ_SAVED', 'FaqItem', created.id, `FAQ əlavə edildi: ${created.question}`);
    persist();
    return clone(created);
  },

  async toggleFaqPublished(faqId: string, published: boolean) {
    const f = state.faqs.find((x) => x.id === faqId);
    if (!f) return;
    f.published = published;
    persist();
  },

  async saveLegalDoc(doc: LegalDocument) {
    const idx = state.legalDocs.findIndex((d) => d.type === doc.type);
    const updated = { ...doc, updatedAt: new Date().toISOString() };
    if (idx >= 0) state.legalDocs[idx] = updated;
    else state.legalDocs.push(updated);
    logAudit('LEGAL_UPDATED', 'LegalDocument', doc.type, `${doc.title} (${doc.version}) yeniləndi`);
    persist();
    return clone(updated);
  },

  async toggleUserBlock(userId: string, blocked: boolean, reason: string) {
    const user = state.users.find((u) => u.id === userId);
    if (!user) throw new Error('İstifadəçi tapılmadı');
    user.status = blocked ? 'BLOCKED' : 'ACTIVE';
    if (blocked) user.devicesCount = 0;
    logAudit(blocked ? 'USER_BLOCKED' : 'USER_UNBLOCKED', 'User', user.id, `${user.displayName} ${blocked ? `bloklandı (${reason})` : 'blokdan çıxarıldı'}`);
    persist();
    return clone(user);
  },

  async toggleUserShadowFlag(userId: string, flagged: boolean) {
    const user = state.users.find((u) => u.id === userId);
    if (!user) throw new Error('İstifadəçi tapılmadı');
    user.shadowFlagged = flagged;
    logAudit('USER_SHADOW_FLAG', 'User', user.id, `${user.displayName} shadow-flag: ${flagged ? 'aktiv' : 'təmiz'}`);
    persist();
    return clone(user);
  },

  async adjustUserDiamonds(userId: string, delta: number, reason: DiamondTxReason, note: string) {
    if (!Number.isFinite(delta) || delta === 0) {
      throw new Error('Almaz dəyişikliyi 0 ola bilməz.');
    }
    const user = state.users.find((u) => u.id === userId);
    if (!user) throw new Error('İstifadəçi tapılmadı');
    if (user.diamonds + delta < 0) {
      throw new Error('Double-entry qaydası: balans mənfiyə düşə bilməz (CHECK balance >= 0).');
    }
    user.diamonds += delta;
    state.transactions.unshift({
      id: uid('tx'),
      userId: user.id,
      userDisplayName: user.displayName,
      delta,
      balanceAfter: user.diamonds,
      reason,
      refLabel: note || 'Admin əməliyyatı',
      idempotencyKey: `idem_${Math.random().toString(36).slice(2, 10)}`,
      provider: 'ADMIN',
      createdAt: new Date().toISOString(),
    });
    logAudit('LEDGER_ADJUST', 'DiamondWallet', user.id, `${user.displayName}: ${delta > 0 ? `+${delta}` : delta} almaz (${note})`);
    persist();
    return clone(user);
  },

  async adjustUserXp(userId: string, delta: number, note: string) {
    if (!Number.isFinite(delta) || delta === 0) {
      throw new Error('XP dəyişikliyi 0 ola bilməz.');
    }
    const user = state.users.find((u) => u.id === userId);
    if (!user) throw new Error('İstifadəçi tapılmadı');
    user.xp = Math.max(0, user.xp + delta);
    user.weeklyXp = Math.max(0, user.weeklyXp + delta);
    user.leagueTier = leagueFromXp(user.xp);
    user.xpHistory.unshift({
      date: 'Bu gün',
      delta,
      source: `Admin: ${note || 'Düzəliş'}`,
    });
    logAudit('XP_ADJUST', 'UserProgress', user.id, `${user.displayName}: ${delta > 0 ? `+${delta}` : delta} XP (${note})`);
    persist();
    return clone(user);
  },

  async grantUserEntitlement(userId: string, label: string, type) {
    const user = state.users.find((u) => u.id === userId);
    if (!user) throw new Error('İstifadəçi tapılmadı');
    user.entitlements.unshift({
      id: uid('ent'),
      label,
      type,
      grantedAt: new Date().toISOString().slice(0, 10),
      source: 'ADMIN_GRANT',
    });
    if (type === 'SUBSCRIPTION') user.subscription = 'IZI_PLUS_MONTHLY';
    if (type === 'EXAM_VARIANT' || type === 'BUNDLE') user.ownedExamVariants += 1;
    logAudit('ENTITLEMENT_GRANTED', 'Entitlement', user.id, `${user.displayName} üçün imtiyaz verildi: ${label}`);
    persist();
    return clone(user);
  },

  async updateShopItem(input) {
    const item = state.shopItems.find((s) => s.id === input.id);
    if (!item) throw new Error('Mağaza əşyası tapılmadı');
    if (input.active && input.priceDiamonds < 1) {
      throw new Error('Aktiv mağaza əşyası üçün almaz qiyməti ən azı 1 olmalıdır.');
    }
    item.priceDiamonds = input.priceDiamonds;
    item.active = input.active;
    if (input.active && item.comingSoon) item.comingSoon = false;
    logAudit('SHOP_ITEM_UPDATED', 'ShopItem', item.id, `${item.name} → ${item.priceDiamonds} almaz (${item.active ? 'aktiv' : 'deaktiv'})`);
    persist();
    return clone(item);
  },

  async toggleDiamondPack(sku: string, active: boolean) {
    const p = state.diamondPacks.find((x) => x.sku === sku);
    if (!p) return;
    p.active = active;
    logAudit('PACK_UPDATED', 'DiamondPack', sku, `${p.name} (${sku}) → ${active ? 'aktiv' : 'deaktiv'}`);
    persist();
  },

  async savePromoCode(input) {
    const code = input.code.trim().toUpperCase();
    if (state.promoCodes.some((p) => p.code === code)) {
      throw new Error('Bu promo kod artıq mövcuddur.');
    }
    const created: PromoCode = { ...input, code, id: uid('pr'), usedCount: 0 };
    state.promoCodes.unshift(created);
    logAudit('PROMO_CREATED', 'PromoCode', created.id, `Yeni promo kod: ${code}`);
    persist();
    return clone(created);
  },

  async togglePromoCode(promoId: string, active: boolean) {
    const p = state.promoCodes.find((x) => x.id === promoId);
    if (!p) return;
    p.active = active;
    persist();
  },

  async updateEconomySettings(settings: EconomySettings) {
    state.economySettings = clone(settings);
    logAudit('ECONOMY_SETTINGS_UPDATED', 'EconomySettings', 'global', `İqtisadiyyat parametrləri yeniləndi (Fərdi məşq: ${settings.customPracticePriceAB} almaz)`);
    persist();
    return clone(state.economySettings);
  },

  async saveBanner(input) {
    if (input.linkType === 'EXTERNAL' && !/^https:\/\/.+/i.test(input.deepLink.trim())) {
      throw new Error('Xarici banner URL-i yalnız təhlükəsiz https:// formatında olmalıdır.');
    }
    if (input.id) {
      const idx = state.banners.findIndex((b) => b.id === input.id);
      if (idx !== -1) {
        state.banners[idx] = { ...state.banners[idx], ...input };
        logAudit('BANNER_UPDATED', 'MobileBanner', input.id, `Banner yeniləndi: ${state.banners[idx].title}`);
        persist();
        return clone(state.banners[idx]);
      }
    }
    const created: MobileBanner = {
      id: uid('ban'),
      title: input.title,
      subtitle: input.subtitle,
      ctaLabel: input.ctaLabel,
      linkType: input.linkType,
      deepLink: input.deepLink,
      accentColor: input.accentColor ?? '#FF8D22',
      placement: input.placement,
      enabled: input.enabled ?? true,
      priority: state.banners.length + 1,
      clicks: 0,
      impressions: 0,
    };
    state.banners.unshift(created);
    logAudit('BANNER_CREATED', 'MobileBanner', created.id, `Yeni banner yaradıldı: ${created.title}`);
    persist();
    return clone(created);
  },

  async toggleBannerEnabled(bannerId: string, enabled: boolean) {
    const b = state.banners.find((x) => x.id === bannerId);
    if (!b) return;
    b.enabled = enabled;
    persist();
  },

  async toggleCampaignEnabled(campaignId: string, enabled: boolean) {
    const c = state.campaigns.find((x) => x.id === campaignId);
    if (!c) return;
    c.enabled = enabled;
    persist();
  },

  async triggerMockCampaign(campaignId: string) {
    const c = state.campaigns.find((x) => x.id === campaignId);
    if (!c) throw new Error('Kampaniya tapılmadı');
    const sentTo = Math.floor(240 + Math.random() * 680);
    c.lastRunAt = new Date().toISOString();
    c.sentCount += sentTo;
    logAudit('CAMPAIGN_RUN_MOCK', 'PushCampaign', c.id, `${c.name} (mock sınaq göndərişi: ${sentTo} cihaz)`);
    persist();
    return { sentTo };
  },

  async sendCustomPush(payload) {
    const sentTo = payload.audience === 'ALL' ? 4820 : payload.audience === 'IZI_PLUS' ? 418 : 1120;
    logAudit('CUSTOM_PUSH_MOCK', 'Notification', payload.audience, `Xüsusi push: "${payload.title}" → ${sentTo} cihaz`);
    persist();
    return { sentTo };
  },

  async toggleSocialPostHidden(postId: string, hidden: boolean) {
    const p = state.socialPosts.find((x) => x.id === postId);
    if (!p) return;
    p.hidden = hidden;
    logAudit('SOCIAL_MODERATION', 'FeedPost', postId, `Lent postu ${hidden ? 'gizlədildi' : 'bərpa edildi'}`);
    persist();
  },

  async updateFraudSignalStatus(signalId: string, status: FraudSignal['status']) {
    const s = state.fraudSignals.find((x) => x.id === signalId);
    if (!s) throw new Error('Siqnal tapılmadı');
    s.status = status;
    logAudit('FRAUD_SIGNAL_UPDATED', 'FraudSignal', signalId, `${s.userDisplayName} siqnalı → ${status}`);
    persist();
    return clone(s);
  },
};
