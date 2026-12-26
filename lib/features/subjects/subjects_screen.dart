import 'package:hazirol_mobile/features/exams/exams_screen.dart';
import 'package:hazirol_mobile/features/shop/diamond_sheet.dart';
import 'package:hazirol_mobile/core/design_system/widgets/diamond_count.dart';
import 'package:hazirol_mobile/core/network/push_notifications.dart';
import 'package:hazirol_mobile/features/topics/path_rewards.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/features/subjects/subject_card.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/load_state_illustration.dart';
import 'package:hazirol_mobile/core/design_system/widgets/streak_chest.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/features/subjects/course_menu.dart';
import 'package:hazirol_mobile/features/subjects/home_quest_badges.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/data/api/api_progress_repository.dart';
import 'package:hazirol_mobile/data/api/api_quiz_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:hazirol_mobile/features/profile/profile_screen.dart';
import 'package:hazirol_mobile/data/models/exam_track.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/data/models/topic.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/energy/energy_art.dart';
import 'package:hazirol_mobile/features/energy/energy_screen.dart';
import 'package:hazirol_mobile/features/quiz/quiz_screen.dart';
import 'package:hazirol_mobile/features/streak/streak_screen.dart';
import 'package:hazirol_mobile/features/subjects/subjects_controller.dart';
import 'package:hazirol_mobile/features/subjects/unit_overview.dart';
import 'package:hazirol_mobile/features/topics/topics_controller.dart';
import 'package:hazirol_mobile/features/topics/topics_screen.dart';
import 'package:hazirol_mobile/features/topics/widgets/duo_path_decor.dart';
import 'package:hazirol_mobile/features/topics/widgets/quiz_picker_sheet.dart';
import 'package:hazirol_mobile/features/topics/widgets/topic_path_node.dart';

String _azUpper(String value) =>
    value.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();

enum _JumpDirection { none, up, down }

