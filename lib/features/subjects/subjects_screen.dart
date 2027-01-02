import '../profile/weekly_report.dart';
import '../world/atmosphere.dart';
import 'dart:async';
import 'package:hazirol_mobile/core/app_logger.dart';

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
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:hazirol_mobile/features/profile/profile_screen.dart';
import 'package:hazirol_mobile/data/models/exam_track.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/data/models/topic.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/energy/energy_art.dart';
import 'package:hazirol_mobile/features/energy/energy_screen.dart';
import 'package:hazirol_mobile/features/quiz/quiz_screen.dart';
import 'package:hazirol_mobile/features/sheets/backend_sheet_prompt.dart';
import 'package:hazirol_mobile/features/streak/friend_streak_invite.dart';
import 'package:hazirol_mobile/features/streak/streak_screen.dart';
import 'package:hazirol_mobile/features/subjects/subjects_controller.dart';
import 'package:hazirol_mobile/features/subjects/unit_overview.dart';
import 'package:hazirol_mobile/features/topics/topics_controller.dart';
import 'package:hazirol_mobile/features/topics/topics_screen.dart';
import 'package:hazirol_mobile/features/topics/widgets/duo_path_decor.dart';
import 'package:hazirol_mobile/features/topics/widgets/quiz_picker_sheet.dart';
import 'package:hazirol_mobile/features/topics/widgets/topic_path_node.dart';

part 'widgets/subjects_path_widgets.dart';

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
  bool _wasVisible = false;
  bool _hadVisibleOnce = false;
  SubjectsController? _controller;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();
  final GlobalKey _previousNodeAnchorKey = GlobalKey();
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
    final visible = ModalRoute.isCurrentOf(context) == true && pathVisible;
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
    if (visible && !_wasVisible) {
      if (_hadVisibleOnce) {
        final deps = AppScope.of(context);
        final progress = deps.progressRepository;
        if (progress is ApiProgressRepository) {
          unawaited(progress.refreshDailySolved());
        }
        unawaited(deps.rewards.refreshDiamonds().catchError((Object e) => logIgnoredError('subjects_screen.refresh_diamonds', e)));
      }
      _hadVisibleOnce = true;
    }
    _wasVisible = visible;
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
              topicTitle: topic.title,
              subject: subject,
              quizTitle: quiz.title,
            ),
          ),
        );
      },
    );
    _isOpeningSheet = false;
    if (launchedFromPreview || !mounted || selectedQuiz == null) return;
    final wasEmpty = AppScope.of(context).energy.state.isEmpty;
    if (!await ensureEnergyToStart(context)) return;
    if (!mounted) return;

    await Navigator.of(context).push(
      lessonFadeRoute(
        (_) => QuizScreen(
          energyPromptShown: wasEmpty,
          quizId: selectedQuiz.id,
          topicId: topic.id,
          topicTitle: topic.title,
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

    final content = Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([
            controller,
            deps.progressRepository.changes,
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
            final trackLabel = trackName == null ? 'HazırOl' : _azUpper(trackName);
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

            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 400),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) => Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(0, 12 * (1 - value)),
                  child: child,
                ),
              ),
              child: Column(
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
                        ? 'BÖLMƏ ${safeUnitIndex + 1} · $trackLabel'
                        : trackLabel,
                    title: currentSubject?.name ??
                        (user != null ? 'Salam, ${user.displayName}!' : 'HazırOl'),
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
                  if (user != null) WeeklyBanner(key: ValueKey(user.id)),
                  Expanded(
                    child: Stack(
                      key: _viewportKey,
                      children: [
                        if (subjects.isNotEmpty) const BackendSheetPrompt(),
                        if (subjects.isNotEmpty && deps.socialRepository != null)
                          const FriendStreakInvitePrompt(),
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
                              onRefresh: () async {
                                await Future.wait([
                                  controller.load(),
                                  if (progress is ApiProgressRepository)
                                    progress.syncRemote(force: true),
                                  deps.rewards
                                      .refreshDiamonds()
                                      .catchError((Object e) => logIgnoredError('subjects_screen.pull_refresh_diamonds', e)),
                                ]);
                              },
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
                                        onPressed: () => showStreakChest(
                                            context,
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
                                        topics: controller
                                            .topicsFor(subjects[u].id),
                                        unitActiveTopicId: controller
                                            .activeTopicIdFor(subjects[u].id),
                                        primaryActiveTopicId:
                                            primaryActiveTopicId,
                                        previousNodeAnchorKey:
                                            _previousNodeAnchorKey,
                                        activeNodeAnchorKey:
                                            _activeNodeAnchorKey,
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
                                            palette.accentFor(
                                                subjects[u].accentKey),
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
              ),
            );
          },
        ),
      ),
    );
    return Stack(fit: StackFit.expand, children: [
      const PathAtmosphere(),
      content,
    ]);
  }
}

