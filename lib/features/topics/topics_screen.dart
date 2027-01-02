import 'package:hazirol_mobile/features/exams/exams_screen.dart';
import 'package:hazirol_mobile/features/shop/diamond_sheet.dart';
import 'package:hazirol_mobile/core/design_system/widgets/diamond_count.dart';
import 'package:hazirol_mobile/features/streak/streak_screen.dart';
import 'package:hazirol_mobile/features/subjects/unit_overview.dart';
import 'package:hazirol_mobile/features/topics/path_rewards.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_back_button.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/load_state_illustration.dart';
import 'package:hazirol_mobile/core/design_system/subject_visuals.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/data/models/topic.dart';
import 'package:hazirol_mobile/features/energy/energy_screen.dart';
import 'package:hazirol_mobile/features/quiz/quiz_screen.dart';
import 'package:hazirol_mobile/features/topics/topics_controller.dart';
import 'package:hazirol_mobile/features/topics/widgets/duo_path_decor.dart';
import 'package:hazirol_mobile/features/topics/widgets/quiz_picker_sheet.dart';
import 'package:hazirol_mobile/features/topics/widgets/topic_path_node.dart';

class TopicsScreen extends StatefulWidget {
  const TopicsScreen({
    super.key,
    required this.subject,
    this.initialTopicId,
  });

  final Subject subject;
  final String? initialTopicId;

  @override
  State<TopicsScreen> createState() => _TopicsScreenState();
}

