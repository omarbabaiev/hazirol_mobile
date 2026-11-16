import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/auth_navigation.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/quiz_stars.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/catalog_models.dart';
import 'package:hazirol_mobile/data/models/entitlement_models.dart';
import 'package:hazirol_mobile/data/models/progress_api_models.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/modules/store/paywall_sheet.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_models.dart';
import 'package:hazirol_mobile/services/catalog_service.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

class SubjectsController extends GetxController {
  final SubscriptionService _subscription = Get.find<SubscriptionService>();
  final UserProgressService _progress = Get.find<UserProgressService>();
  final CatalogService _catalog = Get.find<CatalogService>();

  final selectedSubjectId = ''.obs;
  final selectedTopicId = RxnString();
  final expandedQuizId = RxnString();
  final searchQuery = ''.obs;
  final isSearchOpen = false.obs;
  final isLoading = false.obs;
  final isTopicsLoading = false.obs;
  final catalogVersion = 0.obs;
  String? pendingTopicId;

  List<CatalogSubject> _subjects = const [];
  final Map<String, List<CatalogTopic>> _topics = {};
  final Map<String, List<CatalogQuiz>> _quizzes = {};
  final Map<String, List<TopicProgressApi>> _topicProgress = {};
  final Set<String> _topicsLoadedFor = {};

  bool get hasRemoteCatalog => _subjects.isNotEmpty;

  /// Catalog is auth-only; guests get a login prompt instead of data.
  bool get requiresLogin => !_catalog.canUseRemote;

  @override
  void onInit() {
    super.onInit();
    ever<EntitlementSummary>(_subscription.access, (_) => _onAccessChanged());
    debounce<ProgressOverview>(
      _progress.overview,
      (_) => _reloadTopicProgress(),
      time: const Duration(milliseconds: 400),
    );
    loadSubjects();
  }

  /// Subjects tab: `GET /catalog/subjects` + per-subject topic progress.
  Future<void> loadSubjects({bool force = false}) async {
    if (requiresLogin) {
      _clearAll();
      return;
    }
    if (_subjects.isNotEmpty && !force) return;
    if (isLoading.value && !force) return;

    isLoading.value = true;
    try {
      final subjects = await _catalog.loadSubjects(force: force);
      _subjects = [...subjects]..sort((a, b) => a.ordinal.compareTo(b.ordinal));
      if (selectedSubjectId.value.isEmpty && _subjects.isNotEmpty) {
        selectedSubjectId.value = _subjects.first.id;
      }
      await _reloadTopicProgress();
      catalogVersion.value++;
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      // Keep last known subjects.
    } finally {
      isLoading.value = false;
    }
  }

  /// Pull-to-refresh: subjects + clear cached topics so detail reloads.
  Future<void> refreshSubjects() async {
    _topicsLoadedFor.clear();
    _topics.clear();
    _quizzes.clear();
    await loadSubjects(force: true);
  }

  Future<void> refreshSelectedSubject() {
    return loadSubjectTopics(selectedSubjectId.value, force: true);
  }

  /// Subject detail: topics (+ quizzes + topic progress) for one fənn only.
  Future<void> loadSubjectTopics(String subjectId, {bool force = false}) async {
    if (subjectId.isEmpty || requiresLogin) return;
    if (!force && _topicsLoadedFor.contains(subjectId)) return;
    if (isTopicsLoading.value) return;

    isTopicsLoading.value = true;
    try {
      final results = await Future.wait([
        _catalog.loadTopics(subjectId, force: force),
        _loadTopicProgress(subjectId),
      ]);
      final topics = [...results[0] as List<CatalogTopic>]
          .where((t) => t.subjectId.isEmpty || t.subjectId == subjectId)
          .toList()
        ..sort((a, b) => a.ordinal.compareTo(b.ordinal));

      final quizLists = await Future.wait(
        topics.map((topic) async {
          try {
            return await _catalog.loadQuizzes(topic.id, force: force);
          } catch (_) {
            return const <CatalogQuiz>[];
          }
        }),
      );

      for (var i = 0; i < topics.length; i++) {
        _quizzes[topics[i].id] = [...quizLists[i]]..sort(_compareQuizzes);
      }
      _topics[subjectId] = topics;
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      // Keep empty list for this subject.
    } finally {
      _topicsLoadedFor.add(subjectId);
      catalogVersion.value++;
      isTopicsLoading.value = false;
    }
  }

