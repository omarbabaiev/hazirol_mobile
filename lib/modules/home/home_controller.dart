import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/core/utils/xp_level.dart';
import 'package:hazirol_mobile/data/mock/test_mock_data.dart';
import 'package:hazirol_mobile/data/models/home_models.dart';
import 'package:hazirol_mobile/data/models/test_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/data/models/user_progress_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/streak_claim_sheet.dart';
import 'package:hazirol_mobile/modules/main/main_controller.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/prep_profile_service.dart';
import 'package:hazirol_mobile/services/storage_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

class HomeController extends GetxController {
  final AuthService _auth = Get.find<AuthService>();
  final UserProgressService _progress = Get.find<UserProgressService>();
  final StorageService _storage = Get.find<StorageService>();
  final PrepProfileService _prep = Get.find<PrepProfileService>();

  final isLoading = true.obs;
  final dailyQuestionGoal = 10.obs;
  final expandedSubjectId = RxnString();

  String get userName => _auth.currentUser?.name ?? 'İstifadəçi';

  String get userInitial {
    final name = userName.trim();
    if (name.isEmpty) return '?';
    return name[0].toUpperCase();
  }

  Rx<UserProgressState> get progressRx => _progress.progress;

  /// Greeting line under the name — countdown when exam date is set.
  String get greetingSubtitle {
    final days = _prep.profile.value.daysUntilExam;
    if (days == null) {
      if (!_prep.profile.value.setupCompleted) {
        return 'home_greeting_subtitle_set_date'.tr;
      }
      return dailyMotivationKey.tr;
    }
    if (days > 0) {
      return 'home_greeting_subtitle_countdown'.trParams({'days': '$days'});
    }
    if (days == 0) return 'home_greeting_subtitle_exam_today'.tr;
    return 'home_greeting_subtitle_exam_passed'.tr;
  }

  int get energyPoints => progressRx.value.energyPoints;

  int get streakDays => progressRx.value.streakDays;

  /// Streak count after today's login claim (preview before claiming).
  int get streakDaysPreview {
    if (isActiveToday) {
      return streakDays == 0 ? 1 : streakDays;
    }
    final last = progressRx.value.lastActiveDate;
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final yesterdayIso =
        '${yesterday.year.toString().padLeft(4, '0')}-'
        '${yesterday.month.toString().padLeft(2, '0')}-'
        '${yesterday.day.toString().padLeft(2, '0')}';
    if (last == yesterdayIso) return streakDays + 1;
    return 1;
  }

  bool get isActiveToday => progressRx.value.isActiveToday;

  int get streakRewardXp => UserProgressService.streakRewardXp;

  bool get streakRewardClaimedToday => _progress.streakRewardClaimedToday;

  DashboardStatsModel get dashboardStats => _progress.dashboardStats;

  /// Consecutive login days (up to 7), counted from the day the streak
  /// started — not aligned to calendar weekdays.
  List<StreakDayModel> get weekStreak {
    final streak = streakDays;
    final filled = streak.clamp(0, 7);
    final activeToday = isActiveToday;

    return List.generate(7, (index) {
      final completed = index < filled;
      final isToday = activeToday && filled > 0 && index == filled - 1;
      return StreakDayModel(
        label: '${index + 1}',
        completed: completed,
        isToday: isToday,
      );
    });
  }

  int get activeDaysThisWeek =>
      weekStreak.where((day) => day.completed).length;

  String get timeGreetingKey {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'home_greeting_morning';
    if (hour < 18) return 'home_greeting_afternoon';
    return 'home_greeting_evening';
  }

  static const _motivationKeys = [
    'home_motivation_1',
    'home_motivation_2',
    'home_motivation_3',
    'home_motivation_4',
    'home_motivation_5',
    'home_motivation_6',
    'home_motivation_7',
    'home_motivation_8',
    'home_motivation_9',
    'home_motivation_10',
    'home_motivation_11',
    'home_motivation_12',
    'home_motivation_13',
    'home_motivation_14',
    'home_motivation_15',
    'home_motivation_16',
    'home_motivation_17',
    'home_motivation_18',
    'home_motivation_19',
    'home_motivation_20',
    'home_motivation_21',
    'home_motivation_22',
    'home_motivation_23',
    'home_motivation_24',
    'home_motivation_25',
    'home_motivation_26',
    'home_motivation_27',
    'home_motivation_28',
    'home_motivation_29',
    'home_motivation_30',
    'home_motivation_31',
    'home_motivation_32',
    'home_motivation_33',
    'home_motivation_34',
    'home_motivation_35',
    'home_motivation_36',
  ];

