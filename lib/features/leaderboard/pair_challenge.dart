import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/api/api_energy_controller.dart';
import 'package:hazirol_mobile/data/api/api_pair_challenge.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/models/game_models.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:hazirol_mobile/features/energy/challenge_energy_sheet.dart';
import 'package:hazirol_mobile/features/games/game_fx.dart';
import 'package:hazirol_mobile/features/games/widgets/game_exit_sheet.dart';
import 'package:hazirol_mobile/features/games/widgets/game_intro_screen.dart';
import 'package:hazirol_mobile/features/games/widgets/game_lobby_screen.dart';
import 'package:hazirol_mobile/features/games/widgets/game_timer_badge.dart';
import 'package:hazirol_mobile/features/games/widgets/game_timer_boost_pill.dart';
import 'package:hazirol_mobile/features/games/widgets/shake_wrapper.dart';
import 'package:hazirol_mobile/features/shop/diamond_sheet.dart';

const _red = Color(0xFFFF4545);
const _redDark = Color(0xFFD62D37);
const _practiceRewards = [15, 20, 25, 30, 35, 40, 45, 50, 60];
const _practiceTargets = [15, 20, 25, 30, 35, 40, 48, 56, 65];
const _defaultCost = 10;
const _defaultTimeLimitSec = 105;

/// Preserves the iconic red `Cütünü tap` fan-cards FAB on Leaderboard while
/// upgrading the game underneath to the canonical `PAIR_MATCH` experience
/// (and staying backward-compatible with legacy `pairChallenge` API payloads).
class PairChallengeButton extends StatelessWidget {
  const PairChallengeButton({
    super.key,
    this.animateEntrance = true,
    this.board,
    this.onBoardRefresh,
    this.configOverride,
  });

  final LeaderboardBoardData? board;
  final Future<void> Function()? onBoardRefresh;
  final bool animateEntrance;
  final GameConfig? configOverride;

  bool get local => configOverride == null && (board?.isMock ?? true);

  List<int> get rewards {
    if (configOverride != null && configOverride!.levelXp.isNotEmpty) {
      return configOverride!.levelXp;
    }
    return local ? _practiceRewards : board!.pairChallengeLevelXp;
  }

  int get maximum {
    if (configOverride != null) return configOverride!.maxXp;
    return local
        ? _practiceRewards.reduce((a, b) => a + b)
        : board!.pairChallengeMaxXp;
  }

  int get cost {
    if (configOverride != null) return configOverride!.energyCost;
    return local ? _defaultCost : board!.pairChallengeEnergyCost;
  }

  @override
  Widget build(BuildContext context) {
    final live = AppScope.maybeOf(context)?.authRepository is ApiAuthRepository;
    if ((live && local && configOverride == null) ||
        (configOverride == null && board?.pairChallengeEnabled == false) ||
        rewards.isEmpty ||
        cost < 0 ||
        maximum < 0 ||
        rewards.any((n) => n < 0)) {
      return const SizedBox.shrink();
    }
    // AppShell keeps inactive tabs mounted in an IndexedStack.
    final tab = AppShellScope.maybeOf(context)?.selectedIndex;
    if (tab != null && tab != 2) return const SizedBox.shrink();
    if (!animateEntrance || MediaQuery.disableAnimationsOf(context)) {
      return _button(context);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      child: _button(context),
      builder: (_, t, child) {
        final progress = Curves.easeOutBack.transform(t);
        return Transform.translate(
          offset: const Offset(58, 86) * (1 - progress),
          child: Transform.scale(
            scale: 0.65 + 0.35 * progress,
            child: Opacity(
              opacity: const Interval(0, 0.42).transform(t),
              child: child,
            ),
          ),
        );
      },
    );
  }

