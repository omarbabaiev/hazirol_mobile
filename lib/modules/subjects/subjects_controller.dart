import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/mock/test_mock_data.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/data/models/test_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/modules/store/paywall_sheet.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_models.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

class SubjectsController extends GetxController {
  final SubscriptionService _subscription = Get.find<SubscriptionService>();
  final UserProgressService _progress = Get.find<UserProgressService>();

  final selectedSubjectId = 'logic'.obs;
  final selectedTopicId = RxnString();
  final expandedQuizId = RxnString();
  final searchQuery = ''.obs;
  final isSearchOpen = false.obs;
  String? pendingTopicId;

  List<SubjectsSubjectItem> get subjects {
    _progress.progress.value;
    _subscription.state.value;

    return [
      _buildSubject(
        id: 'logic',
        titleKey: 'test_category_logic',
        category: TestCategory.logic,
        subjectId: SubjectId.logic,
        accent: AppColors.primary,
        icon: AppIcons.logic,
      ),
      _buildEnglishSubject(),
      _buildSubject(
        id: 'informatics',
        titleKey: 'test_category_informatics',
        category: TestCategory.informatics,
        subjectId: SubjectId.informatics,
        accent: AppColors.skyDark,
        icon: AppIcons.code,
      ),
    ];
  }

  SubjectsSubjectItem get selectedSubject {
    return subjects.firstWhere(
      (s) => s.id == selectedSubjectId.value,
      orElse: () => subjects.first,
    );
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
    Get.toNamed(
      AppRoutes.subjectContent,
      arguments: subject.id,
    );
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

    if (topic.lockKind == SubjectsTopicLock.starGate) {
      SnackbarHelper.showInfo(
        topic.title,
        'subjects_star_gate_hint'.tr,
      );
      return;
    }

    if (topic.isLocked) {
      final subjectId = _subjectIdFor(selectedSubject.id);
      if (subjectId != null) {
        showPaywallSheet(
          reason: PaywallReason.lockedTopic,
          subject: subjectId,
          topicId: topic.id,
        );
      }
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

  SubjectId? _subjectIdFor(String id) => SubjectIdX.tryParse(id);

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
      if (topic.lockKind == SubjectsTopicLock.starGate) {
        SnackbarHelper.showInfo(
          topic.title,
          'subjects_star_gate_hint'.tr,
        );
        return;
      }
      final subjectId = _subjectIdFor(selectedSubject.id);
      if (subjectId != null) {
        await showPaywallSheet(
          reason: PaywallReason.lockedTopic,
          subject: subjectId,
          topicId: topic.id,
        );
      }
      return;
    }

    Get.toNamed(
      AppRoutes.testSession,
      arguments: TestSessionArgs(
        topicId: quiz.id,
        topicTitle: '${topic.title} · ${quiz.title}',
        mode: SessionMode.practice,
      ),
    );
  }

  SubjectsSubjectItem _buildSubject({
    required String id,
    required String titleKey,
    required TestCategory category,
    required SubjectId subjectId,
    required Color accent,
    required IconData icon,
  }) {
    final topics = _topicsFor(category, subjectId, accent);
    return _composeSubject(
      id: id,
      title: titleKey.tr,
      percent: _categoryPercent(category),
      accent: accent,
      icon: icon,
      topics: topics,
    );
  }

  SubjectsSubjectItem _buildEnglishSubject() {
    final topics = _englishTopics();
    return _composeSubject(
      id: 'english',
      title: 'home_subject_english'.tr,
      percent: 42,
      accent: AppColors.secondary,
      icon: AppIcons.translate,
      topics: topics,
    );
  }

  SubjectsSubjectItem _composeSubject({
    required String id,
    required String title,
    required int percent,
    required Color accent,
    required IconData icon,
    required List<SubjectsTopicItem> topics,
  }) {
    final allQuizzes = topics.expand((t) => t.quizzes).toList();
    final completed =
        allQuizzes.where((q) => q.status == SubjectsQuizStatus.completed).length;
    return SubjectsSubjectItem(
      id: id,
      title: title,
      percent: percent,
      accentColor: accent,
      icon: icon,
      topics: topics,
      completedQuizCount: completed,
      totalQuizCount: allQuizzes.length,
      nextTopic: _nextTopicFor(topics),
      stars: SubjectsVisuals.subjectStarsFromTopics(topics),
    );
  }

