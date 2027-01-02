import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/animated_stagger_item.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/core/design_system/widgets/load_state_illustration.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_leaderboard_repository.dart';
import 'package:hazirol_mobile/data/api/api_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/models/study_preferences.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/features/feed/api_feed_view.dart'
    show openPublicUserProfile;
import 'package:hazirol_mobile/features/leaderboard/league_header.dart';
import 'package:hazirol_mobile/features/games/widgets/featured_game_fab.dart';
import 'package:hazirol_mobile/features/leaderboard/podium.dart';
import 'package:hazirol_mobile/features/leaderboard/weekly_changes.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:hazirol_mobile/features/world/recap.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  /// Default promotion zone size when not overridden by the league tier.
  static const int promotionZoneSize = 10;

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen>
    with WidgetsBindingObserver {
  Timer? _weekTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleWeekRefresh();
  }

  void _scheduleWeekRefresh() {
    _weekTimer?.cancel();
    _weekTimer = Timer(BakuClock.untilNextWeek(DateTime.now()), () {
      if (!mounted) return;
      _loadBoardIfEligible(force: true);
      _scheduleWeekRefresh();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _scheduleWeekRefresh();
      _loadBoardIfEligible();
      setState(() {});
    }
  }

  LeaderboardBoardData? _board;
  DateTime? _loadedAt;
  Map<String, dynamic>? _podium;
  bool _podiumOpen = false;
  String? _podiumShown;
  bool _resultOpen = false;
  String? _resultShownId;

  void _showPodium(Map? current, Map? previous) {
    if (_podiumOpen || ModalRoute.of(context)?.isCurrent != true) return;
    _podiumOpen = true;
    final reduced = MediaQuery.disableAnimationsOf(context);
    Navigator.of(context)
        .push(PageRouteBuilder<void>(
          transitionDuration:
              reduced ? Duration.zero : const Duration(milliseconds: 180),
          reverseTransitionDuration:
              reduced ? Duration.zero : const Duration(milliseconds: 160),
          pageBuilder: (_, __, ___) =>
              Podium(current: current, previous: previous),
          transitionsBuilder: (_, opacity, __, child) =>
              FadeTransition(opacity: opacity, child: child),
        ))
        .whenComplete(() => _podiumOpen = false);
  }

  void _schedulePodium(BuildContext context, Map current, Map? previous) {
    final deps = _deps!;
    final account = deps.authRepository.currentUser?.accountKey;
    final tab = AppShellScope.maybeOf(context)?.selectedIndex;
    if (account == null ||
        (tab != null && tab != 2) ||
        ModalRoute.isCurrentOf(context) != true ||
        _podiumOpen ||
        _resultOpen ||
        !deps.studyPreferences.enabled(StudyOption.rankings) ||
        _podiumShown == '$account:${podiumDay(BakuClock.now())}') {
      return;
    }
    final board = _board;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !context.mounted ||
          board != _board ||
          _resultOpen ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      final selected = AppShellScope.maybeOf(context)?.selectedIndex;
      if (selected == null || selected == 2) {
        _podiumShown = '$account:${podiumDay(BakuClock.now())}';
        _showPodium(current, previous);
      }
    });
  }

  void _schedulePendingResult(
      BuildContext context, WeeklyLeagueResult result) {
    final tab = AppShellScope.maybeOf(context)?.selectedIndex;
    if ((tab != null && tab != 2) ||
        ModalRoute.isCurrentOf(context) != true ||
        _resultOpen ||
        _resultShownId == result.resultId) {
      return;
    }
    final board = _board;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !context.mounted || board != _board || _resultOpen) {
        return;
      }
      final selected = AppShellScope.maybeOf(context)?.selectedIndex;
      if (selected == null || selected == 2) {
        _resultShownId = result.resultId;
        _showWeeklyResultDialog(result);
      }
    });
  }

  Future<void> _showWeeklyResultDialog(WeeklyLeagueResult result) async {
    if (_resultOpen || !mounted) return;
    _resultOpen = true;
    final deps = _deps!;
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => _WeeklyLeagueResultDialog(
          result: result,
          onContinue: () async {
            try {
              await deps.leaderboardRepository
                  .acknowledgeResult(result.resultId);
            } catch (_) {
              // Keep the UI responsive even if the acknowledge request fails.
            }
            if (mounted) {
              setState(() {
                _board = _board?.withoutPendingResult();
              });
            }
            if (dialogContext.mounted) {
              Navigator.of(dialogContext).pop();
            }
          },
        ),
      );
    } finally {
      _resultOpen = false;
    }
  }

  bool _isLoading = false;
  ApiException? _loadError;
  String? _lastSyncSignature;
  String? _lastScope;
  Object? _lastWeek;
  int _loadSeq = 0;
  bool _active = false;

  void _socialChanged() {
    if (!mounted) return;
    final blocked = _deps?.socialRepository?.blockedIds ?? <String>{};
    setState(() {
      _board = _board?.visibleRows(blocked);
      _podium = null;
    });
    _loadBoardIfEligible(force: true);
  }

  AppDependencies? _deps;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final deps = AppScope.of(context);
    final tab = AppShellScope.maybeOf(context)?.selectedIndex;
    final active = tab == null || tab == 2;
    final entered = !_active && active;
    _active = active;
    if (_deps != deps) {
      _deps?.authRepository.changes.removeListener(_onSourceChanged);
      _deps?.progressRepository.changes.removeListener(_onSourceChanged);
      _deps?.rewards.removeListener(_onSourceChanged);
      _deps?.socialRepository?.socialRevision.removeListener(_socialChanged);
      _deps = deps;
      deps.authRepository.changes.addListener(_onSourceChanged);
      deps.progressRepository.changes.addListener(_onSourceChanged);
      deps.rewards.addListener(_onSourceChanged);
      deps.socialRepository?.socialRevision.addListener(_socialChanged);
      _loadBoardIfEligible();
    } else if (entered &&
        (_loadedAt == null ||
            BakuClock.now().difference(_loadedAt!) >=
                const Duration(minutes: 1))) {
      _loadBoardIfEligible(force: true);
    }
  }

  @override
  void dispose() {
    _weekTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _deps?.authRepository.changes.removeListener(_onSourceChanged);
    _deps?.progressRepository.changes.removeListener(_onSourceChanged);
    _deps?.rewards.removeListener(_onSourceChanged);
    _deps?.socialRepository?.socialRevision.removeListener(_socialChanged);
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
      _resultShownId = null;
    }

    final completedCount = deps.progressRepository.getCompletedQuizzesCount();
    if (user == null ||
        (completedCount < 2 &&
            deps.leaderboardRepository is! ApiLeaderboardRepository)) {
      return;
    }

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
    // An indexed tab can keep yesterday's results alive overnight.
    if (_board != null && !DateUtils.isSameDay(_loadedAt, BakuClock.now())) {
      _board = null;
    }
    final signature =
        '$scope|$week|${user.xpPoints}|${deps.rewards.state.streak}|$completedCount';
    if (signature == _lastSyncSignature &&
        (_isLoading || (!force && _board != null))) {
      return;
    }
    _lastSyncSignature = signature;
    final seq = ++_loadSeq;

    setState(() {
      _isLoading = _board == null;
      _loadError = null;
    });

    try {
      final raw =
          await deps.leaderboardRepository.getBoard(LeaderboardPeriod.weekly);
      if (!mounted || seq != _loadSeq) return;
      final social = deps.socialRepository;
      final loaded = raw.visibleRows(social?.blockedIds ?? <String>{});
      if (!mounted || seq != _loadSeq) return;
      final now = BakuClock.now();
      _loadedAt = now;
      _podium = loaded.eligible && loaded.status == LeagueBoardStatus.active
          ? podiumSnapshot(loaded, now)
          : null;
      if (loaded.eligible && loaded.status == LeagueBoardStatus.active) {
        deps.weeklyChanges.observe(scope, loaded, now, leagueXp: user.xpPoints);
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
    final limit = _board?.requiredQuizzesForEligibility;
    final requiredQuizzes = limit != null && limit > 0 ? limit : 2;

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
            final completedCount = _board?.completedDistinctQuizzes ??
                progress.getCompletedQuizzesCount();
            final offlineBeforeSync =
                deps.leaderboardRepository is! ApiLeaderboardRepository &&
                    progress is ApiProgressRepository &&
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
            if (deps.leaderboardRepository is! ApiLeaderboardRepository &&
                completedCount < requiredQuizzes) {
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

            if (board?.pendingResult != null) {
              _schedulePendingResult(context, board!.pendingResult!);
            }

            final status = board?.status ?? LeagueBoardStatus.active;
            if (status == LeagueBoardStatus.locked ||
                (board != null && !board.eligible)) {
              if (completedCount >= requiredQuizzes) {
                return Center(
                    child: TextButton.icon(
                        icon: const Icon(Icons.refresh),
                        label: const Text(
                            'Reytinqə giriş təsdiqlənmədi. Yenidən yoxla'),
                        onPressed: () => _loadBoardIfEligible(force: true)));
              }
              return _LeaderboardLockedGate(
                completedQuizzes: completedCount,
                requiredQuizzes: requiredQuizzes,
                onStartPractice: () =>
                    AppShellScope.maybeOf(context)?.selectTab(0),
              );
            }

            if (status == LeagueBoardStatus.optedOut) {
              return _LeagueStatusView(
                icon: PhosphorIconsFill.eyeSlash,
                title: 'Reytinqlər gizlidir',
                description:
                    'Həftəlik liqa yarışına qatılmaq üçün profil tənzimləmələrindən reytinqləri aktiv et.',
                actionLabel: 'YENİLƏ',
                onAction: () => _loadBoardIfEligible(force: true),
              );
            }

            final entries = board?.entries ?? const <LeaderboardEntry>[];
            final self = entries.where((e) => e.isCurrentUser).firstOrNull;
            final myRank = (board?.myPosition ?? 0) > 0
                ? board!.myPosition!
                : self?.position ?? 0;
            final previous = board?.previousPodium?.toSnapshotMap();
            final current =
                status == LeagueBoardStatus.active ? _podium : null;
            if (current != null && board?.pendingResult == null) {
              _schedulePodium(context, current, previous);
            }

            final user = deps.authRepository.currentUser;
            final tier = board?.myRankTier ?? self?.rankTier;
            final activeLeague = League.fromTier(tier) ?? League.bronze;
            final promoSize = board?.promotionZoneSize ?? 0;
            final demoSize = board?.demotionZoneSize ?? 0;

            final header = LeagueHeader(
              rankTier: tier,
              endsAt: board?.endsAt,
              promotionZoneSize: promoSize,
              demotionZoneSize: demoSize,
              onShowPodium: current != null || previous != null
                  ? () => _showPodium(current, previous)
                  : null,
            );

            if (status == LeagueBoardStatus.notJoined) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  Expanded(
                    child: _LeagueStatusView(
                      icon: PhosphorIconsFill.trophy,
                      title: 'Bu həftənin liqasına qoşul',
                      description:
                          'Cari həftənin 30 nəfərlik qrupuna daxil olmaq üçün 1 test tamamla və ilk XP-ni qazan.',
                      actionLabel: 'MƏŞQƏ BAŞLA',
                      actionIcon: PhosphorIconsFill.play,
                      onAction: () =>
                          AppShellScope.maybeOf(context)?.selectTab(0),
                    ),
                  ),
                ],
              );
            }

            if (status == LeagueBoardStatus.settling) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  Expanded(
                    child: _LeagueStatusView(
                      icon: PhosphorIconsFill.hourglassHigh,
                      title: 'Həftənin nəticələri hesablanır',
                      description:
                          'Yeni qruplar və liqa nəticələri hazırlanır. Bir neçə saniyə sonra yenilə.',
                      actionLabel: 'YENİLƏ',
                      onAction: () => _loadBoardIfEligible(force: true),
                    ),
                  ),
                ],
              );
            }

            final showPromotionZone = promoSize > 0 &&
                activeLeague != League.values.last &&
                entries.isNotEmpty;
            final showDemotionZone = demoSize > 0 &&
                activeLeague != League.bronze &&
                entries.length > demoSize;

            final periodXp = self?.xp ?? board?.myXp ?? 0;
            final extra = self == null && myRank > 0 && user != null
                ? LeaderboardEntry(
                    id: user.id,
                    name: user.fullName,
                    username: user.username,
                    xp: periodXp,
                    position: myRank,
                    isCurrentUser: true,
                    avatar: board?.myAvatar,
                    rankTier: tier,
                    photoFileId:
                        board?.myPhotoFileId ?? user.profilePhotoFileId,
                  )
                : null;

            return Stack(fit: StackFit.expand, children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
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
                          else if (entries.isEmpty && extra == null)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.xl),
                              child: Column(children: [
                                const RewardAnimation(RewardMotion.empty,
                                    size: 112),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                    'Bu həftə üçün hələ reytinq məlumatı yoxdur.',
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(color: palette.muted)),
                              ]),
                            )
                          else ...[
                            const SizedBox(height: 6),
                            ..._buildRankedRows(
                              entries: entries,
                              myRank: myRank,
                              appendSelf: extra,
                              promotionZoneSize: promoSize,
                              demotionZoneSize: demoSize,
                              showPromotionZone: showPromotionZone,
                              showDemotionZone: showDemotionZone,
                            ),
                          ],
                          const SizedBox(height: 100),
                        ]),
                      ],
                    ),
                  ),
                ],
              ),
              Positioned(
                right: 6,
                bottom: 10,
                child: FeaturedGameFab(
                  board: board,
                  onBoardRefresh: () => _loadBoardIfEligible(force: true),
                  animateEntrance:
                      board?.pairChallengeAnimationEnabled ?? true,
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }

  LeagueZone _resolveZone({
    required LeaderboardEntry entry,
    required int rank,
    required int totalCount,
    required int promotionZoneSize,
    required int demotionZoneSize,
    required bool showPromotionZone,
    required bool showDemotionZone,
  }) {
    if (entry.zone != null) return entry.zone!;
    if (showPromotionZone && rank <= promotionZoneSize) {
      return LeagueZone.promotion;
    }
    if (showDemotionZone && rank > totalCount - demotionZoneSize) {
      return LeagueZone.demotion;
    }
    return LeagueZone.safe;
  }

  List<Widget> _buildRankedRows({
    required List<LeaderboardEntry> entries,
    required int myRank,
    required LeaderboardEntry? appendSelf,
    required int promotionZoneSize,
    required int demotionZoneSize,
    required bool showPromotionZone,
    required bool showDemotionZone,
  }) {
    final widgets = <Widget>[];
    var promoDividerInserted = false;
    var demoDividerInserted = false;
    var animIndex = 0;
    final totalCount = entries.length;

    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final rank = entry.position > 0 ? entry.position : i + 1;
      final zone = _resolveZone(
        entry: entry,
        rank: rank,
        totalCount: totalCount,
        promotionZoneSize: promotionZoneSize,
        demotionZoneSize: demotionZoneSize,
        showPromotionZone: showPromotionZone,
        showDemotionZone: showDemotionZone,
      );

      if (showPromotionZone &&
          !promoDividerInserted &&
          zone != LeagueZone.promotion) {
        widgets.add(AnimatedStaggerItem(
          index: animIndex++,
          child: _PromotionZoneDivider(count: promotionZoneSize),
        ));
        promoDividerInserted = true;
      }

      if (showDemotionZone &&
          !demoDividerInserted &&
          zone == LeagueZone.demotion) {
        widgets.add(AnimatedStaggerItem(
          index: animIndex++,
          child: _DemotionZoneDivider(count: demotionZoneSize),
        ));
        demoDividerInserted = true;
      }

      widgets.add(AnimatedStaggerItem(
        index: animIndex++,
        child: _LeaderboardRowCard(
          rank: rank,
          entry: entry,
          zone: zone,
          zonesActive: showPromotionZone || showDemotionZone,
        ),
      ));
    }

    if (appendSelf != null) {
      final selfZone = _resolveZone(
        entry: appendSelf,
        rank: myRank,
        totalCount: totalCount,
        promotionZoneSize: promotionZoneSize,
        demotionZoneSize: demotionZoneSize,
        showPromotionZone: showPromotionZone,
        showDemotionZone: showDemotionZone,
      );
      if (showPromotionZone &&
          !promoDividerInserted &&
          selfZone != LeagueZone.promotion) {
        widgets.add(AnimatedStaggerItem(
          index: animIndex++,
          child: _PromotionZoneDivider(count: promotionZoneSize),
        ));
        promoDividerInserted = true;
      }
      if (showDemotionZone &&
          !demoDividerInserted &&
          selfZone == LeagueZone.demotion) {
        widgets.add(AnimatedStaggerItem(
          index: animIndex++,
          child: _DemotionZoneDivider(count: demotionZoneSize),
        ));
        demoDividerInserted = true;
      }
      widgets.add(_LeaderboardRowCard(
        rank: myRank,
        entry: appendSelf,
        zone: selfZone,
        zonesActive: showPromotionZone || showDemotionZone,
      ));
    }

    if (showPromotionZone && !promoDividerInserted) {
      widgets.add(AnimatedStaggerItem(
        index: animIndex++,
        child: _PromotionZoneDivider(count: promotionZoneSize),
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
  const _PromotionZoneDivider({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final color = _promotionAccentColor(context.palette);
    return Semantics(
      label: 'Yüksəlmə zonası',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.lg,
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
                    style: Theme.of(context)
                        .textTheme
                        .sectionLabel
                        .copyWith(color: color),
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

class _DemotionZoneDivider extends StatelessWidget {
  const _DemotionZoneDivider({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final color = context.palette.error;
    return Semantics(
      label: 'Düşmə zonası · Son $count',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.lg,
          ),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  PhosphorIconsFill.arrowFatDown,
                  color: color,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.md),
                Flexible(
                  child: Text(
                    'DÜŞMƏ ZONASI · SON $count',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .sectionLabel
                        .copyWith(color: color),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Icon(
                  PhosphorIconsFill.arrowFatDown,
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

class _LeagueStatusView extends StatelessWidget {
  const _LeagueStatusView({
    required this.icon,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onAction,
    this.actionIcon,
  });

  final IconData icon;
  final String title;
  final String description;
  final String actionLabel;
  final IconData? actionIcon;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: palette.primaryTint,
                shape: BoxShape.circle,
                border: Border.all(color: palette.borderStrong, width: 1.5),
              ),
              child: Icon(
                icon,
                size: 34,
                color: palette.brightness == Brightness.dark
                    ? AppColors.iziOrange
                    : const Color(0xFFA44D00),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                description,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: palette.muted,
                      height: 1.4,
                    ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: 240,
              child: TactileButton(
                label: actionLabel,
                icon: actionIcon,
                onPressed: onAction,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeeklyLeagueResultDialog extends StatefulWidget {
  const _WeeklyLeagueResultDialog({
    required this.result,
    required this.onContinue,
  });

  final WeeklyLeagueResult result;
  final Future<void> Function() onContinue;

  @override
  State<_WeeklyLeagueResultDialog> createState() =>
      _WeeklyLeagueResultDialogState();
}

class _WeeklyLeagueResultDialogState extends State<_WeeklyLeagueResultDialog> {
  bool _submitting = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final res = widget.result;
    final toLeague = League.fromTier(res.toTier) ?? League.bronze;
    final fromLeague = League.fromTier(res.fromTier) ?? League.bronze;

    final (title, subtitle, badgeColor) = switch (res.outcome) {
      LeagueOutcome.promoted => (
          '${toLeague.name} liqasına yüksəldin!',
          '${fromLeague.name} liqasında ${res.finalPosition}-ci yeri tutaraq növbəti pilləyə keçdin.',
          _promotionAccentColor(palette),
        ),
      LeagueOutcome.demoted => (
          '${toLeague.name} liqasına düşdün',
          'Ötən həftə ${res.finalPosition}-ci yerdə bitirdin. Bu həftə yenidən yüksələ bilərsən!',
          palette.error,
        ),
      LeagueOutcome.stayed => (
          '${toLeague.name} liqasında qaldın',
          'Ötən həftəni ${res.finalPosition}-ci yerdə başa vurdun.',
          palette.primary,
        ),
    };

    return Dialog(
      backgroundColor: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: BorderSide(color: palette.borderStrong, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 108,
              width: 90,
              child: LeagueCup(toLeague),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: palette.muted,
                    height: 1.35,
                  ),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: palette.surfaceElevated,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: palette.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '#${res.finalPosition} / ${res.cohortMemberCount}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: badgeColor,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Text(
                    '${res.finalXp} XP',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: palette.ink,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            ),
            if (res.rewardDiamonds > 0) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: palette.primaryTint,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppSvgIcon(AppIconAssets.diamond, size: 18),
                    const SizedBox(width: 6),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '+${res.rewardDiamonds} almaz mükafatı',
                          style:
                              Theme.of(context).textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            TactileButton(
              label: _submitting ? 'YÜKLƏNİR...' : 'DAVAM ET',
              onPressed: _submitting
                  ? null
                  : () async {
                      setState(() => _submitting = true);
                      await widget.onContinue();
                    },
            ),
          ],
        ),
      ),
    );
  }
}

class _LeaderboardRowCard extends StatelessWidget {
  const _LeaderboardRowCard({
    required this.rank,
    required this.entry,
    this.zone = LeagueZone.safe,
    this.zonesActive = false,
  });
  final int rank;
  final LeaderboardEntry entry;
  final LeagueZone zone;
  final bool zonesActive;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final me = entry.isCurrentUser;
    final defaultAccent = palette.brightness == Brightness.dark
        ? AppColors.primary
        : const Color(0xFF994500);
    final accent = zonesActive
        ? switch (zone) {
            LeagueZone.promotion => _promotionAccentColor(palette),
            LeagueZone.demotion => palette.error,
            LeagueZone.safe => defaultAccent,
          }
        : defaultAccent;
    final ordinaryRankColor = palette.brightness == Brightness.dark
        ? AppColors.iziOrange
        : const Color(0xFFA44D00);
    final rankColor = me
        ? accent
        : zonesActive
            ? switch (zone) {
                LeagueZone.promotion => _promotionAccentColor(palette),
                LeagueZone.demotion => palette.error,
                LeagueZone.safe => ordinaryRankColor,
              }
            : ordinaryRankColor;
    const colors = [
      AppColors.iziOrange,
      AppColors.primary,
      AppColors.secondaryLight,
      AppColors.primaryLight,
      Color(0xFF72D5CD)
    ];
    final xpBelowName = MediaQuery.sizeOf(context).width < 300 ||
        MediaQuery.textScalerOf(context).scale(14) > 20;
    final textTheme = Theme.of(context).textTheme;
    final xpText = Text(
      '${entry.xp} XP',
      style: (xpBelowName ? textTheme.compactValue : textTheme.listTitle)
          .copyWith(
        color: me ? accent : palette.muted,
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    final social = AppScope.maybeOf(context)?.socialRepository;
    final canOpenProfile = !me &&
        social != null &&
        entry.id.isNotEmpty &&
        !entry.isBot &&
        entry.publicProfileEnabled;
    return Material(
      color: me
          ? (palette.brightness == Brightness.dark
              ? const Color(0xFF202F36)
              : palette.surfaceElevated)
          : Colors.transparent,
      child: InkWell(
        onTap: canOpenProfile
            ? () => openPublicUserProfile(
                  context,
                  social,
                  SocialPerson(
                    userId: entry.id,
                    displayName: entry.name,
                    username: entry.username ?? '',
                    photoFileId: entry.photoFileId,
                    avatar: entry.avatar,
                    totalXp: entry.xp,
                    rankTier: entry.rankTier,
                  ),
                )
            : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Row(children: [
            SizedBox(width: 30, child: _RankMark(rank, rankColor)),
            const SizedBox(width: 10),
            MemberAvatar(
              userId: entry.id,
              initials: entry.initials,
              fallbackColor: colors[entry.id.hashCode % colors.length],
              size: 50,
              backdropScale: 0.78,
              matchBackdropToSize: true,
              avatar: entry.avatar,
              photoFileId: entry.photoFileId,
              isCurrentUser: me,
            ),
            const SizedBox(width: 14),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(entry.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.listTitle.copyWith(
                        color: me ? accent : palette.ink,
                        fontWeight: FontWeight.w700,
                      )),
                  if (xpBelowName) xpText,
                ])),
            const SizedBox(width: 8),
            if (!xpBelowName)
              ConstrainedBox(
                  constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * .28),
                  child: FittedBox(fit: BoxFit.scaleDown, child: xpText)),
          ]),
        ),
      ),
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
          padding: const EdgeInsets.only(top: 10.5),
          child: Icon(Icons.bookmark_rounded, color: rim, size: 21)),
      CircleAvatar(
          radius: 11.5,
          backgroundColor: rim,
          child: CircleAvatar(
              radius: 9,
              backgroundColor: center,
              child: Text('$rank',
                  style: TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w500,
                      fontSize: AppFontSize.xs)))),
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