class _TopicsScreenState extends State<TopicsScreen>
    with PathRewards<TopicsScreen> {
  TopicsController? _controller;
  bool _handledInitialTopic = false;
  bool _isOpeningSheet = false;
  @override
  PathController? get pathController => _controller;
  String? _lockedTooltipTopicId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ModalRoute.isCurrentOf(context);
    if (_controller == null) {
      final deps = AppScope.of(context);
      _controller = TopicsController(
        subjectId: widget.subject.id,
        catalogRepository: deps.catalogRepository,
        progressRepository: deps.progressRepository,
      )
        ..addListener(scheduleAutoRewards)
        ..load().then((_) => _maybeOpenInitialTopic());
    }
    scheduleAutoRewards();
  }

  void _maybeOpenInitialTopic() {
    if (!mounted || _handledInitialTopic || widget.initialTopicId == null) {
      return;
    }
    _handledInitialTopic = true;
    final topic = _controller?.topics.cast<Topic?>().firstWhere(
          (t) => t?.id == widget.initialTopicId,
          orElse: () => null,
        );
    if (topic != null &&
        !TopicsController.blocked(
            _controller!.topics, _controller!.topics.indexOf(topic))) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openTopicSheet(topic);
      });
    }
  }

  @override
  void dispose() {
    _controller?.removeListener(scheduleAutoRewards);
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _openTopicSheet(Topic topic, [Rect? anchor]) async {
    if (_isOpeningSheet) return;
    _isOpeningSheet = true;
    setState(() => _lockedTooltipTopicId = null);
    final accent = context.palette.accentFor(widget.subject.accentKey);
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
              subject: widget.subject,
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
          subject: widget.subject,
          quizTitle: selectedQuiz.title,
        ),
      ),
    );
  }

  void _showUnitNotesSheet(BuildContext context) {
    showUnitOverview(context,
        subject: widget.subject,
        unitNumber: widget.subject.ordinal,
        topics: _controller!.topics);
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller!;
    final palette = context.palette;
    final deps = AppScope.of(context);
    final accent = palette.accentFor(widget.subject.accentKey);
    return Scaffold(
      body: ListenableBuilder(
        listenable: Listenable.merge(
            [controller, deps.rewards, deps.authRepository.changes]),
        builder: (context, _) {
          final user = deps.authRepository.currentUser;
          final trackName = user != null
              ? (deps.catalogRepository.trackById(user.activeTrackId)?.name ??
                  'İzi')
              : 'İzi';

          final activeId = controller.activeTopicId;

          return SafeArea(
            bottom: false,
            child: Column(
              children: [
                _TopStatsBar(
                  trackName: trackName,
                  streakDays: deps.rewards.state.streak,
                  xpPoints: user?.xpPoints ?? 0,
                  earnedStars: controller.earnedStars,
                  maxStars: controller.maxStars,
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: _UnitBannerCard(
                    subject: widget.subject,
                    accent: accent,
                    completedCount: controller.completedCount,
                    totalCount: controller.topics.length,
                    progress: controller.progress,
                    onNotesTap: () => _showUnitNotesSheet(context),
                  ),
                ),
                Expanded(
                  child: controller.isLoading
                      ? const IziTopicsSkeleton()
                      : controller.topics.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.xl),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    LoadStateIllustration(
                                      error: controller.loadError,
                                      size: 124,
                                    ),
                                    if (controller.errorMessage != null) ...[
                                      const SizedBox(height: AppSpacing.md),
                                      Text(
                                        controller.errorMessage!,
                                        textAlign: TextAlign.center,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(color: palette.muted),
                                      ),
                                      const SizedBox(height: AppSpacing.md),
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
                          : GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onTap: () {
                                if (_lockedTooltipTopicId != null) {
                                  setState(() => _lockedTooltipTopicId = null);
                                }
                              },
                              child: IziRefreshScrollView.single(
                                onRefresh: controller.load,
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.xl,
                                  AppSpacing.xl,
                                  AppSpacing.xl,
                                  AppSpacing.xxxl * 1.5,
                                ),
                                child: Column(
                                  children: [
                                    if (controller.errorMessage != null)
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
                                          borderRadius: BorderRadius.circular(
                                              AppRadius.md),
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
                                    for (var i = 0, step = 0;
                                        i < controller.topics.length;
                                        i++) ...[
                                      if (i > 0 && i % 2 == 0)
                                        DuoPathChestNode(
                                          chest: (
                                            subjectId: widget.subject.id,
                                            topicId:
                                                controller.topics[i - 1].id,
                                          ),
                                          unlocked: controller
                                              .topics[i - 1].isCompleted,
                                          alignmentX: duoCurveAlignment(step++),
                                          accent: accent,
                                        ),
                                      Builder(
                                        builder: (context) {
                                          final topic = controller.topics[i];
                                          final isActive = topic.id == activeId;
                                          final isPlanLocked = topic.status ==
                                              TopicStatus.locked;
                                          final isLocked =
                                              TopicsController.blocked(
                                                  controller.topics, i);
                                          final nodeStep = step++;
                                          return TopicPathNode(
                                            topic: topic,
                                            index: i,
                                            curveStep: nodeStep,
                                            accent: accent,
                                            isActive: isActive,
                                            isLocked: isLocked,
                                            lockedMessage: isPlanLocked
                                                ? 'Bu mövzu hazırkı planınıza daxil deyil.'
                                                : null,
                                            showLockedTooltip:
                                                _lockedTooltipTopicId ==
                                                    topic.id,
                                            showConnectorAbove:
                                                i > 0 && !(i % 2 == 0),
                                            showSideMascot: i.isOdd,
                                            onTap: (anchor) {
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
                                              _openTopicSheet(topic, anchor);
                                            },
                                          );
                                        },
                                      ),
                                    ],
                                    const SizedBox(height: AppSpacing.md),
                                    PathExamCup(
                                        subject: widget.subject.id,
                                        topics: controller.topics,
                                        trophy: DuoPathTrophyNode(
                                          unitNumber: widget.subject.ordinal,
                                          completed:
                                              controller.topics.isNotEmpty &&
                                                  controller.completedCount >=
                                                      controller.topics.length,
                                          accent: accent,
                                          label:
                                              '${widget.subject.name} icmalı',
                                          onTap: () =>
                                              _showUnitNotesSheet(context),
                                        )),
                                  ],
                                ),
                              ),
                            ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TopStatsBar extends StatelessWidget {
  const _TopStatsBar({
    required this.trackName,
    required this.streakDays,
    required this.xpPoints,
    required this.earnedStars,
    required this.maxStars,
  });

  final String trackName;
  final int streakDays;
  final int xpPoints;
  final int earnedStars;
  final int maxStars;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final wallet = AppScope.of(context).rewards;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 6,
          children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              const IziBackButton(),
              Flexible(
                  child: Text(trackName,
                      style: Theme.of(context).textTheme.labelMedium)),
            ]),
            Wrap(
                spacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Semantics(
                      button: true,
                      label:
                          '${wallet.state.balance} almaz. Almaz paketlərini aç',
                      child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => showDiamondSheet(context),
                          child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                  minHeight: 48, minWidth: 48),
                              child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6),
                                  child: Center(
                                      widthFactor: 1,
                                      child: ExcludeSemantics(
                                          child: DiamondCount(
                                              wallet.state.balance,
                                              wallet: wallet,
                                              iconSize: 21,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .labelLarge))))))),
                  Semantics(
                      button: true,
                      label: 'Seriya sandığını aç, $streakDays gün',
                      child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => showStreakScreen(context),
                          child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                  minHeight: 48, minWidth: 48),
                              child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6),
                                  child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const AppSvgIcon(
                                            AppIconAssets.streakFlame,
                                            size: 28),
                                        const SizedBox(width: 4),
                                        ExcludeSemantics(
                                            child: Text('$streakDays',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .labelLarge
                                                    ?.copyWith(
                                                      color: palette
                                                                  .brightness ==
                                                              Brightness.dark
                                                          ? AppColors.streak
                                                          : const Color(
                                                              0xFF9C4900),
                                                    )))
                                      ]))))),
                  Semantics(
                      label: '$earnedStars/$maxStars ulduz',
                      excludeSemantics: true,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const AppSvgIcon(AppIconAssets.starFilled, size: 18),
                        const SizedBox(width: 4),
                        Text('$earnedStars/$maxStars')
                      ])),
                  Semantics(
                      label: '$xpPoints XP',
                      excludeSemantics: true,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const AppSvgIcon(AppIconAssets.xpBolt, size: 18),
                        const SizedBox(width: 4),
                        Flexible(child: Text('$xpPoints'))
                      ]))
                ])
          ]),
    );
  }
}

