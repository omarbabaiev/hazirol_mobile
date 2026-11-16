import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/app/routes/auth_navigation.dart';
import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/core/utils/xp_level.dart';
import 'package:hazirol_mobile/data/models/catalog_models.dart';
import 'package:hazirol_mobile/data/repositories/gamification_repository.dart';
import 'package:hazirol_mobile/data/models/home_models.dart';
import 'package:hazirol_mobile/data/models/json_read.dart';
import 'package:hazirol_mobile/data/models/profile_models.dart';
import 'package:hazirol_mobile/data/models/mobile_models.dart';
import 'package:hazirol_mobile/data/models/progress_api_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/data/models/user_progress_models.dart';
import 'package:hazirol_mobile/modules/main/main_controller.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/catalog_service.dart';
import 'package:hazirol_mobile/services/home_service.dart';
import 'package:hazirol_mobile/services/prep_profile_service.dart';
import 'package:hazirol_mobile/modules/home/widgets/streak_claim_sheet.dart';
import 'package:hazirol_mobile/services/storage_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

class HomeController extends GetxController {
  final AuthService _auth = Get.find<AuthService>();
  final UserProgressService _progress = Get.find<UserProgressService>();
  final StorageService _storage = Get.find<StorageService>();
  final PrepProfileService _prep = Get.find<PrepProfileService>();
  final CatalogService _catalog = Get.find<CatalogService>();
  final HomeService _home = Get.find<HomeService>();

  final isLoading = false.obs;

  /// True when an authenticated home fetch finished with no usable payload.
  final loadFailed = false.obs;
  final dailyQuestionGoal = 10.obs;
  final catalogVersion = 0.obs;

  static const _bgMinInterval = Duration(seconds: 12);
  DateTime? _lastBgRefresh;
  bool _bgRefreshing = false;

  /// Yearly leaderboard place. Null until it loads or when the user has none.
  final leaderboardPosition = RxnInt();

  String get userName => _auth.currentUser?.name ?? 'İstifadəçi';

  String get userInitial {
    final name = userName.trim();
    if (name.isEmpty) return '?';
    return name[0].toUpperCase();
  }

  Rx<UserProgressState> get progressRx => _progress.progress;

  MobileHome? get _homeData => _home.home.value;

  /// Local XP / streak / overview — home UI can still render without `/mobile/home`.
  bool get hasLocalDashboard =>
      energyPoints > 0 ||
      streakDays > 0 ||
      _progress.overview.value.totalTopics > 0;

  /// `banners` from `/mobile/home` (home placements only).
  List<AppBanner> get banners => [
        for (final b in _homeData?.banners ?? const <AppBanner>[])
          if (b.placement.isEmpty || b.placement.startsWith('HOME')) b,
      ];

  /// Maps a banner `deepLink` to an in-app screen; unknown web links are
  /// copied to the clipboard (no url launcher in the app).
  void onBannerTap(AppBanner banner) {
    final link = banner.deepLink?.trim() ?? '';
    if (link.isEmpty) return;
    final uri = Uri.tryParse(link);
    final isWeb =
        uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
    final segments = <String>[
      if (uri != null && !isWeb && uri.host.isNotEmpty) uri.host.toLowerCase(),
      ...?uri?.pathSegments.map((s) => s.toLowerCase()),
    ];
    final actions = <String, VoidCallback>{
      'subjects': onAllTests,
      'tests': onAllTests,
      'topics': onAllTests,
      'mock-exam': onCheckReadiness,
      'mock': onCheckReadiness,
      'exam': onCheckReadiness,
      'store': () => Get.toNamed(AppRoutes.store),
      'shop': () => Get.toNamed(AppRoutes.store),
      'subscription': () => Get.toNamed(AppRoutes.subscription),
      'premium': () => Get.toNamed(AppRoutes.subscription),
      'plans': () => Get.toNamed(AppRoutes.subscription),
      'promo': () => Get.toNamed(AppRoutes.promo),
      'mistakes': () => Get.toNamed(AppRoutes.mistakes),
      'stats': () => Get.toNamed(AppRoutes.stats),
      'saved': () => Get.toNamed(AppRoutes.saved),
      'achievements': () => Get.toNamed(AppRoutes.achievements),
      'referral': () => Get.toNamed(AppRoutes.referral),
      'leaderboard': () => Get.find<MainController>().goToLeaderboard(),
      'profile': onProfileTap,
    };
    for (final segment in segments) {
      final action = actions[segment];
      if (action != null) {
        action();
        return;
      }
    }
    if (isWeb) {
      Clipboard.setData(ClipboardData(text: link));
      SnackbarHelper.showSuccess('home_banner_link_copied'.tr);
    }
  }

