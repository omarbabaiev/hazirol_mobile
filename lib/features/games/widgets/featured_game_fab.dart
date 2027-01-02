import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/models/game_models.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:hazirol_mobile/features/games/blitz_game_screen.dart';
import 'package:hazirol_mobile/features/games/true_false_game_screen.dart';
import 'package:hazirol_mobile/features/leaderboard/pair_challenge.dart';

/// Leaderboard-only floating action button supporting weekly UTC+4 rotation.
/// - In live mode (`ApiAuthRepository`): strictly backend-driven with zero mock
///   fallback; renders `catalog.leaderboardFab` (or legacy backend
///   `board.pairChallenge` when `!board.isMock && board.pairChallengeEnabled`).
/// - In local/demo mode: uses `MockGamesRepository` via `catalog.leaderboardFab`.
class FeaturedGameFab extends StatefulWidget {
  const FeaturedGameFab({
    super.key,
    this.board,
    this.onBoardRefresh,
    this.animateEntrance = true,
  });

  final LeaderboardBoardData? board;
  final Future<void> Function()? onBoardRefresh;
  final bool animateEntrance;

  @override
  State<FeaturedGameFab> createState() => _FeaturedGameFabState();
}

class _FeaturedGameFabState extends State<FeaturedGameFab> {
  GameConfig? _config;
  bool _loaded = false;
  bool _loadFailed = false;
  String? _scope;
  Listenable? _authChanges;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final deps = AppScope.of(context);
    final nextScope =
        '${deps.authRepository.currentUser?.id}|${deps.authRepository.currentUser?.activeTrackId}';
    if (_authChanges != deps.authRepository.changes) {
      _authChanges?.removeListener(_onAuthChanged);
      _authChanges = deps.authRepository.changes..addListener(_onAuthChanged);
    }
    if (_scope != nextScope) {
      _scope = nextScope;
      _config = null;
      _loaded = false;
      _loadFailed = false;
      _load();
    }
  }

  void _onAuthChanged() {
    if (!mounted) return;
    final deps = AppScope.of(context);
    final nextScope =
        '${deps.authRepository.currentUser?.id}|${deps.authRepository.currentUser?.activeTrackId}';
    if (nextScope != _scope) {
      _scope = nextScope;
      _config = null;
      _loaded = false;
      _loadFailed = false;
      _load();
    }
  }

  @override
  void dispose() {
    _authChanges?.removeListener(_onAuthChanged);
    super.dispose();
  }

  Future<void> _load() async {
    final expectedScope = _scope;
    try {
      final catalog = await AppScope.of(context).gamesRepository.getCatalog();
      if (!mounted || _scope != expectedScope) return;
      setState(() {
        _config = catalog.leaderboardFab;
        _loaded = true;
        _loadFailed = false;
      });
    } catch (_) {
      if (!mounted || _scope != expectedScope) return;
      setState(() {
        _config = null;
        _loaded = true;
        _loadFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tab = AppShellScope.maybeOf(context)?.selectedIndex;
    if (tab != null && tab != 2) return const SizedBox.shrink();

    final isLive =
        AppScope.maybeOf(context)?.authRepository is ApiAuthRepository;
    final cfg = _config;

    if (cfg == null) {
      // Strictly no mock/hardcoded fallback in live mode.
      if (isLive) {
        final legacyBoard = widget.board;
        if (_loaded &&
            _loadFailed &&
            legacyBoard != null &&
            !legacyBoard.isMock &&
            legacyBoard.pairChallengeEnabled) {
          return PairChallengeButton(
            board: legacyBoard,
            onBoardRefresh: widget.onBoardRefresh,
            animateEntrance: widget.animateEntrance,
          );
        }
        return const SizedBox.shrink();
      }
      if (!_loaded) return const SizedBox.shrink();
      return PairChallengeButton(
        board: widget.board,
        onBoardRefresh: widget.onBoardRefresh,
        animateEntrance: widget.animateEntrance,
      );
    }

    if (cfg.eligibilityState == EligibilityState.hidden ||
        cfg.eligibilityState == EligibilityState.contentNotReady) {
      return const SizedBox.shrink();
    }

    if (cfg.eligibilityState == EligibilityState.lockedPreview) {
      return Semantics(
        button: true,
        label: cfg.lockReason ?? '1 dərs bitir, oyunu aç',
        child: GestureDetector(
          onTap: () {
            AppShellScope.maybeOf(context)?.selectTab(0);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(cfg.lockReason ?? '1 dərs bitir → oyunu aç'),
              ),
            );
          },
          child: Opacity(
            opacity: 0.72,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: context.palette.surfaceElevated,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: context.palette.borderStrong,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    Icons.lock_rounded,
                    color: context.palette.muted,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: context.palette.surfaceElevated,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: context.palette.borderStrong),
                  ),
                  child: const Text(
                    '1 dərs bitir',
                    style: TextStyle(
                      fontSize: AppFontSize.xs,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (cfg.gameCode == GameCode.pairMatch) {
      return PairChallengeButton(
        board: widget.board,
        onBoardRefresh: () async {
          await widget.onBoardRefresh?.call();
          await _load();
        },
        animateEntrance: cfg.entranceAnimationEnabled && widget.animateEntrance,
        configOverride: cfg,
      );
    }

    final isPracticeOnly =
        cfg.eligibilityState == EligibilityState.dailyCapPracticeOnly;
    final isBlitz = cfg.gameCode == GameCode.blitz;
    final color = isBlitz ? const Color(0xFF7B3FE4) : const Color(0xFFFF8D22);
    final shadow = isBlitz ? const Color(0xFF5324A4) : const Color(0xFFC55D05);
    final label = isPracticeOnly ? '0 XP · Məşq' : '+${cfg.maxXp} XP';

    return Semantics(
      button: true,
      label: '${cfg.title}, $label',
      child: GestureDetector(
        key: Key('featured_fab_${cfg.gameCode.apiValue}'),
        onTap: () {
          AppScope.of(context).energy.sync();
          Navigator.of(context).push(MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => isBlitz
                ? BlitzGameScreen(
                    placement: GamePlacement.leaderboardFab,
                    energyCost: cfg.energyCost,
                    timeLimitSec: cfg.timeLimitSec ?? 105,
                    levelXp: cfg.levelXp.isNotEmpty
                        ? cfg.levelXp
                        : const [10, 20, 40],
                    timeBoostPriceDiamonds: cfg.timeBoostPriceDiamonds,
                    timeBoostAddSec: cfg.timeBoostAddSec,
                    onFinished: () {
                      widget.onBoardRefresh?.call();
                      _load();
                    },
                  )
                : TrueFalseGameScreen(
                    placement: GamePlacement.leaderboardFab,
                    energyCost: cfg.energyCost,
                    timeLimitSec: cfg.timeLimitSec ?? 90,
                    levelXp: cfg.levelXp.isNotEmpty
                        ? cfg.levelXp
                        : const [10, 15, 30],
                    timeBoostPriceDiamonds: cfg.timeBoostPriceDiamonds,
                    timeBoostAddSec: cfg.timeBoostAddSec,
                    onFinished: () {
                      widget.onBoardRefresh?.call();
                      _load();
                    },
                  ),
          ));
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: [
                  BoxShadow(color: shadow, offset: const Offset(0, 4)),
                ],
              ),
              child: Icon(
                isBlitz ? Icons.bolt_rounded : Icons.flaky_rounded,
                color: Colors.white,
                size: 32,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(color: shadow, offset: const Offset(0, 3)),
                ],
              ),
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: AppFontSize.sm,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