  /// Stable daily pick from the motivation pool.
  String get dailyMotivationKey {
    final now = DateTime.now();
    final dayIndex = now.difference(DateTime(now.year)).inDays;
    return _motivationKeys[dayIndex % _motivationKeys.length];
  }

  ContinueTopicModel? get continueTopic {
    final inProgress = TestMockData.course.topics
        .where((topic) => topic.status == TestTopicStatus.inProgress)
        .toList()
      ..sort(
        (a, b) => (b.progressPercent ?? 0).compareTo(a.progressPercent ?? 0),
      );

    if (inProgress.isEmpty) return null;

    final topic = inProgress.first;
    final categoryTopics = TestMockData.course.topics
        .where((t) => t.category == topic.category)
        .toList();
    final topicIndex =
        categoryTopics.indexWhere((t) => t.id == topic.id).clamp(0, 999) + 1;
    final answered = ((topic.progressPercent ?? 0) * topic.questionCount / 100)
        .round()
        .clamp(0, topic.questionCount);
    final next = (answered + 1).clamp(1, topic.questionCount);

    return ContinueTopicModel(
      id: topic.id,
      title: topic.title,
      categoryLabel: _categoryLabel(topic.category),
      progressPercent: topic.progressPercent ?? 0,
      answeredCount: answered,
      totalQuestions: topic.questionCount,
      nextQuestionNumber: next,
      topicIndex: topicIndex,
      categoryTopicCount: categoryTopics.length,
      accentColor: _categoryColor(topic.category),
      icon: _categoryIcon(topic.category),
    );
  }

  String get primaryCtaButtonLabel => continueTopic != null
      ? 'home_cta_continue'.tr
      : 'home_start_button'.tr;

  String get primaryCtaTitle {
    final topic = continueTopic;
    if (topic != null) return topic.title;
    return 'home_cta_daily_practice'.tr;
  }

  String get primaryCtaSubtitle {
    final topic = continueTopic;
    if (topic != null) {
      return 'home_cta_category_topic'.trParams({
        'category': topic.categoryLabel,
        'index': '${topic.topicIndex}',
        'total': '${topic.categoryTopicCount}',
      });
    }
    return 'home_cta_daily_practice_subtitle'.trParams({
      'count': '${dailyQuestionGoal.value}',
    });
  }

  String? get primaryCtaProgressLabel {
    final topic = continueTopic;
    if (topic == null) return null;
    return 'home_cta_questions_done'.trParams({
      'done': '${topic.answeredCount}',
      'total': '${topic.totalQuestions}',
    });
  }

  String? get primaryCtaNextLabel {
    final topic = continueTopic;
    if (topic == null) return null;
    final left =
        (topic.totalQuestions - topic.answeredCount).clamp(0, topic.totalQuestions);
    return 'home_cta_questions_left'.trParams({
      'total': '${topic.totalQuestions}',
      'left': '$left',
    });
  }

  double get primaryCtaProgress {
    final topic = continueTopic;
    if (topic != null) return topic.progressPercent / 100;
    final goal = dailyQuestionGoal.value;
    if (goal <= 0) return 0;
    return (_progress.questionsToday / goal).clamp(0.0, 1.0);
  }

  DailyGoalModel get todayMainGoal {
    final goal = dailyQuestionGoal.value;
    final questions = _progress.questionsToday;
    return DailyGoalModel(
      id: 'questions',
      titleKey: 'home_goal_solve_questions',
      titleParams: {'count': '$goal'},
      xpReward: 20,
      completed: questions >= goal,
      progress: goal == 0 ? 0 : (questions / goal).clamp(0.0, 1.0),
    );
  }

  List<WeakTopicModel> get weakTopics {
    final items = TestMockData.course.topics.map((topic) {
      final percent = _topicMastery(topic);
      return WeakTopicModel(
        id: topic.id,
        title: topic.title,
        categoryLabel: _categoryLabel(topic.category),
        percent: percent,
        accentColor: _categoryColor(topic.category),
        critical: percent < 45,
      );
    }).toList()
      ..sort((a, b) => a.percent.compareTo(b.percent));

    return items.where((t) => t.percent < 70).take(3).toList();
  }