  List<AchievementModel> get achievements => _progress.achievements;

  /// Last unlocked badge in catalog order. There is no earned-at timestamp.
  AchievementModel? get latestAchievement {
    final unlocked = achievements.where((item) => item.unlocked);
    if (unlocked.isEmpty) return null;
    return unlocked.last;
  }

  /// Backend total XP (`/gamification/profile`, falling back to `/mobile/home`).
  int get energyPoints {
    final profile = _progress.profile.value;
    if (profile != null) return profile.totalXp;
    final homeXp = _homeData?.xpTotal ?? 0;
    if (homeXp > 0) return homeXp;
    return progressRx.value.energyPoints;
  }

  DashboardStatsModel get dashboardStats {
    final home = _homeData;
    final overview = _progress.overview.value;
    final base = _progress.dashboardStats;
    // `/progress/overview` is the canonical source for completion.  The
    // mobile home endpoint is intentionally only used as a fallback while the
    // canonical projection has not loaded; mixing the two caused users to see
    // different totals on the home and subject screens.
    final hasOverview =
        overview.totalTopics > 0 || overview.subjects.isNotEmpty;
    final total = hasOverview ? overview.totalTopics : (home?.totalTopics ?? 0);
    final completed =
        hasOverview ? overview.completedTopics : (home?.completedTopics ?? 0);
    final done = completed.clamp(0, total);
    return DashboardStatsModel(
      overallPreparationPercent:
          total == 0 ? 0 : (done * 100 ~/ total).clamp(0, 100),
      averageScore: base.averageScore,
      completedTopics: done,
      openTopics: total - done,
      questionsUntilNextStage: base.questionsUntilNextStage,
      isActiveToday: home?.activeToday ?? base.isActiveToday,
    );
  }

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

  HomeContinueCard? get _continueCard => _homeData?.continueCard;

  bool _isUsableContinueCard(HomeContinueCard? card) {
    if (card == null) return false;
    // A completed NEXT_TOPIC card is stale dashboard data, not something the
    // user can continue.  Suppress it instead of showing 50/50 beside 0%.
    if (!card.isInProgress &&
        card.questionCount > 0 &&
        card.answeredCount >= card.questionCount) {
      return false;
    }
    return true;
  }

  /// Backend continue card (`IN_PROGRESS` attempt or `NEXT_TOPIC` quiz).
  ContinueTopicModel? get continueTopic {
    catalogVersion.value;
    final card = _continueCard;
    if (card == null || !_isUsableContinueCard(card)) return null;

    final total = card.questionCount;
    final answered =
        total > 0 ? card.answeredCount.clamp(0, total) : card.answeredCount;
    final percent = total == 0 ? 0 : (answered * 100 ~/ total).clamp(0, 100);
    final next = total > 0 ? (answered + 1).clamp(1, total) : answered + 1;

    final subjectTopics = card.subjectId == null
        ? const <CatalogTopic>[]
        : (_catalog.cachedTopics(card.subjectId!) ?? const <CatalogTopic>[]);
    final topicIndex = subjectTopics.indexWhere((t) => t.id == card.topicId);
    final topicName = _catalog.topicById(card.topicId)?.name;
    final title = card.title.trim().isNotEmpty
        ? card.title
        : (topicName ?? 'home_cta_daily_practice'.tr);

    return ContinueTopicModel(
      id: card.topicId ?? card.quizId ?? card.attemptId ?? '',
      title: title,
      categoryLabel: _subjectLabel(card.subjectId),
      progressPercent: percent,
      answeredCount: answered,
      totalQuestions: total,
      nextQuestionNumber: next,
      topicIndex: topicIndex < 0 ? 0 : topicIndex + 1,
      categoryTopicCount: subjectTopics.length,
      accentColor: _subjectColor(card.subjectId),
      icon: _subjectIcon(card.subjectId),
    );
  }