class _UnitBannerCard extends StatelessWidget {
  const _UnitBannerCard({
    required this.subject,
    required this.accent,
    required this.completedCount,
    required this.totalCount,
    required this.progress,
    required this.onNotesTap,
  });

  final Subject subject;
  final SubjectAccent accent;
  final int completedCount;
  final int totalCount;
  final double progress;
  final VoidCallback onNotesTap;

  @override
  Widget build(BuildContext context) {
    return Container(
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
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: AppSvgIcon(
                            subjectSvgFor(subject.iconKey),
                            size: 15,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                            child: Text(
                          'BÖLMƏ • $completedCount/$totalCount MÖVZU',
                          style:
                              Theme.of(context).textTheme.labelLarge?.copyWith(
                                    fontSize: AppFontSize.xs,
                                    color: AppColors.onAccent(accent.primary),
                                    letterSpacing: 0.5,
                                  ),
                        )),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${subject.name} • Yol',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            color: AppColors.onAccent(accent.primary),
                          ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ChunkyProgressBar(
                      value: progress,
                      color: AppColors.onAccent(accent.primary),
                      trackColor: AppColors.onAccent(accent.primary)
                          .withValues(alpha: 0.24),
                      height: 8,
                    ),
                  ],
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
                onTap: () {
                  AppHaptics.select();
                  onNotesTap();
                },
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(AppRadius.lg),
                ),
                child: const SizedBox(
                  width: 58,
                  child: Center(
                    child: AppSvgIcon(
                      AppIconAssets.unitNotes,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
