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
import 'package:hazirol_mobile/core/design_system/widgets/track_picker_sheet.dart';
import 'package:hazirol_mobile/core/design_system/subject_visuals.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/data/models/exam_track.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/data/repositories/catalog_repository.dart';
import 'package:hazirol_mobile/features/subjects/subjects_controller.dart';
import 'package:hazirol_mobile/features/topics/topics_screen.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen> {
  SubjectsController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller == null) {
      final deps = AppScope.of(context);
      _controller = SubjectsController(
        catalogRepository: deps.catalogRepository,
        progressRepository: deps.progressRepository,
        authRepository: deps.authRepository,
      )..load();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _openTopics(Subject subject, {String? initialTopicId}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TopicsScreen(
          subject: subject,
          initialTopicId: initialTopicId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller!;
    final palette = context.palette;
    final deps = AppScope.of(context);

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([
            controller,
            deps.authRepository.changes,
            deps.rewards,
          ]),
          builder: (context, _) {
            if (controller.isLoading) {
              return const Center(
                  child: RewardAnimation(RewardMotion.loading, size: 108));
            }

            final user = deps.authRepository.currentUser;
            final activeTrack = user != null
                ? deps.catalogRepository.trackById(user.activeTrackId)
                : null;
            final trackName = activeTrack?.name;

            final solved = controller.dailySolvedCount;
            final goal = user?.dailyGoalQuestions;
            final today = goal == null
                ? 'Bu gün $solved sual'
                : solved >= goal
                    ? 'Hədəfə çatdın! $solved sual'
                    : 'Bu gün $solved/$goal sual';

            final recommended = controller.recommended;
            final bannerAccent = recommended != null
                ? palette.accentFor(recommended.subject.accentKey)
                : palette.accentFor(activeTrack?.accentKey ?? 'logic');

            return Column(
              children: [
                _DuolingoTopNavBar(
                  activeTrack: activeTrack,
                  activeTrackId: user?.activeTrackId ?? '',
                  xpPoints: user?.xpPoints ?? 0,
                  onToggleTheme: () =>
                      deps.themeController.toggle(palette.brightness),
                ),
                _DuolingoModuleBanner(
                  accent: bannerAccent,
                  eyebrow: recommended != null
                      ? '${(trackName ?? 'HAZIR OL').toUpperCase()} • ${recommended.subject.name.toUpperCase()}'
                      : (trackName ?? 'HAZIR OL').toUpperCase(),
                  title: recommended != null
                      ? recommended.topic.title
                      : (user != null
                          ? 'Salam, ${user.displayName}!'
                          : 'Hazır Ol'),
                  subtitle: trackName == null ? today : '$today • $trackName',
                  onTap: recommended != null
                      ? () => _openTopics(
                            recommended.subject,
                            initialTopicId: recommended.topic.id,
                          )
                      : (controller.subjects.isNotEmpty
                          ? () => _openTopics(controller.subjects.first)
                          : null),
                ),
                Expanded(
                  child: IziRefreshScrollView(
                    onRefresh: controller.load,
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.xl,
                          AppSpacing.md,
                          AppSpacing.xl,
                          AppSpacing.xxxl,
                        ),
                        sliver: SliverList.list(
                          children: [
                            if (deps.rewards.state.canRepair)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                ),
                                child: TextButton.icon(
                                  onPressed: () => showStreakChest(context),
                                  icon: const AppSvgIcon(
                                    AppIconAssets.streakFlame,
                                    size: 20,
                                  ),
                                  label: const Text('Seriyanı bu gün bərpa et'),
                                ),
                              ),
                            Row(
                              children: [
                                Text(
                                  'Öyrənmə yolu',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                const Spacer(),
                                Text(
                                  '${controller.subjects.length} fənn',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(color: palette.muted),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            if (controller.subjects.isNotEmpty &&
                                controller.errorMessage != null) ...[
                              Container(
                                margin: const EdgeInsets.only(
                                    bottom: AppSpacing.md),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.sm,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.errorTint,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                  border: Border.all(
                                    color: palette.error.withValues(alpha: 0.4),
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
                                            ?.copyWith(color: palette.error),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: controller.load,
                                      child: const Text('Yenidən'),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            if (controller.subjects.isEmpty)
                              Center(
                                child: Column(
                                  children: [
                                    LoadStateIllustration(
                                        error: controller.loadError),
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
                            if (recommended != null)
                              _LearningPath(
                                subjects: controller.subjects,
                                recommended: recommended,
                                onOpen: _openTopics,
                              )
                            else
                              for (var i = 0;
                                  i < controller.subjects.length;
                                  i++) ...[
                                if (i > 0)
                                  const SizedBox(height: AppSpacing.md),
                                _SubjectCard(
                                  subject: controller.subjects[i],
                                  onTap: () =>
                                      _openTopics(controller.subjects[i]),
                                ),
                              ],
                          ],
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

class _DuolingoTopNavBar extends StatelessWidget {
  const _DuolingoTopNavBar({
    required this.activeTrack,
    required this.activeTrackId,
    required this.xpPoints,
    required this.onToggleTheme,
  });

  final ExamTrack? activeTrack;
  final String activeTrackId;
  final int xpPoints;
  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = palette.brightness == Brightness.dark;
    final wallet = AppScope.of(context).rewards.state;
    final trackAccent =
        palette.accentFor(activeTrack?.accentKey ?? 'informatics');

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          if (AppScope.of(context).catalogRepository.cachedTracks.length > 1)
            Semantics(
              button: true,
              label: activeTrack != null
                  ? 'İstiqaməti dəyiş: ${activeTrack!.name}'
                  : 'İstiqaməti dəyiş',
              child: InkWell(
                key: const Key('track_switcher_button'),
                onTap: () => showTrackPickerSheet(
                  context,
                  activeTrackId: activeTrackId,
                ),
                borderRadius: BorderRadius.circular(11),
                child: Container(
                  width: 38,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: trackAccent.tint(palette.brightness),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: trackAccent.primary.withValues(alpha: 0.45),
                      width: 1.8,
                    ),
                  ),
                  child: AppSvgIcon(
                    subjectSvgFor(activeTrack?.iconKey ?? 'general'),
                    size: 22,
                  ),
                ),
              ),
            )
          else
            AppSvgIcon(subjectSvgFor(activeTrack?.iconKey ?? 'general'),
                size: 26, semanticLabel: activeTrack?.name),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                InkWell(
                  onTap: () => AppShellScope.maybeOf(context)?.selectTab(2),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AppSvgIcon(AppIconAssets.xpGem, size: 20),
                        const SizedBox(width: 4),
                        Text(
                          '$xpPoints',
                          style:
                              Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontSize: 14,
                            color: AppColors.info,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => showStreakChest(context),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AppSvgIcon(AppIconAssets.streakFlame, size: 20),
                        const SizedBox(width: 4),
                        Text(
                          '${wallet.streak}',
                          style:
                              Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontSize: 14,
                            color: AppColors.streak,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Semantics(
                  label: 'Seriya sandığını aç',
                  button: true,
                  child: GestureDetector(
                    key: const Key('streak_entry'),
                    onTap: () => showStreakChest(context),
                    onLongPress: () => showStreakChest(context, reveal: true),
                    child: Container(
                      padding: const EdgeInsets.only(left: 4, right: 9),
                      decoration: BoxDecoration(
                        color: palette.warningTint,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(
                          color: palette.warning.withValues(alpha: 0.35),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (wallet.dailyClaimed)
                            const RewardAnimation(RewardMotion.chestOpen,
                                size: 30,
                                controller: AlwaysStoppedAnimation(1.0))
                          else
                            const RewardAnimation(RewardMotion.chestIdle,
                                size: 30),
                          const SizedBox(width: 2),
                          Text(
                            '${wallet.balance} coin',
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                              fontSize: 12.5,
                              color: palette.ink,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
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
          const SizedBox(width: AppSpacing.xs),
          Semantics(
            button: true,
            label: isDark ? 'İşıqlı tema' : 'Tünd tema',
            child: InkWell(
              key: const Key('theme_toggle_button'),
              onTap: onToggleTheme,
              borderRadius: BorderRadius.circular(11),
              child: Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: palette.borderStrong, width: 1.5),
                ),
                child: PhosphorIcon(
                  isDark ? PhosphorIconsDuotone.sun : PhosphorIconsDuotone.moon,
                  size: 18,
                  color: palette.ink,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DuolingoModuleBanner extends StatelessWidget {
  const _DuolingoModuleBanner({
    required this.accent,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final SubjectAccent accent;
  final String eyebrow;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: GestureDetector(
        key: const Key('home_module_banner'),
        onTap: onTap,
        child: Container(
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
                      11,
                      AppSpacing.md,
                      11,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          eyebrow,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.labelLarge?.copyWith(
                                    fontSize: 11,
                                    color: Colors.white.withValues(alpha: 0.88),
                                    letterSpacing: 0.7,
                                  ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.90),
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  width: 1.5,
                  color: Colors.black.withValues(alpha: 0.14),
                ),
                const SizedBox(
                  width: 54,
                  child: Center(
                    child: AppSvgIcon(
                      AppIconAssets.unitNotes,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LearningPath extends StatelessWidget {
  const _LearningPath({
    required this.subjects,
    required this.recommended,
    required this.onOpen,
  });

  final List<Subject> subjects;
  final RecommendedStudy recommended;
  final void Function(Subject subject, {String? initialTopicId}) onOpen;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Salam, ${AppScope.of(context).authRepository.currentUser?.displayName ?? 'dostum'}!',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (var i = 0; i < subjects.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: i.isEven ? Alignment.centerLeft : Alignment.centerRight,
            child: _PathNode(
              subject: subjects[i],
              active: subjects[i].id == recommended.subject.id,
              palette: palette,
              onTap: () => onOpen(subjects[i]),
            ),
          ),
          if (i < subjects.length - 1)
            SizedBox(
              height: 28,
              child: Align(
                alignment:
                    i.isEven ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  width: 3,
                  margin: EdgeInsets.only(
                    left: i.isEven ? 44 : 0,
                    right: i.isEven ? 0 : 44,
                  ),
                  color: palette.borderStrong,
                ),
              ),
            ),
        ],
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            const HazirolMascot(size: 58, mood: MascotMood.encouraging),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Növbəti dərsin hazırdır. İzi ilə davam et!',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: palette.muted,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PathNode extends StatelessWidget {
  const _PathNode({
    required this.subject,
    required this.active,
    required this.palette,
    required this.onTap,
  });

  final Subject subject;
  final bool active;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = palette.accentFor(subject.accentKey);
    final completed = subject.progress >= 1;
    return Semantics(
      button: true,
      label: '${subject.name} ${active ? 'növbəti dərs' : ''}',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          constraints: const BoxConstraints(minWidth: 220, minHeight: 68),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: active ? accent.primary : palette.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: active ? accent.primary : palette.borderStrong,
              width: active ? 2.5 : 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: active ? accent.shadow : palette.borderStrong,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: active
                    ? Colors.white.withValues(alpha: .22)
                    : accent.tint(palette.brightness),
                child: AppSvgIcon(
                  completed
                      ? AppIconAssets.nodeCheck
                      : subjectSvgFor(subject.iconKey),
                  size: 25,
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      active ? 'NÖVBƏTİ DƏRS' : 'MÖVZU',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: active ? Colors.white : palette.muted,
                            fontWeight: FontWeight.w800,
                            letterSpacing: .4,
                          ),
                    ),
                    Text(
                      subject.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: active ? Colors.white : palette.ink,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                  ],
                ),
              ),
              if (active) ...[
                const SizedBox(width: 8),
                const Icon(Icons.play_arrow_rounded, color: Colors.white),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SubjectCard extends StatefulWidget {
  const _SubjectCard({
    required this.subject,
    required this.onTap,
  });

  final Subject subject;
  final VoidCallback onTap;

  @override
  State<_SubjectCard> createState() => _SubjectCardState();
}

class _SubjectCardState extends State<_SubjectCard> {
  static const double _lip = 4;
  bool _pressed = false;

  MascotMood get _mascotMood {
    if (widget.subject.progress >= 1.0) return MascotMood.journeyComplete;
    if (widget.subject.progress > 0) return MascotMood.focus;
    return switch (widget.subject.iconKey) {
      'book' || 'language' => MascotMood.reading,
      'shapes' => MascotMood.discovery,
      _ => MascotMood.excited,
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = palette.accentFor(widget.subject.accentKey);
    final topOffset = _pressed ? _lip : 0.0;
    final bottomLip = _pressed ? 0.0 : _lip;
    final hasStarted =
        widget.subject.completedTopics > 0 || widget.subject.earnedStars > 0;

    return Semantics(
      button: true,
      label: widget.subject.name,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          AppHaptics.light();
          widget.onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 85),
          curve: Curves.easeOut,
          margin: EdgeInsets.only(top: topOffset, bottom: bottomLip),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: palette.borderStrong, width: 1.5),
            boxShadow: bottomLip > 0
                ? [
                    BoxShadow(
                      color: palette.borderStrong,
                      offset: Offset(0, bottomLip),
                      blurRadius: 0,
                    ),
                  ]
                : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Upper Duolingo-style mascot + speech bubble stage
              Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.md,
                  0,
                ),
                color: palette.surfaceElevated.withValues(alpha: 0.45),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: AppSpacing.md,
                              ),
                              decoration: BoxDecoration(
                                color: palette.surface,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.md),
                                border: Border.all(
                                  color: palette.border,
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                widget.subject.description,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: palette.ink,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ),
                            Positioned(
                              right: -5,
                              bottom: 10,
                              child: Transform.rotate(
                                angle: 0.785,
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: palette.surface,
                                    border: Border(
                                      top: BorderSide(
                                        color: palette.border,
                                        width: 1.5,
                                      ),
                                      right: BorderSide(
                                        color: palette.border,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    HazirolMascot(
                      size: 76,
                      mood: _mascotMood,
                      accent: accent,
                      showShadowPad: false,
                    ),
                  ],
                ),
              ),
              Divider(height: 1, thickness: 1.5, color: palette.border),
              // Lower module info band (Title + Range/Count badge + Progress/Action)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: accent.tint(palette.brightness),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: AppSvgIcon(
                            subjectSvgFor(widget.subject.iconKey),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            widget.subject.name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm + 2,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: palette.surfaceElevated,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            border: Border.all(color: palette.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const AppSvgIcon(
                                AppIconAssets.starFilled,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${widget.subject.completedTopics}/${widget.subject.topicCount} • ${widget.subject.earnedStars}/${widget.subject.maxStars}',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(
                                      fontSize: 12,
                                      color: palette.ink,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (hasStarted)
                      ChunkyProgressBar(
                        value: widget.subject.progress,
                        color: accent.primary,
                        height: 12,
                      )
                    else
                      Row(
                        children: [
                          Text(
                            'KEÇİD ET',
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  fontSize: 13,
                                  color: AppColors.info,
                                  letterSpacing: 0.4,
                                ),
                          ),
                          const SizedBox(width: 4),
                          const PhosphorIcon(
                            PhosphorIconsBold.caretRight,
                            size: 15,
                            color: AppColors.info,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
