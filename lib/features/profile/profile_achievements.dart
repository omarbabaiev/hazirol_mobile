import 'dart:async';
import 'package:hazirol_mobile/core/app_logger.dart';

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/data/api/api_progress_repository.dart';
import 'package:hazirol_mobile/features/achievements/achievement_store.dart';
import 'package:hazirol_mobile/features/achievements/medals.dart';
import 'package:hazirol_mobile/features/achievements/widgets/achievement_badge_art.dart';
import 'package:hazirol_mobile/features/achievements/widgets/achievement_detail_sheet.dart';
import 'package:hazirol_mobile/features/profile/personal_records.dart';

import 'collection_screen.dart';
import 'profile_medals.dart';
import 'profile_typography.dart';

enum _AchievementFilter { all, unlocked, locked, closest }

class ProfileAchievements extends StatefulWidget {
  const ProfileAchievements({
    super.key,
    this.tests = 0,
    this.xp = 0,
    this.streak = 0,
    this.expanded = false,
  });

  final int tests;
  final int xp;
  final int streak;
  final bool expanded;

  @override
  State<ProfileAchievements> createState() => _ProfileAchievementsState();
}

class _ProfileAchievementsState extends State<ProfileAchievements> {
  AppDependencies? _deps;
  int? _completedTopics;
  String? _topicAccount;
  int _loadSeq = 0;
  Timer? _refreshTimer;
  bool _syncFailed = false;
  String? _serverSummary;
  _AchievementFilter _filter = _AchievementFilter.all;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextDeps = AppScope.maybeOf(context);
    if (_deps != nextDeps) {
      _detachListeners();
      _deps = nextDeps;
      _attachListeners();
      _syncCatalogAndState();
    }
  }

  void _attachListeners() {
    final deps = _deps;
    if (deps == null) return;
    deps.authRepository.changes.addListener(_onSourceChanged);
    deps.progressRepository.changes.addListener(_onSourceChanged);
    deps.rewards.addListener(_onSourceChanged);
    deps.achievements.addListener(_onStoreChanged);
  }

  void _detachListeners() {
    final deps = _deps;
    if (deps == null) return;
    deps.authRepository.changes.removeListener(_onSourceChanged);
    deps.progressRepository.changes.removeListener(_onSourceChanged);
    deps.rewards.removeListener(_onSourceChanged);
    deps.achievements.removeListener(_onStoreChanged);
  }

  void _onSourceChanged() {
    // Profile, rewards and progress often finish during the same refresh.
    _refreshTimer?.cancel();
    ++_loadSeq;
    _refreshTimer =
        Timer(const Duration(milliseconds: 100), _syncCatalogAndState);
    if (mounted) setState(() {});
  }

  void _syncMedals() {
    final deps = _deps;
    final key = deps?.authRepository.currentUser?.accountKey;
    if (deps == null || key == null || key.isEmpty) return;
    final saved = deps.achievements.medals(key);
    final earned = Medal.earned(_buildReport(), saved);
    if (earned.any((m) => !saved.contains(m.name))) {
      unawaited(deps.achievements
          .awardMedals(key, earned.map((m) => m.name))
          .catchError(
              (Object e) => debugPrint('Medal save failed: ${e.runtimeType}')));
    }
  }

  Future<void> _syncServerMedals(AppDependencies deps, int seq) async {
    final extras = deps.extrasRepository;
    final key = deps.authRepository.currentUser?.accountKey;
    if (extras == null || key == null || key.isEmpty) return;
    try {
      await Future.wait([
        extras.fetchEarnedMedals().then((earned) async {
          if (mounted && seq == _loadSeq && earned.isNotEmpty) {
            await deps.achievements.awardMedals(key, earned);
          }
        }),
        extras.fetchAchievements().then((data) {
          if (!mounted || seq != _loadSeq) return;
          final unlocked = data?['unlockedCount'];
          final total = data?['totalCount'];
          if (unlocked is! int ||
              total is! int ||
              unlocked < 0 ||
              total < unlocked) {
            throw const FormatException('Invalid achievement counts');
          }
          setState(() => _serverSummary = '$unlocked / $total');
        }),
      ]);
    } catch (e) {
      logIgnoredError('profile.medals', e);
      if (mounted && seq == _loadSeq) setState(() => _syncFailed = true);
    }
  }

  void _onStoreChanged() {
    _syncMedals();
    if (mounted) setState(() {});
  }

  Future<void> _syncCatalogAndState() async {
    final deps = _deps;
    if (deps == null) return;
    final seq = ++_loadSeq;
    _syncFailed = false;
    final user = deps.authRepository.currentUser;

    if (_topicAccount != user?.accountKey) {
      _topicAccount = user?.accountKey;
      _completedTopics = null;
      _serverSummary = null;
    }
    if (user != null) {
      unawaited(
        deps.achievements
            .syncFromLiveState(
              accountKey: user.accountKey,
              wallet: deps.rewards.state,
              dailySolved: deps.progressRepository.getDailySolvedCount(),
              dailyGoal: deps.rewards.state.goalFor(user.dailyGoalQuestions),
            )
            .catchError((Object e) =>
                logIgnoredError('profile_achievements.cache_update', e)),
      );
    }

    final progress = deps.progressRepository;
    if (progress is ApiProgressRepository) {
      final cached = progress.cachedCompletedTopicsCount;
      if (cached > 0 && mounted) {
        setState(() => _completedTopics = cached);
      }
    }

    _syncMedals();
    unawaited(_syncServerMedals(deps, seq));
    try {
      final subjects = await deps.catalogRepository.getSubjects();
      if (!mounted || seq != _loadSeq) return;
      final completed =
          subjects.fold<int>(0, (sum, s) => sum + s.completedTopics);
      if (user != null) {
        unawaited(
          deps.achievements
              .cacheCompletedTopics(user.accountKey, completed)
              .catchError((Object e) =>
                  logIgnoredError('profile_achievements.cache_update', e)),
        );
      }
      if (_completedTopics != completed) {
        setState(() => _completedTopics = completed);
        _syncMedals();
      }
    } catch (e) {
      logIgnoredError('profile.topics', e);
      if (mounted && seq == _loadSeq) setState(() => _syncFailed = true);
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _detachListeners();
    super.dispose();
  }

  AchievementReport _buildReport() {
    final deps = _deps;
    if (deps == null) {
      return AchievementEvaluator.evaluate(
        fallbackTests: widget.tests,
        fallbackXp: widget.xp,
        fallbackStreak: widget.streak,
      );
    }
    return AchievementEvaluator.evaluate(
      user: deps.authRepository.currentUser,
      progress: deps.progressRepository,
      wallet: deps.rewards.state,
      store: deps.achievements,
      completedTopicsCount: _completedTopics,
      fallbackTests: widget.tests,
      fallbackXp: widget.xp,
      fallbackStreak: widget.streak,
    );
  }

  void _openExpanded() {
    Sfx.tap();
    AppHaptics.light();
    final shell = AppShellScope.maybeOf(context);
    final screen = ProfileAchievements(
      tests: widget.tests,
      xp: widget.xp,
      streak: widget.streak,
      expanded: true,
    );
    // The new route sits above the tab shell. Keep practice navigation available.
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => shell == null
          ? screen
          : AppShellScope(
              selectedIndex: shell.selectedIndex,
              selectTab: shell.selectTab,
              child: screen,
            ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final report = _buildReport();
    if (!widget.expanded) {
      final store = _deps?.achievements;
      final key = _deps?.authRepository.currentUser?.accountKey;
      final saved = key == null ? <String>{} : store!.medals(key);
      final earned = Medal.earned(report, saved);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PersonalRecords(report: report),
          const SizedBox(height: 28),
          ProfileMedals(report: report, earned: earned),
          const SizedBox(height: 28),
          _PreviewCard(
              report: report,
              onOpenAll: _openExpanded,
              summary: _syncFailed ? null : _serverSummary),
          if (_syncFailed)
            TextButton.icon(
                onPressed: _syncCatalogAndState,
                icon: const Icon(Icons.refresh),
                label: const Text(
                    'Nailiyyətlər tam yenilənmədi. Yenidən cəhd et')),
        ],
      );
    }
    return _ExpandedAchievementsScaffold(
      report: report,
      filter: _filter,
      onFilterChanged: (next) => setState(() => _filter = next),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.report,
    required this.onOpenAll,
    this.summary,
  });

  final AchievementReport report;
  final VoidCallback onOpenAll;
  final String? summary;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final preview = report.previewSelection(3);
    return InkWell(
      onTap: onOpenAll,
      borderRadius: BorderRadius.circular(12),
      child: Column(children: [
        Row(children: [
          Expanded(child: Text('Nailiyyətlər', style: profileHeading(context))),
          Text('${report.unlockedCount} / ${report.items.length}',
              style: profileHeading(context)),
          Icon(Icons.chevron_right_rounded, color: p.muted),
        ]),
        if (summary != null &&
            summary != '${report.unlockedCount} / ${report.items.length}')
          Text('Serverdə təsdiqlənən nailiyyətlər · $summary'),
        const SizedBox(height: 12),
        Row(children: [
          for (final item in preview)
            Expanded(
                child: Semantics(
                    label: '${item.displayTitle}, ${item.tierLabel}',
                    child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: AchievementBadgeArt.collection(
                                progress: item, size: 96))))),
        ]),
      ]),
    );
  }
}