  Future<void> ensureSubjectTopics([String? subjectId]) async {
    if (_subjects.isEmpty) await loadSubjects();
    final id = subjectId ?? selectedSubjectId.value;
    return loadSubjectTopics(
      id.isNotEmpty ? id : (_subjects.isEmpty ? '' : _subjects.first.id),
    );
  }

  List<SubjectsSubjectItem> get subjects {
    _progress.progress.value;
    _progress.overview.value;
    _subscription.access.value;
    catalogVersion.value;

    return [for (final s in _subjects) _buildSubject(s)];
  }

  SubjectsSubjectItem get selectedSubject {
    final all = subjects;
    return all.firstWhereOrNull((s) => s.id == selectedSubjectId.value) ??
        (all.isNotEmpty
            ? all.first
            : const SubjectsSubjectItem(
                id: '',
                title: '',
                percent: 0,
                accentColor: AppColors.primary,
                icon: AppIcons.books,
              ));
  }

  SubjectsTopicItem? get selectedTopic {
    final id = selectedTopicId.value;
    if (id == null) return null;
    for (final topic in selectedSubject.topics) {
      if (topic.id == id) return topic;
    }
    return null;
  }

  List<SubjectsTopicItem> topicsForQuery(SubjectsSubjectItem subject) {
    final query = searchQuery.value.trim().toLowerCase();
    final topics = subject.topics;
    if (query.isEmpty) return topics;
    return topics
        .where(
          (t) =>
              t.title.toLowerCase().contains(query) ||
              '${t.index}'.contains(query) ||
              t.quizzes.any((q) => q.title.toLowerCase().contains(query)),
        )
        .toList();
  }

  List<({SubjectsTopicItem topic, SubjectsQuizItem quiz})> quizzesForSubject(
    SubjectsSubjectItem subject,
  ) {
    final query = searchQuery.value.trim().toLowerCase();
    final out = <({SubjectsTopicItem topic, SubjectsQuizItem quiz})>[];
    for (final topic in subject.topics) {
      for (final quiz in topic.quizzes) {
        if (query.isNotEmpty &&
            !quiz.title.toLowerCase().contains(query) &&
            !topic.title.toLowerCase().contains(query)) {
          continue;
        }
        out.add((topic: topic, quiz: quiz));
      }
    }
    return out;
  }

  SubjectsTopicItem? topicForQuiz(SubjectsQuizItem quiz) {
    for (final topic in selectedSubject.topics) {
      if (topic.quizzes.any((q) => q.id == quiz.id)) return topic;
    }
    return null;
  }

  void selectSubject(SubjectsSubjectItem subject) {
    HapticHelper.selection();
    selectedSubjectId.value = subject.id;
    selectedTopicId.value = null;
    expandedQuizId.value = null;
  }

  void openLogin() {
    HapticHelper.selection();
    AuthNavigation.toLogin();
  }

  void openSubject(SubjectsSubjectItem subject) {
    HapticHelper.selection();
    if (subject.comingSoon) {
      SnackbarHelper.showInfo(
        subject.title,
        subject.lockReason ?? 'feature_coming_soon'.tr,
      );
      return;
    }

    selectedSubjectId.value = subject.id;
    selectedTopicId.value = null;
    expandedQuizId.value = null;
    searchQuery.value = '';
    isSearchOpen.value = false;
    Get.toNamed(AppRoutes.subjectContent, arguments: subject.id);
  }

