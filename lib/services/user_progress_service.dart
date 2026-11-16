import 'package:get/get.dart';
import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/utils/quiz_stars.dart';
import 'package:hazirol_mobile/data/models/catalog_models.dart';
import 'package:hazirol_mobile/data/models/exam_models.dart';
import 'package:hazirol_mobile/data/models/gamification_models.dart';
import 'package:hazirol_mobile/data/models/home_models.dart';
import 'package:hazirol_mobile/data/models/json_read.dart';
import 'package:hazirol_mobile/data/models/profile_models.dart';
import 'package:hazirol_mobile/data/models/progress_api_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/data/models/user_progress_models.dart';
import 'package:hazirol_mobile/data/repositories/exam_repository.dart';
import 'package:hazirol_mobile/data/repositories/gamification_repository.dart';
import 'package:hazirol_mobile/data/repositories/progress_repository.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/storage_service.dart';

/// XP / streak / progress, all computed by the backend
/// (`/gamification/*`, `/progress/*`, `/exam/attempts/history`).
///
/// [progress] is a cached, UI-friendly projection of those responses.
class UserProgressService extends GetxService {
  static const _stageSize = 25;

  /// Daily check-in XP shown before the backend responds.
  static const streakRewardXp = 5;

  final StorageService _storage;
  final AuthService _auth;
  final GamificationRepository _gamification;
  final ProgressRepository _progressRepo;
  final ExamRepository _exam;

  final progress = UserProgressState.initial().obs;
  final profile = Rxn<GamificationProfile>();
  final overview = const ProgressOverview().obs;
  final weekStats = const ProgressStatistics().obs;
  final history = <AttemptSummary>[].obs;
  final _topicProgress = <String, TopicProgressApi>{};

  UserProgressService(
    this._storage,
    this._auth,
    this._gamification,
    this._progressRepo,
    this._exam,
  );

  bool get _canUseRemote => _auth.hasAccount;

  int get totalTopics => overview.value.totalTopics;

  int get energyPoints => progress.value.energyPoints;

  int get streakDays => progress.value.streakDays;

  String get rankLabel => profile.value?.rankLabel ?? '';

  /// 1–3 for metal divisions; 0 when unset / diamond.
  int get rankDivision => profile.value?.rankDivision ?? 0;

  int get questionsToday => progress.value.questionsToday;

  int get testsCompletedToday => progress.value.testsCompletedToday;

  /// Best stars earned for a quiz (0 if never finished).
  int bestStarsFor(String quizId) => progress.value.quizBestStars[quizId] ?? 0;

  /// Best score percent for a quiz (0 if never finished).
  int bestScoreFor(String quizId) => progress.value.quizBestScores[quizId] ?? 0;

  QuizLastAttempt? lastAttemptFor(String quizId) =>
      progress.value.quizLastAttempts[quizId];

  TopicProgressApi? topicProgressFor(String topicId) => _topicProgress[topicId];

  DashboardStatsModel get dashboardStats {
    final state = progress.value;
    return DashboardStatsModel(
      overallPreparationPercent: state.overallPreparationPercent(totalTopics),
      averageScore: state.averageScore,
      completedTopics: state.completedTopicsCount(totalTopics),
      openTopics: state.openTopicsCount(totalTopics),
      questionsUntilNextStage: state.questionsUntilNextStage(_stageSize),
      isActiveToday: state.isActiveToday,
    );
  }

  ProfileStatsModel get profileStats {
    final state = progress.value;
    return ProfileStatsModel(
      overallPreparationPercent: state.overallPreparationPercent(totalTopics),
      averageScore: state.averageScore,
      completedTopics: state.completedTopicsCount(totalTopics),
      openTopics: state.openTopicsCount(totalTopics),
      questionsThisWeek: state.questionsThisWeek,
    );
  }