  Widget _button(BuildContext context) {
    final badgeLabel =
        configOverride?.eligibilityState == EligibilityState.dailyCapPracticeOnly
            ? '0 XP · Məşq'
            : '+$maximum XP';
    return Semantics(
      button: true,
      label: 'Cütünü tap, $badgeLabel',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          AppScope.of(context).energy.sync();
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              fullscreenDialog: true,
              builder: (_) => PairChallengeScreen(
                placement: GamePlacement.leaderboardFab,
                rewards: rewards,
                targets: configOverride?.levelTargets.isNotEmpty == true
                    ? configOverride!.levelTargets
                    : _practiceTargets,
                maximum: maximum,
                energyCost: cost,
                timeLimitSec:
                    configOverride?.timeLimitSec ?? _defaultTimeLimitSec,
                timeBoostPriceDiamonds:
                    configOverride?.timeBoostPriceDiamonds ?? 10,
                timeBoostAddSec: configOverride?.timeBoostAddSec ?? 30,
                onBoardRefresh: onBoardRefresh,
                useLegacyPairApi: configOverride == null && !local,
              ),
            ),
          );
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _Cards(width: 72),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _red,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(color: Color(0xffb12830), offset: Offset(0, 3)),
                ],
              ),
              child: Text(
                badgeLabel,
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

class _Cards extends StatelessWidget {
  const _Cards({required this.width});
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: width * .69,
        child: Stack(
          alignment: Alignment.center,
          children: [
            for (final side in [1, -1])
              Transform.translate(
                offset: Offset(side * width * .21, 0),
                child: Transform.rotate(
                  angle: side * .24,
                  child: Container(
                    width: width * .42,
                    height: width * .59,
                    decoration: BoxDecoration(
                      color: Color.lerp(Colors.white, _red, .09),
                      borderRadius: BorderRadius.circular(width * .07),
                      border: Border.all(color: _red, width: width * .018),
                      boxShadow: const [
                        BoxShadow(color: Colors.black26, offset: Offset(0, 3)),
                      ],
                    ),
                    child: Icon(
                      Icons.bolt_rounded,
                      color: _red,
                      size: width * .32,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

enum _PairStage { lobby, intro, playing }

/// Reusable red-themed `Cütünü tap` screen supporting:
/// - `LEADERBOARD_FAB` (9 levels, `15..60` = `320 XP`, `10` energy, `105s` timer)
/// - `PATH_SIDE_NODE` (3 stars, `15/20/30` = `65 XP`, `5` energy, `90s` timer)
/// - `PRACTICE_HUB` (untimed, `0` energy, `10 XP`)
/// - Legacy `ApiPairChallenge` 10-card fallback when [useLegacyPairApi] is true.
class PairChallengeScreen extends StatefulWidget {
  const PairChallengeScreen({
    super.key,
    this.placement = GamePlacement.leaderboardFab,
    this.rewards = _practiceRewards,
    this.targets = _practiceTargets,
    this.maximum = 320,
    this.energyCost = _defaultCost,
    this.timeLimitSec = _defaultTimeLimitSec,
    this.timeBoostPriceDiamonds = 10,
    this.timeBoostAddSec = 30,
    this.subjectId,
    this.topicId,
    this.onBoardRefresh,
    this.useLegacyPairApi = false,
  });

  final GamePlacement placement;
  final List<int> rewards;
  final List<int> targets;
  final int maximum;
  final int energyCost;
  final int timeLimitSec;
  final int timeBoostPriceDiamonds;
  final int timeBoostAddSec;
  final String? subjectId;
  final String? topicId;
  final Future<void> Function()? onBoardRefresh;
  final bool useLegacyPairApi;

  @override
  State<PairChallengeScreen> createState() => _PairChallengeScreenState();
}

class _PairChallengeScreenState extends State<PairChallengeScreen>
    with WidgetsBindingObserver {
  int level = 1;
  _PairStage _stage = _PairStage.lobby;
  bool busy = false;
  bool blocked = false;
  bool _boostBusy = false;
  bool _boostUsed = false;
  int _priceDiamonds = 10;
  int _earnedXp = 0;
  int _lastTickSec = -1;
  PairRound? legacyRound;
  GameAttempt? attempt;
  String? localId;
  Timer? _timer;
  Duration _remaining = Duration.zero;
  Duration _totalTime = const Duration(seconds: _defaultTimeLimitSec);
  DateTime? _deadlineUtc;

  late final AppDependencies deps = AppScope.of(context);
  late final String scope = _scope;
  ApiPairChallenge? legacyApi;

  bool get _isTimed => widget.placement != GamePlacement.practiceHub;
  int get _levels => widget.rewards.length;
  int _score(int lvl) => widget.rewards[(lvl - 1).clamp(0, _levels - 1)];
  int get _minimum => widget.energyCost;
  int get _result => legacyRound?.earned ?? (_earnedXp > 0 ? _earnedXp : widget.maximum);
  String get _localKey => 'local_pairs:$scope:${widget.placement.apiValue}';
  String get _scope {
    final user = deps.authRepository.currentUser;
    return '${user?.id}|${user?.activeTrackId}';
  }

  /// Splits 9 rewards into 3 stacked lobby tiers (`3 × 3`), or 1 tier otherwise.
  List<List<int>> get _tierRewards {
    if (widget.rewards.length == 9) {
      return [
        widget.rewards.sublist(0, 3),
        widget.rewards.sublist(3, 6),
        widget.rewards.sublist(6, 9),
      ];
    }
    return [widget.rewards];
  }

  int get _activeTierIndex =>
      widget.rewards.length == 9 ? ((level - 1) ~/ 3).clamp(0, 2) : 0;

  int get _activeStepInTier =>
      widget.rewards.length == 9 ? (level - 1) % 3 : (level - 1);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _priceDiamonds = widget.timeBoostPriceDiamonds;
    _totalTime = Duration(seconds: widget.timeLimitSec);
    _remaining = _totalTime;
    GameFx.preload();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = deps.authRepository;
    if (widget.useLegacyPairApi && auth is ApiAuthRepository) {
      legacyApi ??= ApiPairChallenge(
        auth.client,
        deps.profileStore,
        scope,
        _levels,
        () => _scope == scope,
      );
    } else if (!widget.useLegacyPairApi && localId == null && attempt == null) {
      final saved = deps.profileStore.read<Map>(_localKey);
      if (saved != null &&
          saved['attempt'] is String &&
          saved['level'] is int &&
          (saved['level'] as int) <= _levels) {
        localId = saved['attempt'] as String;
        level = saved['level'] as int;
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _stage == _PairStage.playing &&
        _deadlineUtc != null) {
      _tickTimer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    if (!_isTimed) return;
    _timer?.cancel();
    _deadlineUtc = DateTime.now().toUtc().add(_remaining);
    _timer = Timer.periodic(
      const Duration(milliseconds: 150),
      (_) => _tickTimer(),
    );
  }

  void _tickTimer() {
    if (!mounted || _stage != _PairStage.playing || _deadlineUtc == null) return;
    final left = _deadlineUtc!.difference(DateTime.now().toUtc());
    if (left <= Duration.zero) {
      _timer?.cancel();
      setState(() => _remaining = Duration.zero);
      GameFx.timeUp();
      unawaited(_handleTimeout());
      return;
    }
    final secs = (left.inMilliseconds / 1000).ceil();
    if (secs <= 5 && secs != _lastTickSec) {
      _lastTickSec = secs;
      GameFx.timerTick();
    }
    setState(() => _remaining = left);
  }

  Future<void> _handleTimeout() async {
    final active = attempt;
    if (active != null && !widget.useLegacyPairApi) {
      try {
        final summary = await deps.gamesRepository.finishAttempt(
          attemptId: active.attemptId,
          idempotencyKey: newIdempotencyKey(),
        );
        if (mounted) {
          _earnedXp = summary.totalXpAwarded;
        }
      } catch (_) {}
    }
    if (mounted) {
      setState(() => _stage = _PairStage.lobby);
      _notice('Vaxt bitdi! Keçdiyin səviyyələrin XP-si qorundu.');
      unawaited(widget.onBoardRefresh?.call());
    }
  }

  Future<void> _syncEnergy() async {
    final energy = deps.energy;
    if (energy is ApiEnergyController) await energy.refreshRemote(force: true);
  }

  Future<void> _play() async {
    if (busy || blocked || _scope != scope) return;
    if (level > _levels) {
      Navigator.pop(context);
      return;
    }
    setState(() => busy = true);
    try {
      if (legacyApi != null) {
        if (legacyRound == null) {
          final next = await legacyApi!.start(_minimum);
          if (scope != _scope) return;
          legacyRound = next;
          level = next.level;
          unawaited(_syncEnergy());
        }
        if (mounted && scope == _scope) {
          setState(() {
            _totalTime = Duration(seconds: widget.timeLimitSec);
            _remaining = _totalTime;
            _boostUsed = false;
            _stage = _isTimed ? _PairStage.intro : _PairStage.playing;
          });
          GameFx.launch();
        }
        return;
      }

      if (attempt == null) {
        final startKey = newIdempotencyKey();
        final started = await deps.gamesRepository.startAttempt(
          gameCode: GameCode.pairMatch,
          placement: widget.placement,
          expectedEnergyCost: _minimum,
          idempotencyKey: startKey,
          subjectId: widget.subjectId,
          topicId: widget.topicId,
        );
        if (scope != _scope) return;
        attempt = started;
        localId = started.attemptId;
        level = started.currentStep;
        _priceDiamonds = started.timeBoostPriceDiamonds;
        _boostUsed = started.timeBoostUsedForUnit;
        await deps.profileStore
            .write(_localKey, {'attempt': localId, 'level': level});
        unawaited(_syncEnergy());
      }
      if (mounted && scope == _scope) {
        final limit = attempt?.timeLimitSec ?? widget.timeLimitSec;
        setState(() {
          _totalTime = Duration(seconds: limit);
          _remaining = _totalTime;
          _boostUsed = false;
          _stage = _isTimed ? _PairStage.intro : _PairStage.playing;
        });
        GameFx.launch();
      }
    } on ApiException catch (e) {
      if (!mounted || scope != _scope) return;
      if (e.code == 'INSUFFICIENT_ENERGY') {
        await _syncEnergy();
        if (mounted) {
          setState(() => busy = false);
          await showChallengeEnergySheet(context, minimum: _minimum);
        }
      } else {
        if (e.status == 403 || e.status == 409) {
          blocked = true;
          unawaited(widget.onBoardRefresh?.call());
        }
        _notice(
          e.code == 'PRICE_CHANGED'
              ? 'Qiymət dəyişib. Reytinqə qayıt.'
              : e.message,
        );
      }
    } catch (_) {
      _notice('Oyun açılmadı. Yenidən cəhd et.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _notice(String message) {
    if (mounted && _scope == scope) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _winLegacy(List<PairSelection> pairs) async {
    if (busy || scope != _scope) return;
    _timer?.cancel();
    setState(() => busy = true);
    try {
      final next = await legacyApi!.complete(legacyRound!, pairs);
      if (_scope != scope) return;
      legacyRound = next;
      level = next.level;
      _earnedXp = next.earned ?? _earnedXp + _score(level - 1);
      GameFx.levelUp();
      unawaited((deps.authRepository as ApiAuthRepository)
          .refreshGamificationSnapshot());
      if (!mounted || scope != _scope) return;
      setState(() => _stage = _PairStage.lobby);
      unawaited(widget.onBoardRefresh?.call());
    } catch (_) {
      if (mounted) setState(() => _stage = _PairStage.lobby);
      _notice('Nəticə təsdiqlənmədi. Yenidən cəhd et.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _winRich(List<({String leftId, String rightId})> pairs) async {
    if (busy || scope != _scope) return;
    _timer?.cancel();
    setState(() => busy = true);
    final active = attempt;
    try {
      if (active != null) {
        final res = await deps.gamesRepository.completeStep(
          attemptId: active.attemptId,
          stepNo: level,
          answerPayload: {
            'pairs': [
              for (final p in pairs) {'leftId': p.leftId, 'rightId': p.rightId},
            ],
          },
          idempotencyKey: newIdempotencyKey(),
        );
        if (_scope != scope) return;
        _earnedXp = res.attemptXp;
        if (res.attemptStatus == GameAttemptStatus.completed ||
            res.nextStep == null) {
          await deps.profileStore.remove(_localKey);
          level = _levels + 1;
          GameFx.complete(perfect: res.wrongCount == 0);
        } else {
          final refreshed =
              await deps.gamesRepository.getAttempt(active.attemptId);
          attempt = refreshed;
          level = res.nextStep!;
          await deps.profileStore
              .write(_localKey, {'attempt': active.attemptId, 'level': level});
          GameFx.levelUp();
        }
      } else {
        final progress = deps.progressRepository as LocalProgressRepository;
        await progress.awardPairLevel(localId!, level, _score(level));
        level++;
      }
      if (!mounted || scope != _scope) return;
      setState(() => _stage = _PairStage.lobby);
      unawaited(widget.onBoardRefresh?.call());
    } catch (_) {
      if (mounted) setState(() => _stage = _PairStage.lobby);
      _notice('Nəticə təsdiqlənmədi. Yenidən cəhd et.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _buyBoost() async {
    final active = attempt;
    if (active == null || _boostBusy || _boostUsed) return;
    setState(() => _boostBusy = true);
    try {
      final res = await deps.gamesRepository.purchaseTimeBoost(
        attemptId: active.attemptId,
        stepNo: widget.placement == GamePlacement.pathSideNode ? 0 : level,
        expectedPriceDiamonds: _priceDiamonds,
        idempotencyKey: newIdempotencyKey(),
      );
      if (!mounted) return;
      GameFx.timeBoost();
      setState(() {
        _boostUsed = true;
        _remaining += Duration(seconds: res.addedSec);
        _totalTime += Duration(seconds: res.addedSec);
        _deadlineUtc = DateTime.now().toUtc().add(_remaining);
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'INSUFFICIENT_DIAMONDS') {
        await showDiamondSheet(context);
      } else if (e.code == 'TIME_BOOST_ALREADY_USED') {
        setState(() => _boostUsed = true);
      } else {
        _notice(e.message);
      }
    } finally {
      if (mounted) setState(() => _boostBusy = false);
    }
  }

  Future<void> _confirmExit() async {
    if (_stage == _PairStage.lobby) {
      Navigator.pop(context);
      return;
    }
    final tier = _tierRewards[_activeTierIndex];
    final leave = await showGameExitSheet(
      context,
      levelNumber: level,
      tierRewards: tier,
      completedInTier: _activeStepInTier,
    );
    if (!leave || !mounted) return;
    _timer?.cancel();
    if (_stage == _PairStage.intro) {
      setState(() => _stage = _PairStage.lobby);
    } else {
      setState(() => _stage = _PairStage.lobby);
    }
  }

  @override
  Widget build(BuildContext context) {
    final finished = level > _levels;
    if (_stage == _PairStage.intro) {
      return GameIntroScreen(
        timeLimit: _totalTime,
        accentColor: _red,
        speechText:
            'Başladıq! Bu tapşırıq üçün ${GameTimerBadge.format(_totalTime)} vaxtın var.',
        onContinue: () async {
          GameFx.tap();
          final active = attempt;
          if (_isTimed &&
              !widget.useLegacyPairApi &&
              active != null &&
              !active.timerBegun) {
            try {
              final updated =
                  await deps.gamesRepository.beginTimer(active.attemptId);
              if (!mounted) return;
              attempt = updated;
              if (updated.expiresAt != null && updated.serverTime != null) {
                final offset =
                    updated.serverTime!.difference(DateTime.now().toUtc());
                final raw = updated.expiresAt!
                        .difference(DateTime.now().toUtc().add(offset)) -
                    Duration(seconds: updated.graceSec);
                _remaining = raw.isNegative ? Duration.zero : raw;
              }
            } catch (_) {}
          }
          if (!mounted) return;
          setState(() => _stage = _PairStage.playing);
          _startCountdown();
        },
        onClose: _confirmExit,
      );
    }

    if (_stage == _PairStage.playing) {
      final showBoost = _isTimed &&
          !widget.useLegacyPairApi &&
          !_boostUsed &&
          _remaining <= const Duration(seconds: 15);
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _confirmExit();
        },
        child: Scaffold(
          backgroundColor: _red,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              child: Column(
                children: [
                  Row(
                    children: [
                      CloseButton(
                        onPressed: _confirmExit,
                        color: Colors.white,
                      ),
                      Expanded(
                        child: Text(
                          'Səviyyə $level / $_levels',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: AppFontSize.sm,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (_isTimed)
                        GameTimerBadge(
                          remaining: _remaining,
                          total: _totalTime,
                          accentColor: const Color(0xFFFFEB89),
                          textColor: Colors.white,
                        )
                      else
                        const SizedBox(width: 40),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: widget.useLegacyPairApi || attempt == null
                        ? _LegacyRound(
                            key: ValueKey('legacy_$level'),
                            level: level,
                            round: legacyRound,
                            onWin: _winLegacy,
                          )
                        : _DynamicPairRound(
                            key: ValueKey('rich_${attempt!.attemptId}_$level'),
                            attempt: attempt!,
                            level: level,
                            onWin: _winRich,
                          ),
                  ),
                  if (showBoost)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: GameTimerBoostPill(
                        addSec: widget.timeBoostAddSec,
                        priceDiamonds: _priceDiamonds,
                        busy: _boostBusy,
                        onPressed: _buyBoost,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final hasActiveAttempt = legacyRound != null || attempt != null || localId != null;
    final showChip = _isTimed &&
        level == 1 &&
        !hasActiveAttempt &&
        !blocked &&
        !finished;

    return GameLobbyScaffold(
      title: 'Cütünü tap',
      backgroundColor: _red,
      accentDarkColor: _redDark,
      ctaTextColor: const Color(0xFFD82C36),
      ctaShadowColor: const Color(0xFFFFBCBC),
      emblem: const _Cards(width: 146),
      maxXp: widget.maximum,
      tierRewards: _tierRewards,
      activeTierIndex: _activeTierIndex,
      activeStepInTier: _activeStepInTier,
      energyCost: _minimum,
      showEnergyChip: showChip,
      ctaLabel: finished || blocked
          ? 'Reytinqə qayıt'
          : level == 1
              ? 'Başla'
              : 'Davam et  ·  +${_score(level)} XP',
      subtitle: widget.placement == GamePlacement.practiceHub
          ? 'Taymersiz sakit məşq'
          : 'Səviyyə ${finished ? _levels : level} / $_levels · ${_score(finished ? _levels : level)} XP',
      busy: busy,
      finished: finished,
      earnedXp: _result,
      onStart: blocked ? () => Navigator.pop(context) : _play,
      onClose: () => Navigator.pop(context),
    );
  }
}

/// Dynamic 5-row refill `PAIR_MATCH` board with 2-sided selection,
/// 300 ms shake + input cooldown, and zero `pairId` leakage to client.
class _DynamicPairRound extends StatefulWidget {
  const _DynamicPairRound({
    super.key,
    required this.attempt,
    required this.level,
    required this.onWin,
  });

  final GameAttempt attempt;
  final int level;
  final ValueChanged<List<({String leftId, String rightId})>> onWin;

  @override
  State<_DynamicPairRound> createState() => _DynamicPairRoundState();
}

class _DynamicPairRoundState extends State<_DynamicPairRound> {
  static const _slots = 5;
  late final List<PairCardItem?> _left = List<PairCardItem?>.generate(
    _slots,
    (i) => i < widget.attempt.leftCards.length
        ? widget.attempt.leftCards[i]
        : null,
  );
  late final List<PairCardItem?> _right = List<PairCardItem?>.generate(
    _slots,
    (i) => i < widget.attempt.rightCards.length
        ? widget.attempt.rightCards[i]
        : null,
  );

  final List<({String leftId, String rightId})> _allAccepted = [];
  int _batchSeq = 1;
  int _matched = 0;
  int _combo = 0;
  int _shakeTrigger = 0;
  bool _cooldown = false;
  bool _submitting = false;
  int? _selLeftIdx;
  int? _selRightIdx;
  int? _wrongLeftIdx;
  int? _wrongRightIdx;
  String? _statusText;

  void _tapCard(bool isLeft, int index) {
    if (_cooldown || _submitting) return;
    final card = isLeft ? _left[index] : _right[index];
    if (card == null) return;

    GameFx.select();
    setState(() {
      _wrongLeftIdx = null;
      _wrongRightIdx = null;
      _statusText = null;
      if (isLeft) {
        _selLeftIdx = _selLeftIdx == index ? null : index;
      } else {
        _selRightIdx = _selRightIdx == index ? null : index;
      }
    });

    if (_selLeftIdx != null && _selRightIdx != null) {
      unawaited(_verifyPair(_selLeftIdx!, _selRightIdx!));
    }
  }

  Future<void> _verifyPair(int lIdx, int rIdx) async {
    final lCard = _left[lIdx];
    final rCard = _right[rIdx];
    if (lCard == null || rCard == null) return;

    setState(() => _submitting = true);
    try {
      final res = await AppScope.of(context).gamesRepository.submitPairBatch(
            attemptId: widget.attempt.attemptId,
            stepNo: widget.level,
            batchSeq: _batchSeq,
            matchedPairs: [(leftId: lCard.id, rightId: rCard.id)],
            idempotencyKey: newIdempotencyKey(),
          );
      if (!mounted) return;
      _batchSeq = res.nextBatchSeq;
      if (res.acceptedPairs.isNotEmpty) {
        _combo++;
        _allAccepted.add((leftId: lCard.id, rightId: rCard.id));
        GameFx.answer(true, _combo);
        setState(() {
          _matched = res.matchedCount;
          _selLeftIdx = null;
          _selRightIdx = null;
          _left[lIdx] = res.refillLeftCards.isNotEmpty
              ? res.refillLeftCards.first
              : null;
          _right[rIdx] = res.refillRightCards.isNotEmpty
              ? res.refillRightCards.first
              : null;
          _submitting = false;
        });
        if (_matched >= widget.attempt.stepTarget ||
            (_left.every((c) => c == null) && _right.every((c) => c == null))) {
          widget.onWin(_allAccepted);
        }
      } else {
        _combo = 0;
        GameFx.answer(false, 0);
        setState(() {
          _wrongLeftIdx = lIdx;
          _wrongRightIdx = rIdx;
          _selLeftIdx = null;
          _selRightIdx = null;
          _shakeTrigger++;
          _cooldown = true;
          _submitting = false;
          _statusText = 'Bir də yoxla';
        });
        await Future<void>.delayed(const Duration(milliseconds: 300));
        if (mounted) {
          setState(() {
            _cooldown = false;
            _wrongLeftIdx = null;
            _wrongRightIdx = null;
          });
        }
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _selLeftIdx = null;
        _selRightIdx = null;
        _submitting = false;
        _statusText = 'Bağlantı xətası. Yenidən cəhd et.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.attempt.stepTarget;
    final progress = target <= 0 ? 0.0 : (_matched / target).clamp(0.0, 1.0);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: ChunkyProgressBar(
            value: progress,
            height: 16,
            color: const Color(0xFFFFEB89),
            trackColor: Colors.black26,
            animate: false,
            label: '$_matched / $target',
            labelStyle: const TextStyle(
              color: Color(0xFF4A1216),
              fontSize: AppFontSize.xs,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Uyğun cütləri seç',
          style: TextStyle(
            fontSize: AppFontSize.md,
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: ShakeWrapper(
            trigger: _shakeTrigger,
            child: LayoutBuilder(
              builder: (_, constraints) {
                final rowHeight =
                    ((constraints.maxHeight - 48) / _slots).clamp(52.0, 74.0);
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _slots; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: SizedBox(
                          height: rowHeight,
                          child: Row(
                            children: [
                              Expanded(
                                child: _buildTile(
                                  card: _left[i],
                                  isLeft: true,
                                  index: i,
                                  selected: _selLeftIdx == i,
                                  wrong: _wrongLeftIdx == i,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _buildTile(
                                  card: _right[i],
                                  isLeft: false,
                                  index: i,
                                  selected: _selRightIdx == i,
                                  wrong: _wrongRightIdx == i,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
        SizedBox(
          height: 22,
          child: Center(
            child: Text(
              _statusText ?? '',
              style: const TextStyle(
                color: Colors.white,
                fontSize: AppFontSize.sm,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTile({
    required PairCardItem? card,
    required bool isLeft,
    required int index,
    required bool selected,
    required bool wrong,
  }) {
    if (card == null) {
      return const SizedBox.shrink();
    }
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
      child: TactileButton(
        key: ValueKey(card.id),
        label: card.text,
        height: 56,
        fontSize: AppFontSize.sm,
        backgroundColor: selected
            ? AppColors.xp
            : wrong
                ? const Color(0xFFFFBCBC)
                : Colors.white,
        foregroundColor: AppColors.lightText,
        shadowColor: const Color(0xFFBD3030),
        onPressed: _cooldown || _submitting ? null : () => _tapCard(isLeft, index),
      ),
    );
  }
}

/// Legacy backward-compatible 5-pair adapter for old `ApiPairChallenge` servers.
class _LegacyRound extends StatefulWidget {
  const _LegacyRound({
    super.key,
    required this.level,
    this.round,
    required this.onWin,
  });

  final int level;
  final PairRound? round;
  final ValueChanged<List<PairSelection>> onWin;

  @override
  State<_LegacyRound> createState() => _LegacyRoundState();
}

class _LegacyRoundState extends State<_LegacyRound> {
  late final problems = List.generate(5, (i) => i + 2)..shuffle();
  late final answers = List.of(problems)..shuffle();
  final solved = <int>{};
  late final faces =
      widget.round?.cards.map((card) => card.face).toSet().toList();
  final selections = <PairSelection>[];
  int? selectedLeft;
  int? selectedRight;
  int? wrong;
  int _shakeTrigger = 0;
  bool _cooldown = false;

  PairCard _card(int n, bool problem) {
    final cards =
        widget.round!.cards.where((card) => card.face == faces![n - 2]);
    return problem ? cards.first : cards.last;
  }

  void _tap(int n, bool problem) {
    if (_cooldown || solved.contains(n)) return;
    GameFx.select();
    setState(() {
      wrong = null;
      if (problem) {
        selectedLeft = selectedLeft == n ? null : n;
      } else {
        selectedRight = selectedRight == n ? null : n;
      }
    });
    if (selectedLeft != null && selectedRight != null) {
      if (selectedLeft == selectedRight) {
        GameFx.answer(true, solved.length + 1);
        setState(() {
          if (widget.round != null) {
            selections.add((
              firstId: _card(selectedLeft!, true).id,
              secondId: _card(selectedRight!, false).id,
            ));
          }
          solved.add(selectedLeft!);
          selectedLeft = null;
          selectedRight = null;
        });
        if (solved.length == problems.length) {
          widget.onWin(selections);
        }
      } else {
        GameFx.answer(false, 0);
        setState(() {
          wrong = selectedRight;
          selectedLeft = null;
          selectedRight = null;
          _shakeTrigger++;
          _cooldown = true;
        });
        Future<void>.delayed(const Duration(milliseconds: 300), () {
          if (mounted) setState(() => _cooldown = false);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: ShakeWrapper(
          trigger: _shakeTrigger,
          child: Column(
            children: [
              Text(
                'Səviyyə ${widget.level}  ·  ${solved.length}/5',
                style: const TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Misalı və cavabını seç',
                style: TextStyle(
                  fontSize: AppFontSize.lg,
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              for (var i = 0; i < problems.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      _tile(problems[i], true),
                      const SizedBox(width: 12),
                      _tile(answers[i], false),
                    ],
                  ),
                ),
              Text(
                wrong == null ? '' : 'Bir də yoxla',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(int n, bool problem) {
    final factor = widget.level + 1;
    final done = solved.contains(n);
    final isSelected =
        problem ? selectedLeft == n : selectedRight == n;
    return Expanded(
      child: Opacity(
        opacity: done ? 0.25 : 1,
        child: TactileButton(
          label: problem ? '$factor × $n' : '${factor * n}',
          backgroundColor: isSelected
              ? AppColors.xp
              : !problem && wrong == n
                  ? const Color(0xFFFFBCBC)
                  : Colors.white,
          foregroundColor: AppColors.lightText,
          shadowColor: const Color(0xFFBD3030),
          onPressed: done || _cooldown ? null : () => _tap(n, problem),
        ),
      ),
    );
  }
}