class _ExpandedAchievementsScaffold extends StatelessWidget {
  const _ExpandedAchievementsScaffold({
    required this.report,
    required this.filter,
    required this.onFilterChanged,
  });

  final AchievementReport report;
  final _AchievementFilter filter;
  final ValueChanged<_AchievementFilter> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    final filtered = switch (filter) {
      _AchievementFilter.all => report.items,
      _AchievementFilter.closest =>
        report.items.where((i) => !i.isMaxed && i.value > 0).toList()
          ..sort((a, b) => b.progressToNext.compareTo(a.progressToNext)),
      _AchievementFilter.unlocked =>
        report.items.where((i) => i.isUnlocked).toList(),
      _AchievementFilter.locked =>
        report.items.where((i) => !i.isUnlocked).toList(),
    };

    return CollectionScreen(
      title: 'Nailiyyətlər',
      earned: report.unlockedCount,
      total: report.items.length,
      controls: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppSvgIcon(AppIconAssets.starFilled, size: 20),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    '${report.earnedTiers} / ${report.totalTiers} pillə',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: context.palette.muted,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final f in _AchievementFilter.values)
                _FilterChip(
                  label: switch (f) {
                    _AchievementFilter.all => 'Hamısı',
                    _AchievementFilter.closest => 'Hədəfə yaxın',
                    _AchievementFilter.unlocked => 'Açıq',
                    _AchievementFilter.locked => 'Kilidli',
                  },
                  selected: filter == f,
                  onTap: () {
                    AppHaptics.select();
                    onFilterChanged(f);
                  },
                ),
            ],
          ),
        ],
      ),
      empty: _EmptyFilterCard(filter: filter),
      itemCount: filtered.length,
      itemBuilder: (context, index, size) {
        final item = filtered[index];
        return CollectionTile(
          title: item.displayTitle,
          status:
              '${item.tierLabel}, ${item.isMaxed ? "Tamamlandı" : item.progressText}',
          earned: item.isUnlocked,
          art: AchievementBadgeArt.collection(progress: item, size: size),
          onTap: () => showAchievementDetail(context, item),
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? p.primaryTint : p.canvas,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: selected ? p.primary : p.border,
              width: 1.5,
            ),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontSize: AppFontSize.xs,
                  fontWeight: FontWeight.w800,
                  color: selected ? p.ink : p.muted,
                ),
          ),
        ),
      ),
    );
  }
}

class _EmptyFilterCard extends StatelessWidget {
  const _EmptyFilterCard({required this.filter});

  final _AchievementFilter filter;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final msg = filter == _AchievementFilter.closest
        ? 'Hazırda yarımçıq pillə yoxdur.'
        : filter == _AchievementFilter.unlocked
            ? 'Hələ açılmış nailiyyət yoxdur. İlk testini bitirib kolleksiyanı aç!'
            : 'Təbriklər! Artıq bütün nişanların kilidini açmısan!';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border, width: 1.5),
      ),
      child: Column(
        children: [
          HazirolMascot(
            size: 86,
            mood: filter == _AchievementFilter.unlocked
                ? MascotMood.encouraging
                : MascotMood.celebrating,
            showShadowPad: false,
          ),
          const SizedBox(height: 10),
          Text(
            msg,
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: p.muted),
          ),
        ],
      ),
    );
  }
}