  void openNextTopic(SubjectsSubjectItem subject) {
    HapticHelper.selection();
    if (subject.comingSoon) {
      SnackbarHelper.showInfo(
        subject.title,
        subject.lockReason ?? 'feature_coming_soon'.tr,
      );
      return;
    }

    final next = subject.nextTopic;
    selectedSubjectId.value = subject.id;
    selectedTopicId.value = null;
    expandedQuizId.value = null;
    searchQuery.value = '';
    isSearchOpen.value = false;
    pendingTopicId = next?.id;

    Get.toNamed(AppRoutes.subjectContent, arguments: subject.id);
  }

  void consumePendingTopic() {
    final id = pendingTopicId;
    pendingTopicId = null;
    if (id == null) return;
    final topic = selectedSubject.topics.firstWhereOrNull((t) => t.id == id);
    if (topic != null) openTopic(topic);
  }

  void openTopic(SubjectsTopicItem topic) {
    HapticHelper.light();
    if (topic.comingSoon || selectedSubject.comingSoon) {
      SnackbarHelper.showInfo(
        selectedSubject.title,
        selectedSubject.lockReason ?? 'feature_coming_soon'.tr,
      );
      return;
    }

    if (topic.isLocked) {
      _showPaywall(topicId: topic.id, decision: topic.paywall);
      return;
    }

    selectedTopicId.value = topic.id;
    expandedQuizId.value = null;
    Get.toNamed(AppRoutes.topicContent, arguments: topic.id);
  }

  void closeTopic() {
    HapticHelper.selection();
    selectedTopicId.value = null;
    expandedQuizId.value = null;
  }

  void toggleQuizExpand(SubjectsQuizItem quiz) {
    HapticHelper.selection();
    if (expandedQuizId.value == quiz.id) {
      expandedQuizId.value = null;
    } else {
      expandedQuizId.value = quiz.id;
    }
  }

  void toggleSearch() {
    isSearchOpen.value = !isSearchOpen.value;
    if (!isSearchOpen.value) searchQuery.value = '';
  }

  void onSearchChanged(String value) => searchQuery.value = value;

  Future<void> onQuizTap(SubjectsQuizItem quiz) async {
    HapticHelper.light();
    final topic = selectedTopic ?? topicForQuiz(quiz);
    if (topic == null) return;

    if (quiz.comingSoon || topic.comingSoon || selectedSubject.comingSoon) {
      SnackbarHelper.showInfo(
        selectedSubject.title,
        selectedSubject.lockReason ?? 'feature_coming_soon'.tr,
      );
      return;
    }

    if (quiz.isLocked || topic.isLocked) {
      await _showPaywall(
        topicId: topic.id,
        decision: quiz.paywall ?? topic.paywall,
      );
      return;
    }

    Get.toNamed(
      AppRoutes.testSession,
      arguments: TestSessionArgs(
        topicId: topic.id,
        quizId: quiz.id,
        topicTitle: '${topic.title} · ${quiz.title}',
        mode: SessionMode.practice,
        subjectId: selectedSubject.id.isEmpty ? null : selectedSubject.id,
      ),
    );
  }

  Future<void> _showPaywall({
    required String topicId,
    PaywallDecision? decision,
  }) {
    return showPaywallSheet(
      reason: PaywallReasonApi.fromApi(decision?.reason),
      subject: SubjectIdX.fromCode(selectedSubject.code),
      topicId: topicId,
      decision: decision,
    );
  }

  void _clearAll() {
    _subjects = const [];
    _topics.clear();
    _quizzes.clear();
    _topicProgress.clear();
    _topicsLoadedFor.clear();
    catalogVersion.value++;
  }

  /// Plan / promo / purchase changed → backend `accessible` flags may differ.
  void _onAccessChanged() {
    if (_topicsLoadedFor.isEmpty) return;
    _topicsLoadedFor.clear();
    final current = selectedSubjectId.value;
    if (current.isNotEmpty) loadSubjectTopics(current, force: true);
  }

  Future<List<TopicProgressApi>> _loadTopicProgress(String subjectId) async {
    try {
      final list = await _progress.loadSubjectTopicProgress(subjectId);
      _topicProgress[subjectId] = list;
      return list;
    } catch (_) {
      return _topicProgress[subjectId] ?? const [];
    }
  }

