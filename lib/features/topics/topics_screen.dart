import 'package:hazirol_mobile/features/rewards/demo/highlights.dart';
import 'package:hazirol_mobile/features/rewards/demo/highlight_player.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/load_state_illustration.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/widgets/streak_chest.dart';
import 'package:hazirol_mobile/core/design_system/subject_visuals.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/star_rating_row.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/data/models/topic.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/quiz/quiz_screen.dart';
import 'package:hazirol_mobile/features/topics/topics_controller.dart';
import 'package:hazirol_mobile/features/topics/widgets/quiz_picker_sheet.dart';
import 'package:hazirol_mobile/features/topics/widgets/topic_path_node.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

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

class _TopicsScreenState extends State<TopicsScreen> {
  TopicsController? _controller;
  bool _handledInitialTopic = false;
  bool _isOpeningSheet = false;
  String? _lockedTooltipTopicId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller == null) {
      final deps = AppScope.of(context);
      _controller = TopicsController(
        subjectId: widget.subject.id,
        catalogRepository: deps.catalogRepository,
        progressRepository: deps.progressRepository,
      )..load().then((_) => _maybeOpenInitialTopic());
    }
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
    if (topic != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openTopicSheet(topic);
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _openTopicSheet(Topic topic) async {
    if (_isOpeningSheet) return;
    _isOpeningSheet = true;
    setState(() => _lockedTooltipTopicId = null);
    final accent = context.palette.accentFor(widget.subject.accentKey);
    final selectedQuiz = await showQuizPickerSheet(
      context: context,
      topic: topic,
      accent: accent,
    );
    _isOpeningSheet = false;
    if (!mounted || selectedQuiz == null) return;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuizScreen(
          quizId: selectedQuiz.id,
          topicId: topic.id,
          subject: widget.subject,
          quizTitle: selectedQuiz.title,
        ),
      ),
    );
  }

  void _showUnitNotesSheet(BuildContext context, SubjectAccent accent) {
    final palette = context.palette;
    final topics = _controller?.topics ?? const <Topic>[];

    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (context) {
        return Padding(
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
                'Bölmə icmalı',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                widget.subject.description,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: palette.muted),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final topic in topics)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Row(
                    children: [
                      AppSvgIcon(
                        topic.isCompleted
                            ? AppIconAssets.statusCorrect
                            : AppIconAssets.navSubjects,
                        size: 18,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          '${topic.ordinal}. ${topic.title}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      StarRatingRow(
                        earned: topic.earnedStars,
                        size: 14,
                        spacing: 3,
                      ),
                    ],
                  ),
                ),
            ],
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
    final accent = palette.accentFor(widget.subject.accentKey);
    final user = deps.authRepository.currentUser;
    final trackName = user != null
        ? (deps.catalogRepository.trackById(user.activeTrackId)?.name ??
            'Hazır Ol')
        : 'Hazır Ol';

    return Scaffold(
      body: ListenableBuilder(
        listenable: Listenable.merge([controller, deps.rewards]),
        builder: (context, _) {
          final activeId = controller.activeTopicId;
          final activeIndex =
              controller.topics.indexWhere((t) => t.id == activeId);

          return SafeArea(
            bottom: false,
            child: Column(
              children: [
                _TopStatsBar(
                  trackName: trackName,
                  streakDays: deps.rewards.state.streak,
                  xpPoints: user?.xpPoints ?? 30,
                  earnedStars: controller.earnedStars,
                  maxStars: controller.maxStars,
                  onBack: () => Navigator.of(context).pop(),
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
                    onNotesTap: () => _showUnitNotesSheet(context, accent),
                  ),
                ),
                AchievementButton([
                  if (controller.unlockedTopic)
                    const HighlightItem(Highlight.topic, sample: false),
                  if (controller.newlyCompleted)
                    const HighlightItem(Highlight.subject, sample: false),
                ]),
                Expanded(
                  child: controller.isLoading
                      ? const Center(
                          child:
                              RewardAnimation(RewardMotion.loading, size: 108))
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
                                    for (var i = 0;
                                        i < controller.topics.length;
                                        i++) ...[
                                      if (i > 0 && i % 2 == 0)
                                        _MilestoneChestNode(
                                          chest: (
                                            subjectId: widget.subject.id,
                                            topicId:
                                                controller.topics[i - 1].id,
                                          ),
                                          unlocked: controller
                                              .topics[i - 1].isCompleted,
                                        ),
                                      Builder(
                                        builder: (context) {
                                          final topic = controller.topics[i];
                                          final isActive = topic.id == activeId;
                                          final isPlanLocked = topic.status ==
                                              TopicStatus.locked;
                                          final isLocked = isPlanLocked ||
                                              (!topic.isCompleted &&
                                                  !isActive &&
                                                  activeIndex >= 0 &&
                                                  i > activeIndex);

                                          return TopicPathNode(
                                            topic: topic,
                                            index: i,
                                            accent: accent,
                                            isActive: isActive,
                                            isLocked: isLocked,
                                            lockedMessage: isPlanLocked
                                                ? 'Bu mövzu hazırkı planınıza daxil deyil.'
                                                : null,
                                            showLockedTooltip:
                                                _lockedTooltipTopicId ==
                                                    topic.id,
                                            showConnectorAbove: i > 0,
                                            showSideMascot: i == 1 || i == 3,
                                            onTap: () {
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
                                              _openTopicSheet(topic);
                                            },
                                          );
                                        },
                                      ),
                                    ],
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
    required this.onBack,
  });

  final String trackName;
  final int streakDays;
  final int xpPoints;
  final int earnedStars;
  final int maxStars;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Geri',
            onPressed: onBack,
            icon: PhosphorIcon(PhosphorIconsBold.caretLeft, color: palette.ink),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(color: palette.borderStrong),
            ),
            child: Text(
              trackName,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: 12,
                    color: palette.ink,
                  ),
            ),
          ),
          const Spacer(),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: () => showStreakChest(context),
                child:
                    RewardAnimation(RewardMotion.streak(streakDays), size: 28),
              ),
              const SizedBox(width: 4),
              Text(
                '$streakDays',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AppColors.streak,
                    ),
              ),
              const SizedBox(width: AppSpacing.md),
              const AppSvgIcon(AppIconAssets.starFilled, size: 18),
              const SizedBox(width: 4),
              Text(
                '$earnedStars/$maxStars',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: palette.ink,
                    ),
              ),
              const SizedBox(width: AppSpacing.md),
              const AppSvgIcon(AppIconAssets.xpGem, size: 18),
              const SizedBox(width: 4),
              Text(
                '$xpPoints',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AppColors.info,
                    ),
              ),
            ],
          ),
        ],
      ),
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
                        Text(
                          'BÖLMƏ • $completedCount/$totalCount MÖVZU',
                          style:
                              Theme.of(context).textTheme.labelLarge?.copyWith(
                                    fontSize: 11,
                                    color: Colors.white.withValues(alpha: 0.88),
                                    letterSpacing: 0.5,
                                  ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${subject.name} • Yol',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                          ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ChunkyProgressBar(
                      value: progress,
                      color: Colors.white,
                      trackColor: Colors.white.withValues(alpha: 0.24),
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

class _MilestoneChestNode extends StatelessWidget {
  const _MilestoneChestNode({required this.unlocked, required this.chest});

  final bool unlocked;
  final TopicChest chest;

  @override
  Widget build(BuildContext context) {
    final claimed = AppScope.of(context).rewards.state.claimed(chest);
    return Semantics(
      label: claimed
          ? 'Mükafat alınıb'
          : unlocked
              ? 'Mövzu sandığını aç'
              : 'Əvvəlki mövzunu tamamla',
      button: true,
      enabled: unlocked,
      child: GestureDetector(
        onTap: unlocked ? () => showStreakChest(context, chest: chest) : null,
        onLongPress: unlocked
            ? () => showStreakChest(context, chest: chest, reveal: true)
            : null,
        child: Stack(alignment: Alignment.center, children: [
          Opacity(
            opacity: unlocked ? 1 : 0.36,
            child: unlocked
                ? RewardAnimation(RewardMotion.legendaryChest,
                    size: 102,
                    controller: AlwaysStoppedAnimation(claimed ? 1.0 : 0.0))
                : const RewardAnimation(RewardMotion.mysteryGift,
                    size: 102, controller: AlwaysStoppedAnimation(0.0)),
          ),
          if (!unlocked) const AppSvgIcon(AppIconAssets.nodeLock, size: 22),
        ]),
      ),
    );
  }
}
