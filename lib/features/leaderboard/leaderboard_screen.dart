import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/data/api/api_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:hazirol_mobile/features/rewards/highlight_player.dart';
import 'package:hazirol_mobile/features/rewards/highlights.dart';
import 'package:hazirol_mobile/features/leaderboard/weekly_changes.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/features/leaderboard/league_header.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/animated_stagger_item.dart';
import 'package:hazirol_mobile/core/design_system/widgets/load_state_illustration.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  /// Number of top positions promoted to the next league each week.
  static const int promotionZoneSize = 10;

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  LeaderboardBoardData? _board;
  bool _isLoading = false;
  ApiException? _loadError;
  String? _lastSyncSignature;
  String? _lastScope;
  Object? _lastWeek;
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
    final scope = '${user?.accountKey}|${user?.activeTrackId}';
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

    final progress = deps.progressRepository;
    final week = progress is LocalProgressRepository
        ? progress.weekStart
        : BakuClock.monday(BakuClock.now());
    if (_lastWeek != week) {
      _lastWeek = week;
      _board = null;
      _lastSyncSignature = null;
      deps.weeklyChanges.resetWeek();
    }
    final signature =
        '$scope|$week|${user?.xpPoints}|${deps.rewards.state.streak}|$completedCount';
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
        deps.weeklyChanges
            .observe(scope, loaded, BakuClock.now(), leagueXp: user.xpPoints);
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
            final progress = deps.progressRepository;
            final completedCount = progress.getCompletedQuizzesCount();
            final offlineBeforeSync = progress is ApiProgressRepository &&
                !progress.hasSyncedHistory &&
                progress.lastSyncFailed &&
                completedCount < requiredQuizzes;
            if (offlineBeforeSync) {
              final err = progress.lastSyncError ??
                  const ApiException(
                    message: 'Reytinq yüklənmədi. İnternet bağlantısını yoxla.',
                  );
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LoadStateIllustration(error: err),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        err.message,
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
                        onPressed: () async {
                          await progress.syncRemote(force: true);
                          if (mounted) _loadBoardIfEligible(force: true);
                        },
                      ),
                    ],
                  ),
                ),
              );
            }
            if (completedCount < requiredQuizzes) {
              return _LeaderboardLockedGate(
                completedQuizzes: completedCount,
                requiredQuizzes: requiredQuizzes,
                onStartPractice: () =>
                    AppShellScope.maybeOf(context)?.selectTab(0),
              );
            }

            if (_isLoading && _board == null) {
              return const IziLeaderboardSkeleton();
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

            final leagueXp = deps.authRepository.currentUser?.xpPoints ?? 0;
            final showPromotionZone =
                League.forXp(leagueXp) != League.values.last;
            final weeklyXp =
                entries.where((e) => e.isCurrentUser).firstOrNull?.xp ??
                    board?.myXp ??
                    0;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LeagueHeader(
                    xp: leagueXp,
                    onShowCup: () => Navigator.push(
                        context,
                        HighlightPlayer.route(context, [
                          HighlightItem(Highlight.promotion,
                              from: leagueXp,
                              to: leagueXp,
                              sample: board?.isMock ?? true),
                        ])),
                    onNewWeek: () => _loadBoardIfEligible(force: true)),
                Center(
                    child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                            '${board?.isMock == true ? "Nümunə reytinq · " : ""}Bu həftə $weeklyXp XP',
                            textAlign: TextAlign.center))),
                Expanded(
                  child: IziRefreshScrollView(
                    onRefresh: () => _loadBoardIfEligible(force: true),
                    slivers: [
                      SliverList.list(children: [
                        if (_isLoading)
                          const IziLeaderboardSkeleton(
                            includeHeader: false,
                            rows: 6,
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
                        else
                          ..._buildRankedRows(
                            entries: entries,
                            myRank: myRank,
                            appendSelf: !selfListed &&
                                    myRank > 0 &&
                                    deps.authRepository.currentUser != null
                                ? LeaderboardEntry(
                                    id: deps.authRepository.currentUser!.id,
                                    name: deps
                                        .authRepository.currentUser!.fullName,
                                    xp: weeklyXp,
                                    position: myRank,
                                    isCurrentUser: true,
                                    avatar: board?.myAvatar,
                                    photoFileId: board?.myPhotoFileId ??
                                        deps.authRepository.currentUser!
                                            .profilePhotoFileId,
                                  )
                                : null,
                            showPromotionZone: showPromotionZone,
                          ),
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

  List<Widget> _buildRankedRows({
    required List<LeaderboardEntry> entries,
    required int myRank,
    required LeaderboardEntry? appendSelf,
    required bool showPromotionZone,
  }) {
    final widgets = <Widget>[];
    var dividerInserted = false;
    var animIndex = 0;

    for (var i = 0; i < entries.length; i++) {
      final rank = entries[i].position > 0 ? entries[i].position : i + 1;
      final inZone = rank <= LeaderboardScreen.promotionZoneSize;
      if (showPromotionZone && !dividerInserted && !inZone) {
        widgets.add(AnimatedStaggerItem(
          index: animIndex++,
          child: const _PromotionZoneDivider(),
        ));
        dividerInserted = true;
      }
      widgets.add(AnimatedStaggerItem(
        index: animIndex++,
        child: _LeaderboardRowCard(
          rank: rank,
          entry: entries[i],
          inPromotionZone: inZone,
          promotionZoneActive: showPromotionZone,
        ),
      ));
    }

    if (appendSelf != null) {
      final selfInZone = myRank <= LeaderboardScreen.promotionZoneSize;
      if (showPromotionZone && !dividerInserted && !selfInZone) {
        widgets.add(AnimatedStaggerItem(
          index: animIndex++,
          child: const _PromotionZoneDivider(),
        ));
        dividerInserted = true;
      }
      widgets.add(_LeaderboardRowCard(
        rank: myRank,
        entry: appendSelf,
        inPromotionZone: selfInZone,
        promotionZoneActive: showPromotionZone,
      ));
    }

    if (showPromotionZone && !dividerInserted) {
      widgets.add(AnimatedStaggerItem(
        index: animIndex++,
        child: const _PromotionZoneDivider(),
      ));
    }

    return widgets;
  }
}

Color _promotionAccentColor(AppPalette palette) =>
    palette.brightness == Brightness.dark
        ? palette.success
        : const Color(0xFF2F7A00);

class _PromotionZoneDivider extends StatelessWidget {
  const _PromotionZoneDivider();

  @override
  Widget build(BuildContext context) {
    final color = _promotionAccentColor(context.palette);
    return Semantics(
      label: 'Yüksəlmə zonası',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xl,
          ),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  PhosphorIconsFill.arrowFatUp,
                  color: color,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.md),
                Flexible(
                  child: Text(
                    'YÜKSƏLMƏ ZONASI',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: color,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.9,
                        ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Icon(
                  PhosphorIconsFill.arrowFatUp,
                  color: color,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LeaderboardRowCard extends StatelessWidget {
  const _LeaderboardRowCard({
    required this.rank,
    required this.entry,
    this.inPromotionZone = false,
    this.promotionZoneActive = false,
  });
  final int rank;
  final LeaderboardEntry entry;
  final bool inPromotionZone;
  final bool promotionZoneActive;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final me = entry.isCurrentUser;
    final accent = palette.brightness == Brightness.dark
        ? AppColors.primary
        : const Color(0xFF994500);
    final rankColor = me
        ? accent
        : promotionZoneActive
            ? (inPromotionZone ? _promotionAccentColor(palette) : palette.muted)
            : (palette.brightness == Brightness.dark
                ? const Color(0xFF72D5CD)
                : AppColors.secondaryDark);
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
        SizedBox(width: 30, child: _RankMark(rank, rankColor)),
        const SizedBox(width: 10),
        MemberAvatar(
          userId: entry.id,
          initials: entry.initials,
          fallbackColor: colors[entry.id.hashCode % colors.length],
          size: 54,
          avatar: entry.avatar,
          photoFileId: entry.photoFileId,
          isCurrentUser: me,
        ),
        const SizedBox(width: 14),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(entry.name,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 18,
                  color: me ? accent : palette.ink,
                  fontWeight: FontWeight.w500)),
          if (MediaQuery.sizeOf(context).width < 370 ||
              MediaQuery.textScalerOf(context).scale(14) > 18)
            Text('${entry.xp} XP',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: me ? accent : palette.muted,
                    )),
          if (detail != null && detail.isNotEmpty)
            Row(children: [
              AppSvgIcon(
                  entry.streakDays == null
                      ? AppIconAssets.xpBolt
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
        if (MediaQuery.sizeOf(context).width >= 370 &&
            MediaQuery.textScalerOf(context).scale(14) <= 18)
          ConstrainedBox(
              constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * .28),
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('${entry.xp} XP',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: me ? accent : palette.muted,
                          fontSize: 18,
                          fontWeight: FontWeight.w500)))),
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
                  ?.copyWith(color: accent, fontWeight: FontWeight.w500)));
    }
    final (rim, center, ink) = const [
      (AppColors.primary, AppColors.primaryLight, Color(0xFF8A4B00)),
      (Color(0xFF9CB5C8), Color(0xFFDCEAF4), Color(0xFF3F5A70)),
      (AppColors.iziOrange, Color(0xFFFFD4A8), Color(0xFF853E00)),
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
                      color: ink, fontWeight: FontWeight.w500, fontSize: 14)))),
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
    final user = AppScope.of(context).authRepository.currentUser;
    final local =
        AppScope.of(context).progressRepository is LocalProgressRepository;
    final remaining =
        (requiredQuizzes - completedQuizzes).clamp(1, requiredQuizzes);
    final userInitial = user != null && user.fullName.trim().isNotEmpty
        ? user.fullName.trim().characters.first.toUpperCase()
        : 'S';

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
              constraints: const BoxConstraints(maxWidth: 340),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(color: palette.borderStrong, width: 1.5),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  const _LockedPreviewRow(
                    rank: 1,
                    avatarId: 'preview_1',
                    avatarColor: AppColors.iziOrange,
                    initials: 'A',
                    nameBarWidth: 96,
                    subBarWidth: 58,
                    xpBarWidth: 44,
                    highlighted: false,
                  ),
                  _LockedPreviewRow(
                    rank: 2,
                    avatarId: user?.id ?? 'preview_2',
                    avatarColor: AppColors.primary,
                    initials: userInitial,
                    isCurrentUser: user != null,
                    nameBarWidth: 112,
                    subBarWidth: 66,
                    xpBarWidth: 48,
                    highlighted: true,
                  ),
                  const _LockedPreviewRow(
                    rank: 3,
                    avatarId: 'preview_3',
                    avatarColor: AppColors.secondaryLight,
                    initials: 'M',
                    nameBarWidth: 82,
                    subBarWidth: 50,
                    xpBarWidth: 38,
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
                    text: local
                        ? '$remaining fərqli testə'
                        : '$remaining fərqli test',
                    style: TextStyle(
                      color: palette.brightness == Brightness.dark
                          ? AppColors.iziOrange
                          : const Color(0xFF9C4900),
                    ),
                  ),
                  TextSpan(text: local ? ' cəhd et!' : ' tamamla!'),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              local
                  ? '$completedQuizzes/$requiredQuizzes fərqli testə cəhd etmisən'
                  : '$completedQuizzes/$requiredQuizzes fərqli test tamamlanıb',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: palette.muted,
                    fontWeight: FontWeight.w500,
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
    required this.avatarId,
    required this.avatarColor,
    required this.initials,
    required this.nameBarWidth,
    required this.subBarWidth,
    required this.xpBarWidth,
    required this.highlighted,
    this.isCurrentUser = false,
  });

  final int rank;
  final String avatarId;
  final Color avatarColor;
  final String initials;
  final double nameBarWidth;
  final double subBarWidth;
  final double xpBarWidth;
  final bool highlighted;
  final bool isCurrentUser;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = palette.brightness == Brightness.dark
        ? AppColors.primary
        : const Color(0xFF994500);
    final barColor = highlighted
        ? accent.withValues(alpha: 0.42)
        : palette.borderStrong.withValues(alpha: 0.68);
    final subColor = highlighted
        ? accent.withValues(alpha: 0.24)
        : palette.borderStrong.withValues(alpha: 0.4);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: highlighted ? palette.warningTint : palette.surface,
        border: Border(
          bottom: rank < 3
              ? BorderSide(color: palette.border, width: 1)
              : BorderSide.none,
        ),
      ),
      child: Row(
        children: [
          SizedBox(width: 30, child: _RankMark(rank, accent)),
          const SizedBox(width: 10),
          MemberAvatar(
            userId: avatarId,
            initials: initials,
            fallbackColor: avatarColor,
            size: 46,
            isCurrentUser: isCurrentUser,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: nameBarWidth,
                    height: 12,
                    decoration: BoxDecoration(
                      color: barColor,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: subBarWidth,
                    height: 8,
                    decoration: BoxDecoration(
                      color: subColor,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: xpBarWidth,
            height: 12,
            decoration: BoxDecoration(
              color: barColor,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
        ],
      ),
    );
  }
}