  Future<void> _reloadTopicProgress() async {
    if (requiresLogin || _subjects.isEmpty) return;
    await Future.wait(_subjects.map((s) => _loadTopicProgress(s.id)));
    catalogVersion.value++;
  }

  static int _compareQuizzes(CatalogQuiz a, CatalogQuiz b) {
    final byVariant = a.variantOrdinal.compareTo(b.variantOrdinal);
    return byVariant != 0 ? byVariant : a.ordinal.compareTo(b.ordinal);
  }

  static ({Color accent, IconData icon, String labelKey}) _visualsFor(
    SubjectId? id,
  ) {
    return switch (id) {
      SubjectId.logic => (
          accent: AppColors.primary,
          icon: AppIcons.logic,
          labelKey: 'test_category_logic',
        ),
      SubjectId.informatics => (
          accent: AppColors.skyDark,
          icon: AppIcons.code,
          labelKey: 'test_category_informatics',
        ),
      SubjectId.english => (
          accent: AppColors.secondary,
          icon: AppIcons.translate,
          labelKey: 'home_subject_english',
        ),
      null => (
          accent: AppColors.primary,
          icon: AppIcons.books,
          labelKey: '',
        ),
    };
  }

  SubjectsSubjectItem _buildSubject(CatalogSubject subject) {
    final visuals = _visualsFor(SubjectIdX.fromCode(subject.code));
    final topicsLoaded = _topicsLoadedFor.contains(subject.id);
    final topics = topicsLoaded
        ? _topicsFor(subject.id, visuals.accent)
        : const <SubjectsTopicItem>[];
    final progressList = _topicProgress[subject.id];
    final overview = _progress.overview.value.subject(subject.id);

    final title = subject.name.isNotEmpty
        ? subject.name
        : (visuals.labelKey.isNotEmpty ? visuals.labelKey.tr : subject.code);

    final totalTopics = overview?.totalTopics ??
        (topicsLoaded ? topics.length : progressList?.length ?? 0);
    final completedTopics = overview?.completedTopics ??
        (topicsLoaded
            ? topics.where((t) => t.completed).length
            : progressList?.where((t) => t.completed).length ?? 0);

    // List-card play-ring: only backend progress is shown.  A decorative
    // fallback here made untouched subjects look partially completed.
    final int percent;
    final int stars;
    final apiPct = overview?.progressPct;
    if (apiPct != null) {
      percent = apiPct.clamp(0, 100);
      stars = topics.isNotEmpty
          ? SubjectsVisuals.subjectStarsFromTopicStars(
              topics.map((t) => t.bestStars),
            )
          : progressList != null && progressList.isNotEmpty
              ? SubjectsVisuals.subjectStarsFromTopicStars(
                  progressList.map(_starsFromTopicProgress),
                )
              : 0;
    } else if (topics.isNotEmpty) {
      percent = topics.fold<int>(0, (s, t) => s + t.percent) ~/ topics.length;
      stars = SubjectsVisuals.subjectStarsFromTopicStars(
        topics.map((t) => t.bestStars),
      );
    } else if (progressList != null && progressList.isNotEmpty) {
      percent = progressList.fold<int>(
            0,
            (s, t) => s + (t.bestQuizScorePct ?? 0).round(),
          ) ~/
          progressList.length;
      stars = SubjectsVisuals.subjectStarsFromTopicStars(
        progressList.map(_starsFromTopicProgress),
      );
    } else if (overview != null && totalTopics > 0) {
      percent = ((completedTopics * 100) / totalTopics).round().clamp(0, 100);
      stars = 0;
    } else {
      percent = 0;
      stars = 0;
    }

    final noTopics = totalTopics == 0 &&
        progressList != null &&
        progressList.isEmpty &&
        (!topicsLoaded || topics.isEmpty);

    final allQuizzes = topics.expand((t) => t.quizzes).toList();
    return SubjectsSubjectItem(
      id: subject.id,
      code: subject.code,
      title: title,
      percent: percent.clamp(0, 100),
      accentColor: visuals.accent,
      icon: visuals.icon,
      topics: topics,
      completedQuizCount: allQuizzes
          .where((q) => q.status == SubjectsQuizStatus.completed)
          .length,
      totalQuizCount: allQuizzes.length,
      nextTopic: _nextTopicFor(topics),
      stars: stars,
      comingSoon: noTopics,
      lockReason: noTopics ? 'feature_coming_soon'.tr : null,
      completedTopicCount: completedTopics,
      totalTopicCount: totalTopics,
    );
  }

