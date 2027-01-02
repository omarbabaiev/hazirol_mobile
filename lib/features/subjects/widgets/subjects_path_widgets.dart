part of '../subjects_screen.dart';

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
                    topicTitle: topics[index].title,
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
    required this.previousNodeAnchorKey,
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
  final GlobalKey previousNodeAnchorKey, activeNodeAnchorKey;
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
                  guideOrigin:
                      isPrimary && i > 0 ? previousNodeAnchorKey : null,
                  puckAnchorKey: isPrimary
                      ? activeNodeAnchorKey
                      : i + 1 < topics.length &&
                              topics[i + 1].id == primaryActiveTopicId
                          ? previousNodeAnchorKey
                          : null,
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

    Future<void> openProfile() async {
      AppHaptics.select();
      final navigator = Navigator.of(context);
      final shell = AppShellScope.maybeOf(context);
      final route = MaterialPageRoute<void>(builder: (_) => withAppShell(shell, const ProfileScreen()));
      final reminder = PushNotificationCoordinator.studyRequested;

      void returnToStudy() {
        if (reminder.value && route.isCurrent) navigator.pop();
      }

      reminder.addListener(returnToStudy);
      try {
        await navigator.push(route);
      } finally {
        reminder.removeListener(returnToStudy);
      }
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
                          label:
                              '${wallet.balance} almaz. Almaz paketlərini aç',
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
                      fontSize: AppFontSize.sm,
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
                                  fontSize: AppFontSize.xs,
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
                                .headlineMedium
                                ?.copyWith(color: onBanner),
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
