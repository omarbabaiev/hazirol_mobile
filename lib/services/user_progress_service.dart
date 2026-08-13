import 'package:get/get.dart';
import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/core/utils/quiz_stars.dart';
import 'package:hazirol_mobile/data/mock/test_mock_data.dart';
import 'package:hazirol_mobile/data/models/home_models.dart';
import 'package:hazirol_mobile/data/models/profile_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/data/models/user_progress_models.dart';
import 'package:hazirol_mobile/services/storage_service.dart';

class UserProgressService extends GetxService {
  static const _stageSize = 25;
  static const _topicCompletionThreshold = 70;

  /// Daily streak claim XP — PDF §4.1 (+5 XP).
  static const streakRewardXp = 5;

  final StorageService _storage;
  final progress = UserProgressState.initial().obs;

  UserProgressService(this._storage);

  int get totalTopics => TestMockData.course.allQuizzes.length;

  int get energyPoints => progress.value.energyPoints;

  int get streakDays => progress.value.streakDays;

  int get questionsToday => _todaySynced().questionsToday;

  int get testsCompletedToday => _todaySynced().testsCompletedToday;

  /// Best stars earned for a quiz (0 if never completed for progress).
  int bestStarsFor(String topicId) =>
      progress.value.quizBestStars[topicId] ?? 0;

  /// Best score percent for a quiz (0 if never completed for progress).
  int bestScoreFor(String topicId) =>
      progress.value.quizBestScores[topicId] ?? 0;

  QuizLastAttempt? lastAttemptFor(String quizId) =>
      progress.value.quizLastAttempts[quizId];