  SubjectsNextTopic? _nextTopicFor(List<SubjectsTopicItem> topics) {
    for (final topic in topics) {
      if (topic.isLocked || topic.comingSoon) continue;
      if (!topic.hasStar ||
          topic.percent < SubjectsVisuals.completionThreshold ||
          topic.quizzes.any((q) => q.status != SubjectsQuizStatus.completed)) {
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

  SubjectsQuizItem _quizItem({
    required String id,
    required String title,
    required int index,
    required int questionCount,
    required int percent,
    required bool locked,
  }) {
    final attempt = _progress.lastAttemptFor(id);
    final stars = _starsForQuiz(id, percent);
    return SubjectsQuizItem(
      id: id,
      title: title,
      index: index,
      questionCount: questionCount,
      percent: percent,
      bestStars: stars,
      isLocked: locked,
      status: SubjectsVisuals.statusForPercent(percent),
      lastCorrect: attempt?.correctCount,
      lastWrong: attempt?.wrongCount,
      lastDurationSeconds: attempt?.durationSeconds,
      lastSolvedAt: attempt?.solvedAt,
    );
  }

  int _starsForQuiz(String quizId, int percent) {
    return _progress.bestStarsFor(quizId);
  }

  int _quizMastery(TestQuizModel quiz) {
    final best = _progress.bestScoreFor(quiz.id);
    if (best > 0) return best;
    return 0;
  }

  int _topicMastery(TestTopicModel topic) {
    if (topic.quizzes.isEmpty) return 0;
    final scores = topic.quizzes.map(_quizMastery).toList();
    final played = scores.where((s) => s > 0).toList();
    if (played.isNotEmpty) {
      return played.reduce((a, b) => a + b) ~/ played.length;
    }
    if (topic.isCompleted) return topic.bestScore ?? 100;
    if (topic.status == TestTopicStatus.inProgress) {
      return topic.progressPercent ?? topic.bestScore ?? 0;
    }
    return topic.bestScore ?? 0;
  }

  int _topicBestStars(List<SubjectsQuizItem> quizzes, int masteryPercent) {
    var best = 0;
    for (final quiz in quizzes) {
      if (quiz.bestStars > best) best = quiz.bestStars;
    }
    return best;
  }

  SubjectsTopicLock _lockKind({
    required bool premiumLocked,
    required bool starLocked,
  }) {
    if (starLocked) return SubjectsTopicLock.starGate;
    if (premiumLocked) return SubjectsTopicLock.premium;
    return SubjectsTopicLock.none;
  }

  int _answeredQuestions(List<SubjectsQuizItem> quizzes) {
    var answered = 0;
    for (final quiz in quizzes) {
      if (quiz.percent <= 0) continue;
      answered += (quiz.questionCount * quiz.percent / 100).round();
    }
    return answered;
  }

  int _categoryPercent(TestCategory category) {
    final topics =
        TestMockData.course.topics.where((t) => t.category == category);
    if (topics.isEmpty) return 0;
    final total =
        topics.fold<int>(0, (sum, topic) => sum + _topicMastery(topic));
    return total ~/ topics.length;
  }

  List<SubjectsTopicItem> _topicsFor(
    TestCategory category,
    SubjectId subjectId,
    Color accent,
  ) {
    final topics = TestMockData.course.topics
        .where((t) => t.category == category)
        .toList();

    final built = <SubjectsTopicItem>[];
    for (var i = 0; i < topics.length; i++) {
      final topic = topics[i];
      final percent = _topicMastery(topic);
      final premiumLocked = !_subscription.canAccessTopic(
        subject: subjectId,
        topicIndexZeroBased: i,
        topicId: topic.id,
      );
      final starLocked = i > 0 && !built[i - 1].hasStar;
      final lockKind = _lockKind(
        premiumLocked: premiumLocked,
        starLocked: starLocked,
      );
      final locked = lockKind != SubjectsTopicLock.none;

      final quizzes = List.generate(topic.quizzes.length, (qi) {
        final quiz = topic.quizzes[qi];
        return _quizItem(
          id: quiz.id,
          title: quiz.title,
          index: qi + 1,
          questionCount: quiz.questionCount,
          percent: _quizMastery(quiz),
          locked: locked,
        );
      });

      built.add(
        SubjectsTopicItem(
          id: topic.id,
          title: topic.title,
          index: i + 1,
          percent: percent,
          quizCount: topic.quizCount,
          totalQuestions: topic.questionCount,
          answeredQuestions: _answeredQuestions(quizzes),
          icon:
              SubjectsVisuals.topicIcons[i % SubjectsVisuals.topicIcons.length],
          accent: accent,
          isLocked: locked,
          lockKind: lockKind,
          bestStars: _topicBestStars(quizzes, percent),
          quizzes: quizzes,
        ),
      );
    }
    return built;
  }

  List<SubjectsTopicItem> _englishTopics() {
    const titles = [
      'Feil zamanları',
      'Lüğət',
      'Oxu mətni',
      'Qrammatika',
      'Yazı',
    ];
    const percents = [80, 55, 40, 30, 15];
    final built = <SubjectsTopicItem>[];
    for (var i = 0; i < titles.length; i++) {
      final premiumLocked = !_subscription.canAccessTopic(
        subject: SubjectId.english,
        topicIndexZeroBased: i,
        topicId: 'english_$i',
      );
      final starLocked = i > 0 && !built[i - 1].hasStar;
      final lockKind = _lockKind(
        premiumLocked: premiumLocked,
        starLocked: starLocked,
      );
      final locked = lockKind != SubjectsTopicLock.none;
      final quizzes = [
        _quizItem(
          id: 'english_${i}_q1',
          title: '${titles[i]} 1',
          index: 1,
          questionCount: 10,
          percent: percents[i],
          locked: locked,
        ),
        _quizItem(
          id: 'english_${i}_q2',
          title: '${titles[i]} 2',
          index: 2,
          questionCount: 10,
          percent: (percents[i] * 0.8).round(),
          locked: locked,
        ),
      ];
      built.add(
        SubjectsTopicItem(
          id: 'english_$i',
          title: titles[i],
          index: i + 1,
          percent: percents[i],
          quizCount: 2,
          totalQuestions: 20,
          answeredQuestions: _answeredQuestions(quizzes),
          icon:
              SubjectsVisuals.topicIcons[i % SubjectsVisuals.topicIcons.length],
          accent: AppColors.secondary,
          isLocked: locked,
          lockKind: lockKind,
          bestStars: _topicBestStars(quizzes, percents[i]),
          quizzes: quizzes,
        ),
      );
    }
    return built;
  }
}