  ReadinessSummaryModel get readinessSummary {
    final state = progressRx.value;
    final topics = TestMockData.course.topics;
    final topicAvg = topics.isEmpty
        ? 0
        : topics.fold<int>(0, (sum, t) => sum + _topicMastery(t)) ~/
            topics.length;
    final accuracy = state.accuracyPercent;
    final mockScores = state.recentMockScores;
    final mockAvg = mockScores.isEmpty
        ? topicAvg
        : mockScores.reduce((a, b) => a + b) ~/ mockScores.length;
    final completion = state.overallPreparationPercent(topics.length);

    final percent = (topicAvg * 0.40 +
            accuracy * 0.25 +
            mockAvg * 0.25 +
            completion * 0.10)
        .round()
        .clamp(0, 100);

    final level = percent >= 75
        ? ReadinessLevel.ready
        : percent >= 50
            ? ReadinessLevel.medium
            : ReadinessLevel.risky;

    final weak = weakTopics;
    final riskCount = weak.where((t) => t.critical || t.percent < 50).length;

    return ReadinessSummaryModel(
      percent: percent,
      level: level,
      riskTopicCount: riskCount,
      focusTopic: weak.isEmpty ? null : weak.first,
      recentMockScores: mockScores,
    );
  }

  List<SubjectProgressModel> get subjectProgress => [
        SubjectProgressModel(
          id: 'logic',
          title: 'test_category_logic'.tr,
          percent: _categoryPercent(TestCategory.logic),
          accentColor: AppColors.primary,
          icon: AppIcons.logic,
          subtitleKey: 'home_subject_progress',
          topics: _topicsFor(TestCategory.logic),
        ),
        SubjectProgressModel(
          id: 'informatics',
          title: 'test_category_informatics'.tr,
          percent: _categoryPercent(TestCategory.informatics),
          accentColor: AppColors.skyDark,
          icon: AppIcons.code,
          subtitleKey: 'home_subject_progress',
          topics: _topicsFor(TestCategory.informatics),
        ),
        SubjectProgressModel(
          id: 'english',
          title: 'home_subject_english'.tr,
          percent: 42,
          accentColor: AppColors.secondary,
          icon: AppIcons.translate,
          subtitleKey: 'home_subject_progress',
        ),
      ];

  String get rankLabel => XpLevel.tierFor(energyPoints).labelKey.tr;

  List<DailyGoalModel> get dailyGoals => [todayMainGoal];

  int get dailyGoalsCompleted => todayMainGoal.completed ? 1 : 0;

  List<HomeAlertModel> get homeAlerts => const [];

  void onMissionTap(DailyGoalModel goal) => onTodayGoalTap();

  void onAlertTap(HomeAlertModel alert) => onPrimaryCta();

  @override
  void onInit() {
    super.onInit();
    dailyQuestionGoal.value = _prep.profile.value.dailyQuestionGoal;
    if (dailyQuestionGoal.value <= 0) {
      dailyQuestionGoal.value =
          _storage.read<int>(StorageKeys.dailyQuestionGoal) ?? 10;
    }
    loadDashboard();
  }

  @override
  void onReady() {
    super.onReady();
    _maybeShowStreakClaimSheet();
  }

  Future<void> _maybeShowStreakClaimSheet() async {
    if (streakRewardClaimedToday) return;
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (isClosed) return;
    final context = Get.context;
    if (context == null || !context.mounted) return;
    await showStreakClaimSheet(context);
  }