  /// Badges derived from backend progress (there is no achievements API).
  List<AchievementModel> get achievements {
    final state = progress.value;
    final hasPerfectStar =
        state.quizBestStars.values.any((stars) => stars >= 5);
    final completed = state.completedTopicsCount(totalTopics);
    final victoryProgress = hasPerfectStar ? 5 : completed.clamp(0, 5);

    AchievementModel withProgress(
      AchievementModel base, {
      required bool unlocked,
      required int current,
      required int target,
    }) {
      return base.copyWith(
        unlocked: unlocked,
        subtitleKey:
            unlocked ? 'achievement_status_done' : 'achievement_status_locked',
        progressCurrent: current.clamp(0, target),
        progressTarget: target,
      );
    }

    final longestStreak = profile.value?.longestStreak ?? state.streakDays;

    return [
      withProgress(
        AchievementCatalog.firstTest,
        unlocked: state.testsCompleted >= 1,
        current: state.testsCompleted,
        target: 1,
      ),
      withProgress(
        AchievementCatalog.streak7,
        unlocked: longestStreak >= 7,
        current: longestStreak,
        target: 7,
      ),
      withProgress(
        AchievementCatalog.mocker,
        unlocked: state.recentMockScores.isNotEmpty,
        current: state.recentMockScores.isNotEmpty ? 1 : 0,
        target: 1,
      ),
      withProgress(
        AchievementCatalog.xp1000,
        unlocked: state.energyPoints >= 1000,
        current: state.energyPoints,
        target: 1000,
      ),
      withProgress(
        AchievementCatalog.tests50,
        unlocked: state.testsCompleted >= 50,
        current: state.testsCompleted,
        target: 50,
      ),
      withProgress(
        AchievementCatalog.victory,
        unlocked: hasPerfectStar || completed >= 5,
        current: victoryProgress,
        target: 5,
      ),
    ];
  }

  @override
  void onInit() {
    super.onInit();
    final raw = _storage.read<Map<String, dynamic>>(StorageKeys.userProgress);
    if (raw != null) {
      progress.value = UserProgressState.fromJson(raw);
    }
  }

  Future<void> syncRemote() async {
    if (!_canUseRemote) return;
    await Future.wait([
      _guard(() async => profile.value = await _gamification.getProfile()),
      _guard(() async => overview.value = await _progressRepo.getOverview()),
      _guard(
        () async =>
            weekStats.value = await _progressRepo.getStatistics(days: 7),
      ),
      _guard(() async => history.assignAll(await _exam.getHistory(size: 100))),
    ]);
    _rebuild();
  }

  /// Lightweight refresh for profile UI (XP / streak / rank only).
  Future<void> syncProfileRemote() async {
    if (!_canUseRemote) return;
    await _guard(() async => profile.value = await _gamification.getProfile());
    _rebuild();
  }

  Future<List<TopicProgressApi>> loadSubjectTopicProgress(
    String subjectId,
  ) async {
    if (!_canUseRemote) return const [];
    final list = await _progressRepo.getSubjectTopics(subjectId);
    for (final t in list) {
      _topicProgress[t.topicId] = t;
    }
    return list;
  }

  /// Backend already awarded XP on finish — refresh and return the last gain.
  Future<int> recordTestResult(TestResultModel result) async {
    if (!_canUseRemote) return 0;
    final before = profile.value?.totalXp ?? energyPoints;
    await syncRemote();
    final after = profile.value?.totalXp ?? energyPoints;
    final gained = after - before;
    return gained > 0 ? gained : 0;
  }

  bool get streakRewardClaimedToday => profile.value?.activeToday ?? false;

  /// Set when today's check-in is the first one. Home plays it once.
  CheckInResult? _pendingStreakCelebration;

  CheckInResult? takePendingStreakCelebration() {
    final pending = _pendingStreakCelebration;
    _pendingStreakCelebration = null;
    return pending;
  }

  /// Daily check-in (`POST /gamification/check-in`). Returns XP gained.
  Future<int> claimStreakReward() async {
    if (!_canUseRemote) return 0;
    final result = await _gamification.checkIn();
    if (result.profile != null) profile.value = result.profile;
    _rebuild();
    return result.xpGained;
  }

