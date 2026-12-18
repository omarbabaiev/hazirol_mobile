import 'package:hazirol_mobile/features/rewards/demo/highlight_player.dart';
import 'package:hazirol_mobile/features/rewards/demo/highlights.dart';
import 'package:hazirol_mobile/features/leaderboard/weekly_changes.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/features/leaderboard/league_header.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/animated_stagger_item.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/load_state_illustration.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  LeaderboardBoardData? _board;
  bool _isLoading = false;
  ApiException? _loadError;
  String? _lastSyncSignature;
  String? _lastScope;
  int _loadSeq = 0;
  AppDependencies? _deps;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final deps = AppScope.of(context);
    if (_deps != deps) {
      _deps?.authRepository.changes.removeListener(_onSourceChanged);
      _deps?.progressRepository.changes.removeListener(_onSourceChanged);
      _deps?.rewards.removeListener(_onSourceChanged);
      _deps = deps;
      deps.authRepository.changes.addListener(_onSourceChanged);
      deps.progressRepository.changes.addListener(_onSourceChanged);
      deps.rewards.addListener(_onSourceChanged);
      _loadBoardIfEligible();
    }
  }

  @override
  void dispose() {
    _deps?.authRepository.changes.removeListener(_onSourceChanged);
    _deps?.progressRepository.changes.removeListener(_onSourceChanged);
    _deps?.rewards.removeListener(_onSourceChanged);
    super.dispose();
  }

  void _onSourceChanged() {
    _loadBoardIfEligible();
  }

  Future<void> _loadBoardIfEligible({bool force = false}) async {
    final deps = _deps;
    if (deps == null) return;
    final user = deps.authRepository.currentUser;
    final scope = '${user?.id}|${user?.activeTrackId}';
    if (_lastScope != scope) {
      _loadSeq++;
      deps.weeklyChanges.select(scope);
      _lastScope = scope;
      _board = null;
      _lastSyncSignature = null;
      _loadError = null;
    }

    final completedCount = deps.progressRepository.getCompletedQuizzesCount();
    if (completedCount < 2) return;

    final signature =
        '$scope|${user?.xpPoints}|${deps.rewards.state.streak}|$completedCount';
    if (!force && signature == _lastSyncSignature && _board != null) return;
    _lastSyncSignature = signature;
    final seq = ++_loadSeq;

    setState(() {
      _isLoading = _board == null;
      _loadError = null;
    });

    try {
      final loaded =
          await deps.leaderboardRepository.getBoard(LeaderboardPeriod.weekly);
      if (!mounted || seq != _loadSeq) return;
      if (user != null) {
        deps.weeklyChanges.observe(scope, loaded, DateTime.now());
      }
      setState(() {
        _board = loaded;
        _isLoading = false;
        _loadError = null;
      });
    } on ApiException catch (e) {
      if (!mounted || seq != _loadSeq) return;
      _lastSyncSignature = null;
      setState(() {
        _isLoading = false;
        _loadError = e;
      });
    } catch (_) {
      if (!mounted || seq != _loadSeq) return;
      _lastSyncSignature = null;
      setState(() {
        _isLoading = false;
        _loadError = const ApiException(
            message: 'Reytinq yüklənmədi. İnternet bağlantısını yoxla.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final deps = AppScope.of(context);
    const requiredQuizzes = 2;

    final screen = _screen(context, palette, deps, requiredQuizzes);
    final tab = AppShellScope.maybeOf(context)?.selectedIndex;
    return WeeklyCelebration(
        enabled: tab == null || tab == 2,
        changes: deps.weeklyChanges,
        child: screen);
  }

  Widget _screen(BuildContext context, AppPalette palette, AppDependencies deps,
      int requiredQuizzes) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([
            deps.authRepository.changes,
            deps.progressRepository.changes,
            deps.rewards,
          ]),
          builder: (context, _) {
            final completedCount =
                deps.progressRepository.getCompletedQuizzesCount();
            if (completedCount < requiredQuizzes) {
              return _LeaderboardLockedGate(
                completedQuizzes: completedCount,
                requiredQuizzes: requiredQuizzes,
                onStartPractice: () =>
                    AppShellScope.maybeOf(context)?.selectTab(0),
              );
            }

            if (_isLoading && _board == null) {
              return const Center(
                child: RewardAnimation(RewardMotion.loading, size: 108),
              );
            }

            final board = _board;
            if (board == null && _loadError != null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LoadStateIllustration(error: _loadError),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        _loadError!.message,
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
                        onPressed: () => _loadBoardIfEligible(force: true),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (board != null && !board.eligible) {
              return _LeaderboardLockedGate(
                completedQuizzes: completedCount,
                requiredQuizzes: requiredQuizzes,
                onStartPractice: () =>
                    AppShellScope.maybeOf(context)?.selectTab(0),
              );
            }

            final entries = board?.entries ?? const <LeaderboardEntry>[];
            final myRank = board?.myPosition ??
                () {
                  final idx = entries.indexWhere((e) => e.isCurrentUser);
                  return idx >= 0 ? idx + 1 : 0;
                }();
            final selfListed = entries.any((e) => e.isCurrentUser);

            final weeklyXp =
                entries.where((e) => e.isCurrentUser).firstOrNull?.xp ??
                    board?.myXp ??
                    0;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LeagueHeader(
                    xp: weeklyXp,
                    onShowCup: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                            builder: (_) => HighlightPlayer([
                                  HighlightItem(Highlight.promotion,
                                      from: weeklyXp,
                                      to: weeklyXp,
                                      sample: board?.isMock ?? true),
                                ]))),
                    onNewWeek: () => _loadBoardIfEligible(force: true)),
                if (board?.isMock == true)
                  const Center(child: Text('Nümunə reytinq')),
                Expanded(
                  child: IziRefreshScrollView(
                    onRefresh: () => _loadBoardIfEligible(force: true),
                    slivers: [
                      SliverList.list(children: [
                        if (_isLoading)
                          const Padding(
                            padding:
                                EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                            child: Center(
                                child: RewardAnimation(RewardMotion.loading,
                                    size: 88)),
                          )
                        else if (entries.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.xl),
                            child: Column(children: [
                              const RewardAnimation(RewardMotion.empty,
                                  size: 112),
                              const SizedBox(height: AppSpacing.sm),
                              Text('Bu dövr üçün hələ reytinq məlumatı yoxdur.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(color: palette.muted)),
                            ]),
                          )
                        else ...[
                          for (var i = 0; i < entries.length; i++)
                            AnimatedStaggerItem(
                              index: i,
                              child: _LeaderboardRowCard(
                                rank: entries[i].position > 0
                                    ? entries[i].position
                                    : i + 1,
                                entry: entries[i],
                              ),
                            ),
                          if (!selfListed &&
                              myRank > 0 &&
                              deps.authRepository.currentUser != null)
                            _LeaderboardRowCard(
                              rank: myRank,
                              entry: LeaderboardEntry(
                                id: deps.authRepository.currentUser!.id,
                                name: deps.authRepository.currentUser!.fullName,
                                xp: board?.myXp ??
                                    deps.authRepository.currentUser!.xpPoints,
                                position: myRank,
                                isCurrentUser: true,
                              ),
                            ),
                        ],
                        const SizedBox(height: AppSpacing.xxxl),
                      ]),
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

class _LeaderboardRowCard extends StatelessWidget {
  const _LeaderboardRowCard({required this.rank, required this.entry});
  final int rank;
  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final me = entry.isCurrentUser;
    final accent = palette.brightness == Brightness.dark
        ? AppColors.primary
        : const Color(0xFF994500);
    const colors = [
      AppColors.iziOrange,
      AppColors.primary,
      AppColors.secondaryLight,
      AppColors.primaryLight,
      Color(0xFF72D5CD)
    ];
    final detail = entry.streakDays == null
        ? entry.rankLabel
        : '${entry.streakDays} gün seriya';
    return Container(
      color: me ? palette.warningTint : null,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(children: [
        SizedBox(
            width: 30,
            child: _RankMark(
                rank,
                me
                    ? accent
                    : palette.brightness == Brightness.dark
                        ? const Color(0xFF72D5CD)
                        : AppColors.secondaryDark)),
        const SizedBox(width: 10),
        CircleAvatar(
            radius: 27,
            backgroundColor: me
                ? AppColors.iziOrange
                : colors[entry.id.hashCode % colors.length],
            child: Text(entry.initials,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.lightText, fontWeight: FontWeight.w900))),
        const SizedBox(width: 14),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(entry.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 18,
                  color: me ? accent : palette.ink,
                  fontWeight: FontWeight.w800)),
          if (detail != null && detail.isNotEmpty)
            Row(children: [
              AppSvgIcon(
                  entry.streakDays == null
                      ? AppIconAssets.xpGem
                      : AppIconAssets.streakFlame,
                  size: 15),
              const SizedBox(width: 4),
              Flexible(
                  child: Text(detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: palette.muted))),
            ]),
        ])),
        const SizedBox(width: 8),
        ConstrainedBox(
            constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * .28),
            child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('${entry.xp} XP',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: me ? accent : palette.muted,
                        fontSize: 18,
                        fontWeight: FontWeight.w800)))),
      ]),
    );
  }
}