  Future<void> loadDashboard() async {
    isLoading.value = true;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    } finally {
      isLoading.value = false;
    }
  }

  void onViewAllTopics() => onAllTests();

  void onProfileTap() {
    Get.find<MainController>().goToProfile();
  }

  Future<void> onStreakCardTap() async {
    if (streakRewardClaimedToday) {
      SnackbarHelper.showInfo(
        'home_streak_title'.tr,
        'home_streak_reward_already'.tr,
      );
      return;
    }

    final context = Get.context;
    if (context == null) return;
    await showStreakClaimSheet(context);
  }

  /// Claims today's streak reward from the sheet. Returns XP earned.
  Future<int> claimStreakFromSheet() async {
    if (streakRewardClaimedToday) return 0;
    return _progress.claimStreakReward();
  }

  void onNotificationsTap() {
    SnackbarHelper.showInfo('coming_soon'.tr, 'feature_coming_soon'.tr);
  }

  void onPrimaryCta() => onContinueTopic();

  void onCheckReadiness() {
    Get.toNamed(
      AppRoutes.testSession,
      arguments: TestSessionArgs(
        topicId: 'mock_diagnostic',
        topicTitle: 'home_readiness_check_title'.tr,
        mode: SessionMode.mockExam,
        questionLimit: 20,
      ),
    );
  }

  void onContinueTopic() {
    final topic = continueTopic;
    if (topic != null) {
      _openTopic(topic.id, topic.title);
      return;
    }

    final open = TestMockData.course.topics
        .where((t) => t.status != TestTopicStatus.completed)
        .toList();
    if (open.isNotEmpty) {
      _openTopic(open.first.id, open.first.title);
      return;
    }

    onAllTests();
  }

  void onWeakTopicTap(WeakTopicModel topic) {
    _openTopic(topic.id, topic.title);
  }

  void onPracticeWeakTopics() {
    if (weakTopics.isEmpty) {
      onAllTests();
      return;
    }
    final first = weakTopics.first;
    _openTopic(first.id, first.title);
  }

  void onAllTests() {
    if (Get.isRegistered<MainController>()) {
      Get.find<MainController>().goToSubjects();
      return;
    }
    Get.toNamed(AppRoutes.subjects);
  }

  void onSubjectTap(SubjectProgressModel subject) {
    if (subject.comingSoon) {
      SnackbarHelper.showInfo(
        'home_subject_english'.tr,
        subject.lockReason ?? 'feature_coming_soon'.tr,
      );
      return;
    }

    if (expandedSubjectId.value == subject.id) {
      expandedSubjectId.value = null;
    } else {
      expandedSubjectId.value = subject.id;
    }
  }

  void onSubjectTopicTap(SubjectTopicProgress topic) {
    _openTopic(topic.id, topic.title);
  }

  void onTodayGoalTap() {
    if (todayMainGoal.completed) return;
    onPrimaryCta();
  }

  void _openTopic(String id, String title) {
    final resolved = _resolvePlayableQuiz(id, title);
    Get.toNamed(
      AppRoutes.testSession,
      arguments: TestSessionArgs(
        topicId: resolved.id,
        topicTitle: resolved.title,
        mode: SessionMode.practice,
      ),
    );
  }

  /// Mövzu id → first incomplete quiz; quiz id stays as-is.
  ({String id, String title}) _resolvePlayableQuiz(String id, String title) {
    final topic = TestMockData.course.topicById(id);
    if (topic == null || topic.quizzes.isEmpty) {
      return (id: id, title: title);
    }

    for (final quiz in topic.quizzes) {
      if (_progress.bestScoreFor(quiz.id) < 70) {
        return (id: quiz.id, title: '${topic.title} · ${quiz.title}');
      }
    }

    final first = topic.quizzes.first;
    return (id: first.id, title: '${topic.title} · ${first.title}');
  }

  int _topicMastery(TestTopicModel topic) {
    if (topic.quizzes.isNotEmpty) {
      final scores = topic.quizzes
          .map((q) => _progress.bestScoreFor(q.id))
          .where((s) => s > 0)
          .toList();
      if (scores.isNotEmpty) {
        return scores.reduce((a, b) => a + b) ~/ scores.length;
      }
    }
    if (topic.isCompleted) return topic.bestScore ?? 100;
    if (topic.status == TestTopicStatus.inProgress) {
      return topic.progressPercent ?? topic.bestScore ?? 0;
    }
    return topic.bestScore ?? 0;
  }

  List<SubjectTopicProgress> _topicsFor(TestCategory category) {
    return TestMockData.course.topics
        .where((topic) => topic.category == category)
        .map((topic) {
      final percent = _topicMastery(topic);
      return SubjectTopicProgress(
        id: topic.id,
        title: topic.title,
        percent: percent,
        isWeak: percent < 50,
      );
    }).toList()
      ..sort((a, b) => a.percent.compareTo(b.percent));
  }

  int _categoryPercent(TestCategory category) {
    final topics =
        TestMockData.course.topics.where((topic) => topic.category == category);
    if (topics.isEmpty) return 0;

    final total = topics.fold<int>(0, (sum, topic) => sum + _topicMastery(topic));
    return total ~/ topics.length;
  }

  String _categoryLabel(TestCategory category) {
    return category == TestCategory.logic
        ? 'test_category_logic'.tr
        : 'test_category_informatics'.tr;
  }

  Color _categoryColor(TestCategory category) {
    return category == TestCategory.logic
        ? AppColors.primary
        : AppColors.skyDark;
  }

  IconData _categoryIcon(TestCategory category) {
    return category == TestCategory.logic
        ? AppIcons.logic
        : AppIcons.code;
  }
}