  int _starsFromTopicProgress(TopicProgressApi? tp) {
    final best = tp?.bestQuizScorePct;
    if (tp == null || best == null || tp.quizAttempts <= 0) return 0;
    return QuizStars.fromScore(best.round());
  }

  SubjectsNextTopic? _nextTopicFor(List<SubjectsTopicItem> topics) {
    for (final topic in topics) {
      if (topic.isLocked || topic.comingSoon) continue;
      if (!topic.completed) {
        return SubjectsNextTopic(id: topic.id, title: topic.title);
      }
    }
    for (final topic in topics) {
      if (!topic.isLocked && !topic.comingSoon) {
        return SubjectsNextTopic(id: topic.id, title: topic.title);
      }
    }
    return null;
  }

  SubjectsQuizItem _quizItem(
    CatalogQuiz quiz, {
    required int index,
    required bool topicLocked,
  }) {
    final attempt = _progress.lastAttemptFor(quiz.id);
    final percent = _progress.bestScoreFor(quiz.id);
    return SubjectsQuizItem(
      id: quiz.id,
      title: quiz.title.isNotEmpty ? quiz.title : '#$index',
      index: index,
      questionCount: quiz.questionCount,
      percent: percent,
      bestStars: _progress.bestStarsFor(quiz.id),
      isLocked: topicLocked || !quiz.accessible,
      paywall: quiz.paywall,
      status: SubjectsVisuals.statusForPercent(percent),
      lastCorrect: attempt?.correctCount,
      lastWrong: attempt?.wrongCount,
      lastDurationSeconds: attempt?.durationSeconds,
      lastSolvedAt: attempt?.solvedAt,
    );
  }

  List<SubjectsTopicItem> _topicsFor(String subjectId, Color accent) {
    final topics = _topics[subjectId] ?? const <CatalogTopic>[];
    final built = <SubjectsTopicItem>[];
    for (var i = 0; i < topics.length; i++) {
      final topic = topics[i];
      final locked = !topic.accessible;
      final tp = _progress.topicProgressFor(topic.id);
      final catalogQuizzes = _quizzes[topic.id] ?? const <CatalogQuiz>[];

      final quizzes = [
        for (var qi = 0; qi < catalogQuizzes.length; qi++)
          _quizItem(catalogQuizzes[qi], index: qi + 1, topicLocked: locked),
      ];

      final played = quizzes.where((q) => q.percent > 0).toList();
      final percent = tp?.bestQuizScorePct?.round() ??
          (played.isEmpty
              ? 0
              : played.fold<int>(0, (s, q) => s + q.percent) ~/ played.length);

      var stars = _starsFromTopicProgress(tp);
      for (final q in quizzes) {
        if (q.bestStars > stars) stars = q.bestStars;
      }

      built.add(
        SubjectsTopicItem(
          id: topic.id,
          title: topic.name,
          index: i + 1,
          percent: percent.clamp(0, 100),
          quizCount: quizzes.length,
          totalQuestions:
              catalogQuizzes.fold<int>(0, (s, q) => s + q.questionCount),
          answeredQuestions: tp?.answeredCount ??
              quizzes.fold<int>(0, (s, q) => s + q.answeredCount),
          icon:
              SubjectsVisuals.topicIcons[i % SubjectsVisuals.topicIcons.length],
          accent: accent,
          isLocked: locked,
          lockKind: locked ? SubjectsTopicLock.premium : SubjectsTopicLock.none,
          paywall: topic.paywall,
          bestStars: stars,
          completed: tp?.completed ?? false,
          quizzes: quizzes,
        ),
      );
    }
    return built;
  }
}