class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen>
    with PathRewards<SubjectsScreen> {
  @override
  PathController? get pathController => _controller;
  @override
  bool get pathVisible =>
      (AppShellScope.maybeOf(context)?.selectedIndex ?? 0) == 0;
  bool _insideTopics = false;
  SubjectsController? _controller;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();
  final GlobalKey _activeNodeAnchorKey = GlobalKey();
  final Map<String, GlobalKey> _unitAnchorKeys = {};

  int _visibleUnitIndex = 0;
  _JumpDirection _jumpDirection = _JumpDirection.none;
  String? _lockedTooltipTopicId;
  bool _isOpeningSheet = false;
  bool _syncScheduled = false;

  bool _userScrolling = false;
  bool _pendingScrollFeedback = false;

  @override
  void initState() {
    super.initState();
    PushNotificationCoordinator.studyRequested.addListener(_handleReminder);
  }

  void _handleReminder() {
    if (!PushNotificationCoordinator.studyRequested.value) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !PushNotificationCoordinator.studyRequested.value ||
          ModalRoute.of(context)?.isCurrent != true ||
          _controller!.isLoading) {
        return;
      }
      PushNotificationCoordinator.studyRequested.value = false;
      AppShellScope.maybeOf(context)?.selectTab(0);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _activeNodeAnchorKey.currentContext != null) {
          _scrollToKey(_activeNodeAnchorKey);
        }
      });
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _handleReminder();
    ModalRoute.isCurrentOf(context);
    AppShellScope.maybeOf(context);
    scheduleAutoRewards();
    if (_controller == null) {
      final deps = AppScope.of(context);
      _controller = SubjectsController(
        preferences: deps.studyPreferences,
        catalogRepository: deps.catalogRepository,
        progressRepository: deps.progressRepository,
        authRepository: deps.authRepository,
      )..addListener(_onControllerUpdated);
      _controller!.load();
    }
  }

  @override
  void dispose() {
    PushNotificationCoordinator.studyRequested.removeListener(_handleReminder);
    _scrollController.dispose();
    _controller
      ?..removeListener(_onControllerUpdated)
      ..dispose();
    super.dispose();
  }

  GlobalKey _keyForUnit(String subjectId) =>
      _unitAnchorKeys.putIfAbsent(subjectId, GlobalKey.new);

  void _onControllerUpdated() {
    _handleReminder();
    if (_controller!.isLoading && _controller!.subjects.isEmpty) {
      _visibleUnitIndex = 0;
      _lockedTooltipTopicId = null;
      _unitAnchorKeys.clear();
      if (_scrollController.hasClients) _scrollController.jumpTo(0);
    }
    if (_insideTopics) {
      _controller!.resetUnlocks();
    } else {
      scheduleAutoRewards();
    }
    _scheduleSync();
  }

  bool _onScroll(ScrollNotification event) {
    if (event.depth != 0 || event.metrics.axis != Axis.vertical) return false;
    if (event is ScrollStartNotification) {
      _userScrolling = event.dragDetails != null;
    } else if (event is ScrollUpdateNotification) {
      // Keep feedback through a fling, but skip automatic jumps and reloads.
      _userScrolling |= event.dragDetails != null;
      _pendingScrollFeedback = _userScrolling;
      _scheduleSync();
    } else if (event is ScrollEndNotification) {
      _userScrolling = false;
    }
    return false;
  }

  void _scheduleSync() {
    if (_syncScheduled || !mounted) return;
    _syncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      if (mounted) _syncScrollIndicators();
      _pendingScrollFeedback = false;
    });
  }

  void _syncScrollIndicators() {
    final controller = _controller;
    if (controller == null || controller.subjects.isEmpty) return;
    final viewportObj = _viewportKey.currentContext?.findRenderObject();
    if (viewportObj is! RenderBox || !viewportObj.hasSize) return;

    final viewportTop = viewportObj.localToGlobal(Offset.zero).dy;
    final viewportBottom = viewportTop + viewportObj.size.height;

    var nextUnit = 0;
    for (var i = 1; i < controller.subjects.length; i++) {
      final unitObj = _unitAnchorKeys[controller.subjects[i].id]
          ?.currentContext
          ?.findRenderObject();
      if (unitObj is RenderBox && unitObj.hasSize) {
        final unitTop = unitObj.localToGlobal(Offset.zero).dy;
        // A small dead band prevents repeated clicks at a boundary.
        final threshold = i <= _visibleUnitIndex ? 62 : 56;
        if (unitTop <= viewportTop + threshold) {
          nextUnit = i;
        }
      }
    }
    if (_scrollController.hasClients &&
        _scrollController.position.hasContentDimensions &&
        _scrollController.offset >=
            _scrollController.position.maxScrollExtent - 4 &&
        controller.subjects.length > 1) {
      final lastObj = _unitAnchorKeys[controller.subjects.last.id]
          ?.currentContext
          ?.findRenderObject();
      if (lastObj is RenderBox && lastObj.hasSize) {
        final lastTop = lastObj.localToGlobal(Offset.zero).dy;
        if (lastTop <= viewportTop + viewportObj.size.height * 0.45) {
          nextUnit = controller.subjects.length - 1;
        }
      }
    }

    var nextDirection = _JumpDirection.none;
    final activeObj = _activeNodeAnchorKey.currentContext?.findRenderObject();
    if (activeObj is RenderBox && activeObj.hasSize) {
      final activeTop = activeObj.localToGlobal(Offset.zero).dy;
      final activeBottom = activeTop + activeObj.size.height;
      if (activeBottom < viewportTop + 24) {
        nextDirection = _JumpDirection.up;
      } else if (activeTop > viewportBottom - 44) {
        nextDirection = _JumpDirection.down;
      }
    }

    if (_pendingScrollFeedback && nextUnit != _visibleUnitIndex) {
      AppHaptics.select();
    }
    if (nextUnit != _visibleUnitIndex || nextDirection != _jumpDirection) {
      setState(() {
        _visibleUnitIndex = nextUnit;
        _jumpDirection = nextDirection;
      });
    }
  }

  Future<void> _scrollToKey(GlobalKey key, {double alignment = 0.25}) async {
    final ctx = key.currentContext;
    if (ctx == null) return;
    AppHaptics.select();
    await Scrollable.ensureVisible(
      ctx,
      alignment: alignment,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _openTopics(Subject subject, {String? initialTopicId}) async {
    _insideTopics = true;
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TopicsScreen(
            subject: subject,
            initialTopicId: initialTopicId,
          ),
        ),
      );
    } finally {
      _insideTopics = false;
    }
  }

  Future<void> _openTopicQuizPicker(
    Subject subject,
    Topic topic,
    SubjectAccent accent,
    Rect anchor,
  ) async {
    if (_isOpeningSheet) return;
    _isOpeningSheet = true;
    if (_lockedTooltipTopicId != null) {
      setState(() => _lockedTooltipTopicId = null);
    }
    var launchedFromPreview = false;
    final selectedQuiz = await showQuizPickerSheet(
      anchor: anchor,
      context: context,
      topic: topic,
      accent: accent,
      onLaunch: (dialogContext, quiz) async {
        launchedFromPreview = true;
        await Navigator.of(dialogContext).pushReplacement(
          lessonFadeRoute(
            (_) => QuizScreen(
              quizId: quiz.id,
              topicId: topic.id,
              subject: subject,
              quizTitle: quiz.title,
            ),
          ),
        );
      },
    );
    _isOpeningSheet = false;
    if (launchedFromPreview || !mounted || selectedQuiz == null) return;
    if (!await ensureEnergyToStart(context)) return;
    if (!mounted) return;

    await Navigator.of(context).push(
      lessonFadeRoute(
        (_) => QuizScreen(
          quizId: selectedQuiz.id,
          topicId: topic.id,
          subject: subject,
          quizTitle: selectedQuiz.title,
        ),
      ),
    );
  }

  void _showUnitJumpSheet(
    BuildContext context,
    List<Subject> subjects,
    String? trackName,
  ) {
    final palette = context.palette;

    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.md,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: palette.borderStrong,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  trackName != null ? '$trackName bölmələri' : 'Bölmələr',
                  style: Theme.of(sheetContext).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.md),
                for (var i = 0; i < subjects.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.md),
                  SubjectCard(
                    unitNumber: i + 1,
                    subject: subjects[i],
                    selected: i == _visibleUnitIndex,
                    onTap: () async {
                      Navigator.of(sheetContext).pop();
                      if (i == 0) {
                        _scrollController.animateTo(
                          0,
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 340),
                          curve: Curves.easeOutCubic,
                        );
                      } else {
                        await _scrollToKey(
                          _keyForUnit(subjects[i].id),
                          alignment: 0.0,
                        );
                        if (mounted && _visibleUnitIndex != i) {
                          setState(() => _visibleUnitIndex = i);
                        }
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller!;
    final palette = context.palette;
    final deps = AppScope.of(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([
            controller,
            deps.authRepository.changes,
            deps.rewards,
            deps.energy,
          ]),
          builder: (context, _) {
            if (controller.isLoading) {
              return const IziSubjectsSkeleton();
            }

            final user = deps.authRepository.currentUser;
            final activeTrack = user != null
                ? deps.catalogRepository.trackById(user.activeTrackId)
                : null;
            final trackName = activeTrack?.name;
            final subjects = controller.subjects;
            final safeUnitIndex = subjects.isEmpty
                ? 0
                : _visibleUnitIndex.clamp(0, subjects.length - 1);
            final currentSubject =
                subjects.isEmpty ? null : subjects[safeUnitIndex];

            final bannerAccent = currentSubject != null
                ? palette.accentFor(currentSubject.accentKey)
                : palette.accentFor(activeTrack?.accentKey ?? 'logic');

            final progress = deps.progressRepository;
            final solved = controller.dailySolvedCount;
            final wallet = deps.rewards.state;
            final goal =
                wallet.goalFor(user?.dailyGoalQuestions ?? 10).clamp(1, 200);
            final hasGoalChest = deps.rewards is GoalRewardRepository;
            final goalReady =
                hasGoalChest && solved >= goal && !wallet.goalClaimed;

            final largeText = MediaQuery.textScalerOf(context).scale(16) > 20;
            final primaryActiveTopicId = controller.primaryActiveTopicId;
            if (subjects.isNotEmpty) _scheduleSync();

            return Column(
              children: [
                _DuoTopHeader(
                  activeTrack: activeTrack,
                  subjects: subjects,
                  onDetails: () =>
                      _showUnitJumpSheet(context, subjects, trackName),
                  onSubject: (subject) =>
                      _scrollToKey(_keyForUnit(subject.id), alignment: 0),
                  accent: bannerAccent,
                  eyebrow: currentSubject != null
                      ? 'BÖLMƏ ${safeUnitIndex + 1} · ${_azUpper(trackName ?? 'İZİ')}'
                      : _azUpper(trackName ?? 'İZİ'),
                  title: currentSubject?.name ??
                      (user != null ? 'Salam, ${user.displayName}!' : 'İzi'),
                  onBannerTap: currentSubject != null
                      ? () => _showUnitJumpSheet(context, subjects, trackName)
                      : null,
                  onNotesTap: currentSubject != null
                      ? () => showUnitOverview(
                            context,
                            subject: currentSubject,
                            unitNumber: safeUnitIndex + 1,
                            topics: controller.topicsFor(currentSubject.id),
                            onOpenMap: () => _openTopics(currentSubject),
                          )
                      : null,
                ),
                Expanded(
                  child: Stack(
                    key: _viewportKey,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: () {
                          if (_lockedTooltipTopicId != null) {
                            setState(() => _lockedTooltipTopicId = null);
                          }
                        },
                        child: NotificationListener<ScrollNotification>(
                          onNotification: _onScroll,
                          child: IziRefreshScrollView.single(
                            controller: _scrollController,
                            onRefresh: controller.load,
                            padding: EdgeInsets.fromLTRB(
                              largeText ? 70 : AppSpacing.lg,
                              AppSpacing.md,
                              AppSpacing.lg,
                              120,
                            ),
                            child: Column(
                              children: [
                                if (progress is LocalProgressRepository)
                                  _DueReviewCard(
                                    progress: progress,
                                    controller: controller,
                                    largeText: largeText,
                                  )
                                else if (progress is ApiProgressRepository &&
                                    (progress.notFixedMistakesCount > 0 ||
                                        progress.dueReviewsCount > 0) &&
                                    subjects.isNotEmpty)
                                  _ApiMistakeReviewCard(
                                    progress: progress,
                                    subject: subjects.first,
                                    largeText: largeText,
                                  ),
                                if (wallet.canRepair)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppSpacing.sm,
                                    ),
                                    child: TextButton.icon(
                                      onPressed: () => showStreakChest(context,
                                          repair: true),
                                      icon: const AppSvgIcon(
                                        AppIconAssets.streakFlame,
                                        size: 20,
                                      ),
                                      label: const Text(
                                          'Seriyanı bu gün bərpa et'),
                                    ),
                                  ),
                                if (subjects.isNotEmpty &&
                                    controller.errorMessage != null)
                                  Container(
                                    margin: const EdgeInsets.only(
                                      bottom: AppSpacing.md,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.md,
                                      vertical: AppSpacing.sm,
                                    ),
                                    decoration: BoxDecoration(
                                      color: palette.errorTint,
                                      borderRadius:
                                          BorderRadius.circular(AppRadius.md),
                                      border: Border.all(
                                        color: palette.error
                                            .withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            controller.errorMessage!,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                    color: palette.error),
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: controller.load,
                                          child: const Text('Yenidən'),
                                        ),
                                      ],
                                    ),
                                  ),
                                if (subjects.isEmpty)
                                  Center(
                                    child: Padding(
                                      padding: const EdgeInsets.only(
                                          top: AppSpacing.xxl),
                                      child: Column(
                                        children: [
                                          LoadStateIllustration(
                                            error: controller.loadError,
                                          ),
                                          if (controller.errorMessage !=
                                              null) ...[
                                            const SizedBox(
                                                height: AppSpacing.md),
                                            Text(
                                              controller.errorMessage!,
                                              textAlign: TextAlign.center,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyMedium
                                                  ?.copyWith(
                                                      color: palette.muted),
                                            ),
                                            const SizedBox(
                                                height: AppSpacing.md),
                                            TactileButton(
                                              label: 'Yenidən cəhd et',
                                              isExpanded: false,
                                              onPressed: controller.load,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  )
                                else
                                  for (var u = 0; u < subjects.length; u++)
                                    _UnitPathSection(
                                      anchorKey: _keyForUnit(subjects[u].id),
                                      unitIndex: u,
                                      subject: subjects[u],
                                      topics:
                                          controller.topicsFor(subjects[u].id),
                                      unitActiveTopicId: controller
                                          .activeTopicIdFor(subjects[u].id),
                                      primaryActiveTopicId:
                                          primaryActiveTopicId,
                                      activeNodeAnchorKey: _activeNodeAnchorKey,
                                      lockedTooltipTopicId:
                                          _lockedTooltipTopicId,
                                      onUnitHeaderTap: () =>
                                          _openTopics(subjects[u]),
                                      onTopicTap: (topic, isLocked, anchor) {
                                        if (isLocked) {
                                          setState(() {
                                            _lockedTooltipTopicId =
                                                _lockedTooltipTopicId ==
                                                        topic.id
                                                    ? null
                                                    : topic.id;
                                          });
                                          return;
                                        }
                                        _openTopicQuizPicker(
                                          subjects[u],
                                          topic,
                                          palette
                                              .accentFor(subjects[u].accentKey),
                                          anchor,
                                        );
                                      },
                                    ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (subjects.isNotEmpty)
                        Positioned(
                          top: 12,
                          left: 10,
                          child: HomeQuestBadges(
                            streakDays: wallet.streak,
                            dailySolved: solved,
                            dailyGoal: goal,
                            goalReady: goalReady,
                            onStreakTap: () => showStreakScreen(context),
                            onGoalTap: goalReady
                                ? () => showStreakChest(context, goal: true)
                                : () => AppShellScope.maybeOf(context)
                                    ?.selectTab(1),
                          ),
                        ),
                      if (subjects.isNotEmpty)
                        Positioned(
                          right: 16,
                          bottom: 16,
                          child: _JumpToActiveButton(
                            direction: _jumpDirection,
                            accent: bannerAccent,
                            onTap: () => _scrollToKey(_activeNodeAnchorKey),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ApiMistakeReviewCard extends StatelessWidget {
  const _ApiMistakeReviewCard({
    required this.progress,
    required this.subject,
    required this.largeText,
  });

  final ApiProgressRepository progress;
  final Subject subject;
  final bool largeText;

  @override
  Widget build(BuildContext context) {
    final quizRepo = AppScope.of(context).quizRepository;
    if (quizRepo is! ApiQuizRepository) return const SizedBox.shrink();
    final palette = context.palette;
    final accent = palette.accentFor(subject.accentKey);
    final count = progress.dueReviewsCount > 0
        ? progress.dueReviewsCount
        : progress.notFixedMistakesCount;
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(left: largeText ? 0 : 58, bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        color: accent.tint(palette.brightness),
        border: Border.all(color: palette.border, width: 1.5),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Səhv təkrarı',
                style: Theme.of(context).textTheme.titleMedium),
            Text('$count sual təkrar gözləyir'),
          ]),
          TactileButton(
            label: 'Təkrarla',
            isExpanded: false,
            height: 48,
            backgroundColor: accent.primary,
            shadowColor: accent.shadow,
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => QuizScreen(
                quizId: 'mistake_replay',
                topicId: '',
                subject: subject,
                quizTitle: 'Səhv təkrarı',
                isSpacedReview: true,
                sessionLoader: () => quizRepo.startMistakeReplay(),
              ),
            )),
          ),
        ],
      ),
    );
  }
}

class _DueReviewCard extends StatelessWidget {
  const _DueReviewCard({
    required this.progress,
    required this.controller,
    required this.largeText,
  });

  final LocalProgressRepository progress;
  final SubjectsController controller;
  final bool largeText;

  @override
  Widget build(BuildContext context) {
    final due = progress.getDueReviewItems();
    for (final item in due) {
      final subject =
          controller.subjects.where((s) => s.id == item.subjectId).firstOrNull;
      if (subject == null) continue;
      final topics = controller.topicsFor(subject.id);
      final index = topics.indexWhere((t) => t.id == item.topicId);
      if (index < 0 || TopicsController.blocked(topics, index)) continue;
      final quiz = topics[index]
          .quizzes
          .where((q) => q.id == item.quizId && q.isAccessible)
          .firstOrNull;
      if (quiz == null) continue;
      final palette = context.palette;
      final accent = palette.accentFor(subject.accentKey);
      return Container(
        width: double.infinity,
        margin:
            EdgeInsets.only(left: largeText ? 0 : 58, bottom: AppSpacing.md),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          color: accent.tint(palette.brightness),
          border: Border.all(color: palette.border, width: 1.5),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Təkrar vaxtı',
                  style: Theme.of(context).textTheme.titleMedium),
              Text('${due.length} sual təkrar gözləyir'),
            ]),
            TactileButton(
              label: 'Təkrarla',
              isExpanded: false,
              height: 48,
              backgroundColor: accent.primary,
              shadowColor: accent.shadow,
              onPressed: () {
                final ids = progress.dueQuestionIdsForQuiz(quiz.id);
                if (ids.isEmpty) return;
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => QuizScreen(
                    quizId: quiz.id,
                    topicId: item.topicId,
                    subject: subject,
                    quizTitle: quiz.title,
                    practiceIds: ids,
                    isSpacedReview: true,
                  ),
                ));
              },
            ),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

class _UnitPathSection extends StatelessWidget {
  const _UnitPathSection({
    required this.anchorKey,
    required this.unitIndex,
    required this.subject,
    required this.topics,
    required this.unitActiveTopicId,
    required this.primaryActiveTopicId,
    required this.activeNodeAnchorKey,
    required this.lockedTooltipTopicId,
    required this.onUnitHeaderTap,
    required this.onTopicTap,
  });

  final GlobalKey anchorKey;
  final int unitIndex;
  final Subject subject;
  final List<Topic> topics;
  final String? unitActiveTopicId;
  final String? primaryActiveTopicId;
  final GlobalKey activeNodeAnchorKey;
  final String? lockedTooltipTopicId;
  final VoidCallback onUnitHeaderTap;
  final void Function(Topic topic, bool isLocked, Rect anchor) onTopicTap;

  MascotMood _mascotMoodFor(int topicIndex, bool isUnitCompleted) {
    if (isUnitCompleted) return MascotMood.celebrating;
    return switch ((unitIndex + topicIndex ~/ 2) % 3) {
      0 => MascotMood.happy,
      1 => MascotMood.reading,
      _ => MascotMood.sleeping,
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = palette.accentFor(subject.accentKey);
    final isUnitCompleted =
        subject.topicCount > 0 && subject.completedTopics >= subject.topicCount;

    var curveStep = 0;

    return Column(
      children: [
        if (unitIndex > 0)
          _UnitSectionDivider(
            title: subject.name,
            onTap: onUnitHeaderTap,
          ),
        SizedBox(key: anchorKey, width: double.infinity, height: 0),
        if (topics.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: TactileButton(
              label: '${subject.name} mövzularına keç',
              isExpanded: false,
              backgroundColor: accent.primary,
              shadowColor: accent.shadow,
              onPressed: onUnitHeaderTap,
            ),
          )
        else
          for (var i = 0; i < topics.length; i++) ...[
            if (i > 0 && i % 2 == 0)
              Builder(
                builder: (_) {
                  final chestStep = curveStep++;
                  return DuoPathChestNode(
                    chest: (
                      subjectId: subject.id,
                      topicId: topics[i - 1].id,
                    ),
                    unlocked: topics[i - 1].isCompleted,
                    alignmentX: duoCurveAlignment(chestStep),
                    accent: accent,
                  );
                },
              ),
            Builder(
              builder: (_) {
                final topic = topics[i];
                final step = curveStep++;
                final isPrimary = topic.id == primaryActiveTopicId;
                final isUnitActive = topic.id == unitActiveTopicId;
                final isPlanLocked = topic.status == TopicStatus.locked;
                final isLocked = TopicsController.blocked(topics, i);

                return TopicPathNode(
                  topic: topic,
                  index: i,
                  curveStep: step,
                  accent: accent,
                  isActive: isUnitActive,
                  showStartCallout: isPrimary,
                  puckAnchorKey: isPrimary ? activeNodeAnchorKey : null,
                  isLocked: isLocked,
                  lockedMessage: isPlanLocked
                      ? 'Bu mövzu hazırkı planınıza daxil deyil.'
                      : null,
                  showLockedTooltip: lockedTooltipTopicId == topic.id,
                  showConnectorAbove: i > 0 && !(i % 2 == 0),
                  showSideMascot: i.isOdd,
                  mascotMood: _mascotMoodFor(i, isUnitCompleted),
                  onTap: (anchor) => onTopicTap(topic, isLocked, anchor),
                );
              },
            ),
          ],
        const SizedBox(height: AppSpacing.md),
        PathExamCup(
            subject: subject.id,
            topics: topics,
            trophy: DuoPathTrophyNode(
              unitNumber: unitIndex + 1,
              completed: isUnitCompleted,
              accent: accent,
              label: '${subject.name} · Bölmə ${unitIndex + 1}',
              onTap: () => showUnitOverview(context,
                  subject: subject,
                  unitNumber: unitIndex + 1,
                  topics: topics,
                  onOpenMap: onUnitHeaderTap),
            )),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}

class _UnitSectionDivider extends StatelessWidget {
  const _UnitSectionDivider({
    required this.title,
    required this.onTap,
  });

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final maxTitleWidth = MediaQuery.sizeOf(context).width * 0.58;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl, bottom: AppSpacing.lg),
      child: Semantics(
        button: true,
        label: '$title bölməsini aç',
        child: InkWell(
          onTap: () {
            AppHaptics.select();
            onTap();
          },
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: Row(
              children: [
                Expanded(
                  child: Container(height: 1.5, color: palette.border),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxTitleWidth),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                    child: Text(
                      title,
                      semanticsLabel: '',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: palette.muted,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ),
                ),
                Expanded(
                  child: Container(height: 1.5, color: palette.border),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DuoTopHeader extends StatelessWidget {
  const _DuoTopHeader({
    required this.activeTrack,
    required this.subjects,
    required this.onDetails,
    required this.onSubject,
    required this.accent,
    required this.eyebrow,
    required this.title,
    this.onBannerTap,
    this.onNotesTap,
  });

  final ExamTrack? activeTrack;
  final List<Subject> subjects;
  final VoidCallback onDetails;
  final ValueChanged<Subject> onSubject;
  final SubjectAccent accent;
  final String eyebrow;
  final String title;
  final VoidCallback? onBannerTap;
  final VoidCallback? onNotesTap;

  static const double _avatarSize = 60;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = palette.brightness == Brightness.dark;
    final deps = AppScope.of(context);
    final user = deps.authRepository.currentUser;
    final name = user?.fullName.trim() ?? '';
    final trackAccent = palette.accentFor(activeTrack?.accentKey ?? 'general');
    final wallet = deps.rewards.state;
    final energyState = deps.energy.state;

    void openProfile() {
      AppHaptics.select();
      final shell = AppShellScope.maybeOf(context);
      if (deps.authRepository is MockAuthRepository && shell != null) {
        shell.selectTab(4);
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            6,
            AppSpacing.lg + 4,
            8,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Semantics(
                button: true,
                label: 'Profil',
                child: InkWell(
                  key: const Key('home_avatar_profile_button'),
                  onTap: openProfile,
                  borderRadius: BorderRadius.circular(_avatarSize / 2),
                  child: MemberAvatar(
                    userId: user?.id ?? '',
                    isCurrentUser: user != null,
                    initials: name.isEmpty
                        ? 'H'
                        : name.characters.first.toUpperCase(),
                    fallbackColor: trackAccent.tint(palette.brightness),
                    fallbackTextColor: palette.ink,
                    size: _avatarSize,
                    backdropScale: 0.78,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Align(
                  alignment: Alignment.bottomRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.bottomRight,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        CourseMenuButton(
                          track: activeTrack,
                          subjects: subjects,
                          onDetails: onDetails,
                          onSubject: onSubject,
                        ),
                        const SizedBox(width: 12),
                        _WalletStat(
                          key: const Key('streak_entry'),
                          asset: AppIconAssets.diamond,
                          value: wallet.balance,
                          label: '${wallet.balance} almaz. Almaz balansını aç',
                          color: isDark
                              ? const Color(0xFF49CEFF)
                              : const Color(0xFF006FA3),
                          onTap: () => showDiamondSheet(context),
                          onLongPress: () => showStreakChest(context),
                        ),
                        const SizedBox(width: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: EnergyTopBarBadge(
                            current: energyState.current,
                            max: energyState.max,
                            showDot: energyState.hasFreeClaim,
                            compact: true,
                            onTap: () => showEnergyScreen(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        _StickyUnitBanner(
          accent: accent,
          eyebrow: eyebrow,
          title: title,
          onBannerTap: onBannerTap,
          onNotesTap: onNotesTap,
        ),
      ],
    );
  }
}

class _WalletStat extends StatelessWidget {
  const _WalletStat({
    super.key,
    required this.asset,
    required this.value,
    required this.label,
    required this.color,
    required this.onTap,
    this.onLongPress,
  });

  final String asset;
  final int value;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      button: true,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (asset != AppIconAssets.diamond) ...[
                  AppSvgIcon(asset, size: 23),
                  const SizedBox(width: 4)
                ],
                DefaultTextStyle.merge(
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: color,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    child: asset == AppIconAssets.diamond
                        ? DiamondCount(value,
                            wallet: AppScope.of(context).rewards, iconSize: 23)
                        : Text('$value')),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _StickyUnitBanner extends StatelessWidget {
  const _StickyUnitBanner({
    required this.accent,
    required this.eyebrow,
    required this.title,
    this.onBannerTap,
    this.onNotesTap,
  });

  final SubjectAccent accent;
  final String eyebrow;
  final String title;
  final VoidCallback? onBannerTap;
  final VoidCallback? onNotesTap;

  @override
  Widget build(BuildContext context) {
    final onBanner = AppColors.onAccent(accent.primary);
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      child: AnimatedContainer(
        key: const Key('home_module_banner'),
        duration: reduce ? Duration.zero : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: accent.primary,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: [
            BoxShadow(
              color: accent.shadow,
              offset: const Offset(0, 4),
              blurRadius: 0,
            ),
          ],
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  hint: 'Bölmə siyahısını aç',
                  child: InkWell(
                    onTap: onBannerTap,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(AppRadius.lg),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        12,
                        AppSpacing.md,
                        12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            MediaQuery.textScalerOf(context).scale(16) > 20
                                ? eyebrow.split(' · ').first
                                : eyebrow,
                            semanticsLabel: eyebrow,
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: onBanner,
                                  letterSpacing: 0.75,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            title,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontSize: 19.5,
                                  color: onBanner,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                width: 1.5,
                color: Colors.black.withValues(alpha: 0.14),
              ),
              Semantics(
                button: true,
                label: 'Bölmə icmalı',
                child: InkWell(
                  onTap: onNotesTap == null
                      ? null
                      : () {
                          AppHaptics.select();
                          onNotesTap!();
                        },
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.circular(AppRadius.lg),
                  ),
                  child: const SizedBox(
                    width: 56,
                    child: Center(
                      child: AppSvgIcon(
                        AppIconAssets.unitNotes,
                        size: 23,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JumpToActiveButton extends StatelessWidget {
  const _JumpToActiveButton({
    required this.direction,
    required this.accent,
    required this.onTap,
  });

  final _JumpDirection direction;
  final SubjectAccent accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final visible = direction != _JumpDirection.none;
    final reduce = MediaQuery.disableAnimationsOf(context);

    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        duration: reduce ? Duration.zero : const Duration(milliseconds: 160),
        opacity: visible ? 1.0 : 0.0,
        child: AnimatedScale(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 160),
          scale: visible ? 1.0 : 0.85,
          child: Semantics(
            button: visible,
            label: direction == _JumpDirection.up
                ? 'Aktiv dərsə yuxarı qayıt'
                : 'Aktiv dərsə aşağı keç',
            child: FocusableActionDetector(
              enabled: visible,
              actions: {
                ActivateIntent: CallbackAction<ActivateIntent>(
                  onInvoke: (_) {
                    if (visible) onTap();
                    return null;
                  },
                ),
              },
              child: GestureDetector(
                key: const Key('home_jump_to_active'),
                onTap: onTap,
                child: Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.borderStrong, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: palette.borderStrong,
                        offset: const Offset(0, 3),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CustomPaint(
                      painter: _JumpArrowPainter(
                        up: direction == _JumpDirection.up,
                        color: accent.inkFor(palette.brightness),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _JumpArrowPainter extends CustomPainter {
  const _JumpArrowPainter({required this.up, required this.color});

  final bool up;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final cx = size.width / 2;
    if (up) {
      canvas.drawLine(Offset(cx, size.height - 4), Offset(cx, 4), paint);
      final head = Path()
        ..moveTo(cx - 6.5, 10.5)
        ..lineTo(cx, 4)
        ..lineTo(cx + 6.5, 10.5);
      canvas.drawPath(head, paint);
    } else {
      canvas.drawLine(Offset(cx, 4), Offset(cx, size.height - 4), paint);
      final head = Path()
        ..moveTo(cx - 6.5, size.height - 10.5)
        ..lineTo(cx, size.height - 4)
        ..lineTo(cx + 6.5, size.height - 10.5);
      canvas.drawPath(head, paint);
    }
  }

  @override
  bool shouldRepaint(_JumpArrowPainter oldDelegate) =>
      oldDelegate.up != up || oldDelegate.color != color;
}