  String get primaryCtaButtonLabel =>
      continueTopic != null ? 'home_cta_continue'.tr : 'home_start_button'.tr;

  String get primaryCtaTitle {
    final topic = continueTopic;
    if (topic != null) return topic.title;
    return 'home_cta_daily_practice'.tr;
  }

  String get primaryCtaSubtitle {
    final topic = continueTopic;
    if (topic != null) {
      if (topic.topicIndex > 0 && topic.categoryTopicCount > 0) {
        return 'home_cta_category_topic'.trParams({
          'category': topic.categoryLabel,
          'index': '${topic.topicIndex}',
          'total': '${topic.categoryTopicCount}',
        });
      }
      return topic.categoryLabel;
    }
    return 'home_cta_daily_practice_subtitle'.trParams({
      'count': '${dailyQuestionGoal.value}',
    });
  }

  String? get primaryCtaProgressLabel {
    final topic = continueTopic;
    if (topic == null || topic.totalQuestions == 0) return null;
    return 'home_cta_questions_done'.trParams({
      'done': '${topic.answeredCount}',
      'total': '${topic.totalQuestions}',
    });
  }

  String? get primaryCtaNextLabel {
    final topic = continueTopic;
    if (topic == null || topic.totalQuestions == 0) return null;
    final left = (topic.totalQuestions - topic.answeredCount)
        .clamp(0, topic.totalQuestions);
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
      xpReward: 0,
      completed: questions >= goal,
      progress: goal == 0 ? 0 : (questions / goal).clamp(0.0, 1.0),
    );
  }

  ScorePrediction? get prediction => _home.prediction.value;

  ExamPrep? get examPrep => _home.examPrep.value;

  ExamGoal get examGoal => _prep.goal.value;

  final isSavingExamGoal = false.obs;

  /// Weak topics recommended by `/progress/prediction`.
  List<WeakTopicModel> get weakTopics {
    catalogVersion.value;
    final recs = prediction?.recommendations ?? const <TopicRecommendation>[];
    final items = recs.map((r) {
      final percent = r.currentPct.round().clamp(0, 100);
      return WeakTopicModel(
        id: r.topicId,
        title: r.name,
        categoryLabel: _subjectLabel(r.subjectId),
        percent: percent,
        accentColor: _subjectColor(r.subjectId),
        critical: percent < 45,
      );
    }).toList()
      ..sort((a, b) => a.percent.compareTo(b.percent));
    return items.take(3).toList();
  }

  /// Readiness = backend predicted exam score.
  ReadinessSummaryModel get readinessSummary {
    final state = progressRx.value;
    final percent = (prediction?.predictedPct ?? 0).round().clamp(0, 100);

    final level = percent >= 75
        ? ReadinessLevel.ready
        : percent >= 50
            ? ReadinessLevel.medium
            : ReadinessLevel.risky;

    final recs = prediction?.recommendations ?? const <TopicRecommendation>[];
    final riskCount = recs.where((r) => r.currentPct < 50).length;
    final weak = weakTopics;

    return ReadinessSummaryModel(
      percent: percent,
      level: level,
      riskTopicCount: riskCount,
      focusTopic: weak.isEmpty ? null : weak.first,
      recentMockScores: state.recentMockScores,
    );
  }

  int get streakDays =>
      _progress.profile.value?.currentStreak ?? _progress.streakDays;

  String get rankLabel {
    final remote = _progress.rankLabel;
    if (remote.isNotEmpty) return remote;
    final homeLabel = _homeData?.rankLabel;
    if (homeLabel != null && homeLabel.isNotEmpty) return homeLabel;
    final band = XpLevel.bandFor(energyPoints);
    final metal = XpLevel.metalLabelKey(band.tier).tr;
    return band.roman.isEmpty ? metal : '$metal ${band.roman}';
  }

  /// BRONZE | SILVER | GOLD | PLATINUM | DIAMOND. Empty when the profile
  /// has not synced yet — callers fall back to the local XP tier.
  String get rankTier => _progress.profile.value?.rankTier ?? '';

  /// Backend division 1–3; 0 when unset.
  int get rankDivision => _progress.rankDivision;

  List<PlanItem> get _planItems => _home.dailyPlan.value.items;

  /// Daily plan from `/progress/daily-plan`.
  List<DailyGoalModel> get dailyGoals {
    final items = _planItems;
    if (items.isEmpty) return [todayMainGoal];
    return [
      for (var i = 0; i < items.length; i++)
        DailyGoalModel(
          id: '$i',
          titleKey: items[i].title.isNotEmpty
              ? items[i].title
              : 'home_cta_daily_practice',
          xpReward: 0,
          completed: items[i].done,
          progress: items[i].done ? 1 : 0,
        ),
    ];
  }

  int get dailyGoalsCompleted => dailyGoals.where((g) => g.completed).length;

  List<HomeAlertModel> get homeAlerts => const [];

  void onMissionTap(DailyGoalModel goal) {
    final index = int.tryParse(goal.id);
    final items = _planItems;
    if (index == null || index < 0 || index >= items.length) {
      onTodayGoalTap();
      return;
    }
    if (items[index].done) return;
    _startPlanItem(items[index]);
  }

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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeShowStreakCelebration();
    });
  }

  /// Opens the streak sheet in the claim animation when this session's
  /// check-in was the first one today.
  Future<void> _maybeShowStreakCelebration() async {
    final pending = _progress.takePendingStreakCelebration();
    if (pending == null || !pending.firstToday) return;
    final context = Get.context;
    if (context == null) return;
    await showStreakClaimSheet(
      context,
      autoCelebrateXp: pending.xpGained,
    );
  }

  Future<void> loadDashboard() async {
    if (!_auth.hasAccount) {
      isLoading.value = false;
      loadFailed.value = false;
      return;
    }
    // Skeleton only when nothing cached; otherwise paint cache and refresh.
    isLoading.value = _homeData == null && !hasLocalDashboard;
    try {
      await Future.wait([
        _home.refreshHome(),
        _prep.syncRemote(),
        _loadLeaderboardPosition(),
      ]);
      await _loadCatalogContext();
      loadFailed.value = _homeData == null && !hasLocalDashboard;
      _lastBgRefresh = DateTime.now();
    } catch (_) {
      loadFailed.value = _homeData == null && !hasLocalDashboard;
    } finally {
      isLoading.value = false;
    }
  }

  /// Tab became visible — refresh in background without skeleton.
  Future<void> onTabVisible() => refreshDashboard(silent: true);

  /// Pull-to-refresh / silent tab reopen: `/mobile/home`, progress, gamification.
  Future<void> refreshDashboard({bool silent = false}) async {
    if (!_auth.hasAccount) return;
    if (silent) {
      if (_bgRefreshing) return;
      final last = _lastBgRefresh;
      if (last != null && DateTime.now().difference(last) < _bgMinInterval) {
        return;
      }
      _bgRefreshing = true;
    }
    try {
      await Future.wait([
        _home.refreshHome(),
        _prep.syncRemote(),
        _progress.syncRemote(),
        _loadLeaderboardPosition(),
      ]);
      await _loadCatalogContext();
      loadFailed.value = _homeData == null && !hasLocalDashboard;
      _lastBgRefresh = DateTime.now();
    } catch (_) {
      loadFailed.value = _homeData == null && !hasLocalDashboard;
    } finally {
      if (silent) _bgRefreshing = false;
    }
  }

  /// Subject names / topic order for the continue card labels.
  Future<void> _loadCatalogContext() async {
    try {
      await _catalog.loadSubjects();
      final subjectId = _continueCard?.subjectId;
      if (subjectId != null) await _catalog.loadTopics(subjectId);
    } catch (_) {
      // Labels fall back to generic text.
    }
    catalogVersion.value++;
  }

  Future<void> _loadLeaderboardPosition() async {
    if (!_auth.hasAccount || !Get.isRegistered<GamificationRepository>()) {
      return;
    }
    try {
      final board =
          await Get.find<GamificationRepository>().getYearlyLeaderboard();
      final me = board.me;
      leaderboardPosition.value =
          me != null && me.eligible ? me.position : null;
    } catch (_) {
      // Keep the last known place.
    }
  }

  void onXpTap() {
    if (!_auth.hasAccount) {
      AuthNavigation.toLogin();
      return;
    }
    Get.toNamed(AppRoutes.xpHistory);
  }

  void onLeagueTap() {
    if (!_auth.hasAccount) {
      AuthNavigation.toLogin();
      return;
    }
    Get.toNamed(AppRoutes.rankMap);
  }

  void onRatingTap() => Get.find<MainController>().goToLeaderboard();

  Future<void> onStreakTap() async {
    if (!_auth.hasAccount) {
      AuthNavigation.toLogin();
      return;
    }
    final context = Get.context;
    if (context == null) return;
    await showStreakClaimSheet(context);
  }

  void onViewAllTopics() => onAllTests();

  void onProfileTap() {
    Get.find<MainController>().goToProfile();
  }

  void onNotificationsTap() {
    if (!_auth.hasAccount) {
      AuthNavigation.toLogin();
      return;
    }
    Get.toNamed(AppRoutes.notifications);
  }

  void onPrimaryCta() => onContinueTopic();

  void onCheckReadiness() => Get.toNamed(AppRoutes.mockExam);

  void onContinueTopic() {
    final card = _continueCard;
    if (card != null && _isUsableContinueCard(card)) {
      final title = continueTopic?.title ?? card.title;
      final mode = _modeForFormat(card.format);
      if (card.isInProgress && card.attemptId != null) {
        _openSession(TestSessionArgs(
          topicId: card.topicId ?? card.quizId ?? card.attemptId!,
          topicTitle: title,
          mode: mode,
          attemptId: card.attemptId,
          quizId: card.quizId,
          subjectId: card.subjectId,
        ));
        return;
      }
      if (card.quizId != null) {
        _openSession(TestSessionArgs(
          topicId: card.topicId ?? card.quizId!,
          topicTitle: title,
          mode: mode,
          quizId: card.quizId,
          subjectId: card.subjectId,
        ));
        return;
      }
    }

    final nextPlanItem = _planItems.firstWhereOrNull((i) => !i.done);
    if (nextPlanItem != null) {
      _startPlanItem(nextPlanItem);
      return;
    }

    onAllTests();
  }

  void onWeakTopicTap(WeakTopicModel topic) => _openWeakTopic(topic);

  void onPracticeWeakTopics() {
    final weak = weakTopics;
    if (weak.isEmpty) {
      onAllTests();
      return;
    }
    _openWeakTopic(weak.first);
  }

  void onAllTests() {
    if (Get.isRegistered<MainController>()) {
      Get.find<MainController>().goToSubjects();
      return;
    }
    Get.toNamed(AppRoutes.subjects);
  }

  void onTodayGoalTap() {
    if (todayMainGoal.completed) return;
    onPrimaryCta();
  }

  /// Persists the user's target to the server, then refreshes the adaptive
  /// exam-prep schedule calculated from that target.
  Future<bool> saveExamGoal({
    required DateTime examDate,
    required int targetScorePct,
  }) async {
    if (!_auth.hasAccount || isSavingExamGoal.value) return false;
    isSavingExamGoal.value = true;
    try {
      await _prep.save(
        _prep.profile.value.copyWith(
          examDateIso: formatApiDate(examDate),
          targetScore: targetScorePct.clamp(1, 100),
          setupCompleted: true,
        ),
      );
      await Future.wait([_prep.syncRemote(), _home.refreshHome()]);
      return true;
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
      return false;
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
      return false;
    } finally {
      isSavingExamGoal.value = false;
    }
  }

  void _startPlanItem(PlanItem item) {
    final title =
        item.title.isNotEmpty ? item.title : 'home_cta_daily_practice'.tr;
    switch (item.type) {
      case 'MISTAKE_REPLAY':
      case 'REVIEW_DUE':
        _openSession(TestSessionArgs(
          topicId: item.topicId ?? item.subjectId ?? 'mistakes',
          topicTitle: title,
          mode: SessionMode.mistakesReview,
          review: ReviewKind.mistakes,
          subjectId: item.subjectId,
        ));
        return;
      case 'SUBJECT_MOCK':
      case 'GENERAL_MOCK':
        if (item.quizId == null) {
          Get.toNamed(AppRoutes.mockExam);
          return;
        }
        _openSession(TestSessionArgs(
          topicId: item.quizId!,
          topicTitle: title,
          mode: SessionMode.mockExam,
          quizId: item.quizId,
          subjectId: item.subjectId,
        ));
        return;
      case 'WEAK_TOPIC_QUIZ':
        if (item.quizId == null) {
          _openSession(TestSessionArgs(
            topicId: item.topicId ?? item.subjectId ?? 'weak_topics',
            topicTitle: title,
            mode: SessionMode.practice,
            review: ReviewKind.weakTopics,
            subjectId: item.subjectId,
          ));
          return;
        }
        _openSession(TestSessionArgs(
          topicId: item.topicId ?? item.quizId!,
          topicTitle: title,
          mode: SessionMode.practice,
          quizId: item.quizId,
          subjectId: item.subjectId,
        ));
        return;
      default:
        if (item.quizId == null) {
          onAllTests();
          return;
        }
        _openSession(TestSessionArgs(
          topicId: item.topicId ?? item.quizId!,
          topicTitle: title,
          mode: SessionMode.practice,
          quizId: item.quizId,
          subjectId: item.subjectId,
        ));
    }
  }

  /// Recommendation → first unfinished accessible topic quiz, else a
  /// server-built weak-topic review.
  Future<void> _openWeakTopic(WeakTopicModel topic) async {
    final subjectId = prediction?.recommendations
        .firstWhereOrNull((r) => r.topicId == topic.id)
        ?.subjectId;

    CatalogQuiz? quiz;
    try {
      final quizzes = await _catalog.loadQuizzes(topic.id);
      final playable = quizzes
          .where((q) => q.accessible && q.format == QuizFormats.topicQuiz)
          .toList();
      quiz =
          playable.firstWhereOrNull((q) => _progress.bestScoreFor(q.id) < 70) ??
              playable.firstOrNull;
    } catch (_) {
      quiz = null;
    }

    if (quiz != null) {
      _openSession(TestSessionArgs(
        topicId: topic.id,
        topicTitle: quiz.title.isNotEmpty
            ? '${topic.title} · ${quiz.title}'
            : topic.title,
        mode: SessionMode.practice,
        quizId: quiz.id,
        subjectId: subjectId,
      ));
      return;
    }

    _openSession(TestSessionArgs(
      topicId: topic.id,
      topicTitle: topic.title,
      mode: SessionMode.practice,
      review: ReviewKind.weakTopics,
      subjectId: subjectId,
    ));
  }

  void _openSession(TestSessionArgs args) {
    Get.toNamed(AppRoutes.testSession, arguments: args);
  }

  SessionMode _modeForFormat(String? format) {
    return format == QuizFormats.subjectMock ||
            format == QuizFormats.generalMock
        ? SessionMode.mockExam
        : SessionMode.practice;
  }

  String _subjectCode(String? subjectId) =>
      _catalog.subjectById(subjectId)?.code.toLowerCase() ?? '';

  String _subjectLabel(String? subjectId) {
    final name = _catalog.subjectById(subjectId)?.name;
    if (name != null && name.trim().isNotEmpty) return name;
    final code = _subjectCode(subjectId);
    if (code.contains('inf')) return 'test_category_informatics'.tr;
    if (code.contains('eng')) return 'home_subject_english'.tr;
    return 'test_category_logic'.tr;
  }

  Color _subjectColor(String? subjectId) {
    final code = _subjectCode(subjectId);
    if (code.contains('inf')) return AppColors.skyDark;
    if (code.contains('eng')) return AppColors.secondary;
    return AppColors.primary;
  }

  IconData _subjectIcon(String? subjectId) {
    final code = _subjectCode(subjectId);
    if (code.contains('inf')) return AppIcons.code;
    if (code.contains('eng')) return AppIcons.translate;
    return AppIcons.logic;
  }
}