  DashboardStatsModel get dashboardStats {
    final state = _todaySynced();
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

  List<AchievementModel> get achievements {
    final state = progress.value;
    final hasPerfectStar =
        state.quizBestStars.values.any((stars) => stars >= 5);
    final victoryProgress = hasPerfectStar
        ? 5
        : state.completedTopicIds.length.clamp(0, 5);

    AchievementModel withProgress(
      AchievementModel base, {
      required bool unlocked,
      required int current,
      required int target,
    }) {
      return base.copyWith(
        unlocked: unlocked,
        subtitleKey: unlocked
            ? 'achievement_status_done'
            : 'achievement_status_locked',
        progressCurrent: current.clamp(0, target),
        progressTarget: target,
      );
    }

    return [
      withProgress(
        AchievementCatalog.firstTest,
        unlocked: state.testsCompleted >= 1,
        current: state.testsCompleted,
        target: 1,
      ),
      withProgress(
        AchievementCatalog.streak7,
        unlocked: state.streakDays >= 7,
        current: state.streakDays,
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
        unlocked: hasPerfectStar || state.completedTopicIds.length >= 5,
        current: victoryProgress,
        target: 5,
      ),
    ];
  }

  @override
  void onInit() {
    super.onInit();
    _load();
  }

  void _load() {
    final raw = _storage.read<Map<String, dynamic>>(StorageKeys.userProgress);
    if (raw != null) {
      progress.value = UserProgressState.fromJson(raw);
    }
    _ensureTodaySynced();
  }

  UserProgressState _todaySynced() {
    final today = _formatDate(DateTime.now());
    return progress.value.syncedForToday(today);
  }

  void _ensureTodaySynced() {
    final today = _formatDate(DateTime.now());
    final synced = progress.value.syncedForToday(today);
    if (synced != progress.value) {
      progress.value = synced;
      _storage.write(StorageKeys.userProgress, synced.toJson());
    }
  }

  /// XP rules aligned with PDF §4.1 (simplified first-completion rates).
  static int calculateEnergyPoints(TestResultModel result) {
    switch (result.mode) {
      case SessionMode.mistakesReview:
        return result.correctCount * 5;
      case SessionMode.mockExam:
        if (result.totalQuestions >= 50) {
          var xp = 100;
          if (result.scorePercent >= 90) xp += 20;
          return xp;
        }
        var xp = 40;
        if (result.scorePercent >= 90) xp += 20;
        return xp;
      case SessionMode.practice:
      case SessionMode.startFresh:
        if (!result.countsTowardProgress) return 0;
        var xp = 15;
        if (result.scorePercent >= 100) xp += 10;
        return xp;
    }
  }

  /// Returns XP earned. No-op for practice modes that should not count.
  Future<int> recordTestResult(TestResultModel result) async {
    if (!result.countsTowardProgress &&
        result.mode != SessionMode.mistakesReview) {
      return 0;
    }

    final now = DateTime.now();
    final today = _formatDate(now);
    final current = progress.value.syncedForToday(today);

    final earnedPoints = calculateEnergyPoints(result);
    if (earnedPoints == 0 && !result.countsTowardProgress) return 0;

    final newStreak = _calculateStreak(current, today);
    final weekData =
        _calculateWeekQuestions(current, now, result.totalQuestions);

    final completedTopics = List<String>.from(current.completedTopicIds);
    if (result.countsTowardProgress &&
        result.scorePercent >= _topicCompletionThreshold &&
        !completedTopics.contains(result.topicId)) {
      completedTopics.add(result.topicId);
    }

    final activeDays = List<String>.from(current.activeDayDates);
    if (!activeDays.contains(today)) {
      activeDays.add(today);
      if (activeDays.length > 30) {
        activeDays.removeRange(0, activeDays.length - 30);
      }
    }

    var mockScores = List<int>.from(current.recentMockScores);
    if (result.mode == SessionMode.mockExam) {
      mockScores = [result.scorePercent, ...mockScores];
      if (mockScores.length > 3) {
        mockScores = mockScores.take(3).toList();
      }
    }

    final sameWeek = current.weekStartDate == weekData.weekStartDate;
    final correctThisWeek = sameWeek
        ? current.correctThisWeek + result.correctCount
        : result.correctCount;
    final studyThisWeek = sameWeek
        ? current.studySecondsThisWeek + result.durationSeconds
        : result.durationSeconds;

    final countsAsTest = result.countsTowardProgress ||
        result.mode == SessionMode.mistakesReview;

    final quizBestStars = Map<String, int>.from(current.quizBestStars);
    final quizBestScores = Map<String, int>.from(current.quizBestScores);
    final quizLastAttempts =
        Map<String, QuizLastAttempt>.from(current.quizLastAttempts);
    if (result.countsTowardProgress) {
      final stars = QuizStars.fromScore(result.scorePercent);
      final prevStars = quizBestStars[result.topicId] ?? 0;
      final prevScore = quizBestScores[result.topicId] ?? 0;
      if (stars > prevStars) {
        quizBestStars[result.topicId] = stars;
      }
      if (result.scorePercent > prevScore) {
        quizBestScores[result.topicId] = result.scorePercent;
      }
      quizLastAttempts[result.topicId] = QuizLastAttempt(
        correctCount: result.correctCount,
        wrongCount: result.wrongCount,
        durationSeconds: result.durationSeconds,
        solvedAtIso: now.toIso8601String(),
      );
    }

    final updated = current.copyWith(
      energyPoints: current.energyPoints + earnedPoints,
      testsCompleted:
          countsAsTest ? current.testsCompleted + 1 : current.testsCompleted,
      totalQuestionsAnswered:
          current.totalQuestionsAnswered + result.totalQuestions,
      scoreSum: result.countsTowardProgress
          ? current.scoreSum + result.scorePercent
          : current.scoreSum,
      scoreCount:
          result.countsTowardProgress ? current.scoreCount + 1 : current.scoreCount,
      completedTopicIds: completedTopics,
      streakDays: newStreak,
      lastActiveDate: today,
      questionsThisWeek: weekData.questionsThisWeek,
      weekStartDate: weekData.weekStartDate,
      questionsToday: current.questionsToday + result.totalQuestions,
      testsCompletedToday: countsAsTest
          ? current.testsCompletedToday + 1
          : current.testsCompletedToday,
      todayDate: today,
      correctAnswersTotal: current.correctAnswersTotal + result.correctCount,
      studySecondsTotal: current.studySecondsTotal + result.durationSeconds,
      correctThisWeek: correctThisWeek,
      studySecondsThisWeek: studyThisWeek,
      activeDayDates: activeDays,
      recentMockScores: mockScores,
      quizBestStars: quizBestStars,
      quizBestScores: quizBestScores,
      quizLastAttempts: quizLastAttempts,
    );

    progress.value = updated;
    await _storage.write(StorageKeys.userProgress, updated.toJson());
    return earnedPoints;
  }

  bool get streakRewardClaimedToday {
    final today = _formatDate(DateTime.now());
    return progress.value.lastStreakRewardDate == today;
  }

  /// Claims daily streak XP reward on app entry / login.
  /// Marks the day active (and updates streak) if needed.
  /// Returns XP earned, or 0 if already claimed today.
  Future<int> claimStreakReward() async {
    _ensureTodaySynced();
    final today = _formatDate(DateTime.now());
    var current = progress.value;

    if (current.lastStreakRewardDate == today) return 0;

    if (!current.isActiveToday) {
      final newStreak = _calculateStreak(current, today);
      final activeDays = List<String>.from(current.activeDayDates);
      if (!activeDays.contains(today)) {
        activeDays.add(today);
        if (activeDays.length > 30) {
          activeDays.removeRange(0, activeDays.length - 30);
        }
      }
      current = current.copyWith(
        streakDays: newStreak,
        lastActiveDate: today,
        activeDayDates: activeDays,
      );
    }

    var bonus = streakRewardXp;
    // Milestone bonuses — PDF §4.1 (3 / 7 / 16 / 30).
    if (current.streakDays == 3) {
      bonus += 15;
    } else if (current.streakDays == 7) {
      bonus += 30;
    } else if (current.streakDays == 16) {
      bonus += 50;
    } else if (current.streakDays == 30) {
      bonus += 100;
    }

    final updated = current.copyWith(
      energyPoints: current.energyPoints + bonus,
      lastStreakRewardDate: today,
    );
    progress.value = updated;
    await _storage.write(StorageKeys.userProgress, updated.toJson());
    return bonus;
  }

  Future<void> reset() async {
    progress.value = UserProgressState.initial();
    await _storage.remove(StorageKeys.userProgress);
  }

  int _calculateStreak(UserProgressState current, String today) {
    final last = current.lastActiveDate;
    if (last == today) return current.streakDays == 0 ? 1 : current.streakDays;

    final yesterday = _formatDate(
      DateTime.now().subtract(const Duration(days: 1)),
    );

    if (last == yesterday) {
      return current.streakDays + 1;
    }

    return 1;
  }

  ({int questionsThisWeek, String weekStartDate}) _calculateWeekQuestions(
    UserProgressState current,
    DateTime now,
    int questionsAdded,
  ) {
    final weekStart = _weekStartDate(now);
    if (current.weekStartDate == weekStart) {
      return (
        questionsThisWeek: current.questionsThisWeek + questionsAdded,
        weekStartDate: weekStart,
      );
    }
    return (
      questionsThisWeek: questionsAdded,
      weekStartDate: weekStart,
    );
  }

  String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _weekStartDate(DateTime date) {
    final monday = date.subtract(Duration(days: date.weekday - 1));
    return _formatDate(monday);
  }
}