class _RankMark extends StatelessWidget {
  const _RankMark(this.rank, this.accent);
  final int rank;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    if (rank < 1 || rank > 3) {
      return FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('$rank',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: accent, fontWeight: FontWeight.w900)));
    }
    final (rim, center, ink) = const [
      (AppColors.primary, AppColors.primaryLight, Color(0xFFA65B00)),
      (Color(0xFF9CB5C8), Color(0xFFDCEAF4), Color(0xFF526F87)),
      (AppColors.iziOrange, Color(0xFFFFD4A8), Color(0xFF994D0B)),
    ][rank - 1];
    return Stack(alignment: Alignment.topCenter, children: [
      Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Icon(Icons.bookmark_rounded, color: rim, size: 24)),
      CircleAvatar(
          radius: 13,
          backgroundColor: rim,
          child: CircleAvatar(
              radius: 10.5,
              backgroundColor: center,
              child: Text('$rank',
                  style: TextStyle(
                      color: ink, fontWeight: FontWeight.w900, fontSize: 14)))),
    ]);
  }
}

class _LeaderboardLockedGate extends StatelessWidget {
  const _LeaderboardLockedGate({
    required this.completedQuizzes,
    required this.requiredQuizzes,
    required this.onStartPractice,
  });

  final int completedQuizzes;
  final int requiredQuizzes;
  final VoidCallback onStartPractice;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final remaining =
        (requiredQuizzes - completedQuizzes).clamp(1, requiredQuizzes);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xxl,
          AppSpacing.xl,
          AppSpacing.xxl,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              constraints: const BoxConstraints(maxWidth: 320),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(color: palette.borderStrong, width: 1.5),
              ),
              clipBehavior: Clip.antiAlias,
              child: const Column(
                children: [
                  _LockedPreviewRow(
                    rank: 1,
                    medalColor: AppColors.primary,
                    avatarColor: AppColors.iziOrange,
                    initials: 'A',
                    barWidth: 72,
                    highlighted: false,
                  ),
                  _LockedPreviewRow(
                    rank: 2,
                    medalColor: Color(0xFF94A3B8),
                    avatarColor: AppColors.secondaryLight,
                    initials: 'S',
                    barWidth: 112,
                    highlighted: true,
                    showMascotBadge: true,
                  ),
                  _LockedPreviewRow(
                    rank: 3,
                    medalColor: AppColors.iziOrange,
                    avatarColor: AppColors.primary,
                    initials: 'M',
                    barWidth: 64,
                    highlighted: false,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      height: 1.32,
                    ),
                children: [
                  const TextSpan(text: 'Reytinq yarışına qoşulmaq üçün '),
                  TextSpan(
                    text: '$remaining test',
                    style: const TextStyle(color: AppColors.iziOrange),
                  ),
                  const TextSpan(text: ' tamamla!'),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '$completedQuizzes/$requiredQuizzes test tamamlanıb',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: palette.muted,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: 240,
              child: TactileButton(
                label: 'MƏŞQƏ BAŞLA',
                icon: PhosphorIconsFill.play,
                onPressed: onStartPractice,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LockedPreviewRow extends StatelessWidget {
  const _LockedPreviewRow({
    required this.rank,
    required this.medalColor,
    required this.avatarColor,
    required this.initials,
    required this.barWidth,
    required this.highlighted,
    this.showMascotBadge = false,
  });

  final int rank;
  final Color medalColor;
  final Color avatarColor;
  final String initials;
  final double barWidth;
  final bool highlighted;
  final bool showMascotBadge;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: highlighted ? palette.surfaceElevated : palette.surface,
        border: Border(
          bottom: rank < 3
              ? BorderSide(color: palette.border, width: 1)
              : BorderSide.none,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: medalColor,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$rank',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.lightText,
                    fontSize: 13,
                  ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: avatarColor.withValues(alpha: 0.25),
                child: Text(
                  initials,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: palette.ink,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              if (showMascotBadge)
                const Positioned(
                  right: -8,
                  top: -6,
                  child: HazirolMascot(
                    size: 24,
                    mood: MascotMood.happy,
                    showShadowPad: false,
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppSpacing.md),
          Container(
            width: barWidth,
            height: 12,
            decoration: BoxDecoration(
              color: palette.borderStrong.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
        ],
      ),
    );
  }
}