  Future<CheckInResult?> checkIn() async {
    if (!_canUseRemote) return null;
    try {
      final result = await _gamification.checkIn();
      if (result.profile != null) profile.value = result.profile;
      _rebuild();
      if (result.firstToday) _pendingStreakCelebration = result;
      return result;
    } on ApiException {
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<List<XpEntry>> loadXpHistory({int page = 0, int size = 30}) =>
      _gamification.getXpHistory(page: page, size: size);

  Future<void> reset() async {
    _pendingStreakCelebration = null;
    progress.value = UserProgressState.initial();
    profile.value = null;
    overview.value = const ProgressOverview();
    weekStats.value = const ProgressStatistics();
    history.clear();
    _topicProgress.clear();
    await _storage.remove(StorageKeys.userProgress);
  }

  void _rebuild() {
    final p = profile.value;
    final ov = overview.value;
    final stats = weekStats.value;
    final today = formatApiDate(DateTime.now())!;

    DayStat? todayStat;
    for (final d in stats.days) {
      if (formatApiDate(d.day) == today) todayStat = d;
    }

    final bestScores = <String, int>{};
    final bestStars = <String, int>{};
    final lastAttempts = <String, QuizLastAttempt>{};
    final mockScores = <int>[];
    var scoreSum = 0;
    var scoreCount = 0;
    var testsToday = 0;

    for (final a in history) {
      final score = a.scorePct.round();
      final quizId = a.quizId;
      if (a.finishedAt != null && formatApiDate(a.finishedAt) == today) {
        testsToday++;
      }
      if (a.format == QuizFormats.subjectMock ||
          a.format == QuizFormats.generalMock) {
        if (mockScores.length < 3) mockScores.add(score);
      }
      if (a.format == QuizFormats.topicQuiz) {
        scoreSum += score;
        scoreCount++;
      }
      if (quizId == null) continue;
      if (score > (bestScores[quizId] ?? -1)) {
        bestScores[quizId] = score;
        bestStars[quizId] = QuizStars.fromScore(score);
      }
      lastAttempts.putIfAbsent(
        quizId,
        () => QuizLastAttempt(
          correctCount: a.correctCount,
          wrongCount: a.wrongCount,
          durationSeconds: a.durationMs ~/ 1000,
          solvedAtIso: a.finishedAt?.toIso8601String() ?? '',
        ),
      );
    }

    final activeDays = [
      for (final d in stats.days)
        if (d.answeredCount > 0) formatApiDate(d.day)!,
    ];
    if (p?.activeToday == true && !activeDays.contains(today)) {
      activeDays.add(today);
    }

    final next = UserProgressState(
      energyPoints: p?.totalXp ?? progress.value.energyPoints,
      testsCompleted: history.length,
      totalQuestionsAnswered: ov.answeredCount,
      correctAnswersTotal: (ov.answeredCount * ov.accuracyPct / 100).round(),
      scoreSum: scoreSum,
      scoreCount: scoreCount,
      completedTopicsTotal: ov.completedTopics,
      streakDays: p?.currentStreak ?? progress.value.streakDays,
      lastActiveDate:
          p?.activeToday == true ? today : formatApiDate(p?.lastActiveDay),
      lastStreakRewardDate: p?.activeToday == true ? today : null,
      questionsThisWeek: stats.answeredCount,
      correctThisWeek: stats.correctCount,
      studySecondsThisWeek: stats.timeSpentMs ~/ 1000,
      studySecondsTotal: stats.timeSpentMs ~/ 1000,
      weekStartDate: formatApiDate(stats.from),
      questionsToday: todayStat?.answeredCount ?? 0,
      testsCompletedToday: testsToday,
      todayDate: today,
      activeDayDates: activeDays,
      recentMockScores: mockScores,
      quizBestScores: bestScores,
      quizBestStars: bestStars,
      quizLastAttempts: lastAttempts,
    );
    progress.value = next;
    _storage.write(StorageKeys.userProgress, next.toJson());
  }

  Future<void> _guard(Future<void> Function() body) async {
    try {
      await body();
    } on ApiException {
      // Keep last known state.
    } catch (_) {}
  }
}
