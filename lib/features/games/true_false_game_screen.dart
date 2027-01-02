import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/mock/mock_games_repository.dart';
import 'package:hazirol_mobile/data/models/game_models.dart';
import 'package:hazirol_mobile/features/energy/challenge_energy_sheet.dart';
import 'package:hazirol_mobile/features/games/game_fx.dart';
import 'package:hazirol_mobile/features/games/widgets/game_exit_sheet.dart';
import 'package:hazirol_mobile/features/games/widgets/game_intro_screen.dart';
import 'package:hazirol_mobile/features/games/widgets/game_lobby_screen.dart';
import 'package:hazirol_mobile/features/games/widgets/game_timer_badge.dart';
import 'package:hazirol_mobile/features/games/widgets/game_timer_boost_pill.dart';
import 'package:hazirol_mobile/features/games/widgets/shake_wrapper.dart';
import 'package:hazirol_mobile/features/shop/diamond_sheet.dart';

const _tfOrange = Color(0xFFFF8D22);
const _tfDark = Color(0xFFD56809);
const _tfRewards = [10, 15, 30];

enum _Stage { lobby, intro, playing, done }

class TrueFalseGameScreen extends StatefulWidget {
  const TrueFalseGameScreen({
    super.key,
    this.placement = GamePlacement.leaderboardFab,
    this.energyCost = 8,
    this.timeLimitSec = 90,
    this.levelXp = _tfRewards,
    this.timeBoostPriceDiamonds = 10,
    this.timeBoostAddSec = 30,
    this.subjectId,
    this.topicId,
    this.onFinished,
  });

  final GamePlacement placement;
  final int energyCost;
  final int timeLimitSec;
  final List<int> levelXp;
  final int timeBoostPriceDiamonds;
  final int timeBoostAddSec;
  final String? subjectId;
  final String? topicId;
  final VoidCallback? onFinished;

  @override
  State<TrueFalseGameScreen> createState() => _TrueFalseGameScreenState();
}

class _TrueFalseGameScreenState extends State<TrueFalseGameScreen> {
  _Stage _stage = _Stage.lobby;
  bool _busy = false;
  bool _boostBusy = false;
  bool _boostUsed = false;
  bool _cooldown = false;
  int _priceDiamonds = 10;
  int _shakeTrigger = 0;
  int _idx = 0;
  int _correct = 0;
  int _wrong = 0;
  int _combo = 0;
  int _earnedXp = 0;
  int _checkpointPassed = 0;
  int _lastTickSec = -1;
  bool? _feedbackCorrect;
  String? _feedbackNote;
  GameAttempt? _attempt;
  final List<Map<String, Object>> _answers = [];
  Timer? _timer;
  Duration _remaining = Duration.zero;
  Duration _totalTime = const Duration(seconds: 90);

  bool get _isTimed => widget.placement != GamePlacement.practiceHub;

  @override
  void initState() {
    super.initState();
    _priceDiamonds = widget.timeBoostPriceDiamonds;
    _totalTime = Duration(seconds: widget.timeLimitSec);
    _remaining = _totalTime;
    GameFx.preload();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    if (!_isTimed) return;
    _timer?.cancel();
    final expiresAt = DateTime.now().toUtc().add(_remaining);
    _timer = Timer.periodic(const Duration(milliseconds: 150), (_) {
      if (!mounted || _stage != _Stage.playing) return;
      final left = expiresAt.difference(DateTime.now().toUtc());
      if (left <= Duration.zero) {
        _timer?.cancel();
        setState(() => _remaining = Duration.zero);
        GameFx.timeUp();
        unawaited(_finishRun(expired: true));
        return;
      }
      final secs = (left.inMilliseconds / 1000).ceil();
      if (secs <= 5 && secs != _lastTickSec) {
        _lastTickSec = secs;
        GameFx.timerTick();
      }
      setState(() => _remaining = left);
    });
  }

  Future<void> _onStart() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final attempt = await AppScope.of(context).gamesRepository.startAttempt(
            gameCode: GameCode.trueFalse,
            placement: widget.placement,
            expectedEnergyCost: _isTimed ? widget.energyCost : 0,
            idempotencyKey: newIdempotencyKey(),
            subjectId: widget.subjectId,
            topicId: widget.topicId,
          );
      if (!mounted) return;
      final limit = attempt.timeLimitSec ?? widget.timeLimitSec;
      setState(() {
        _attempt = attempt;
        _boostUsed = attempt.timeBoostUsedForUnit;
        _priceDiamonds = attempt.timeBoostPriceDiamonds;
        _totalTime = Duration(seconds: limit);
        _remaining = _totalTime;
        _idx = 0;
        _correct = 0;
        _wrong = 0;
        _combo = 0;
        _earnedXp = 0;
        _checkpointPassed = 0;
        _feedbackCorrect = null;
        _feedbackNote = null;
        _answers.clear();
        _stage = _isTimed ? _Stage.intro : _Stage.playing;
      });
      GameFx.launch();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'INSUFFICIENT_ENERGY') {
        setState(() => _busy = false);
        await showChallengeEnergySheet(context, minimum: widget.energyCost);
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _answer(bool value) async {
    final attempt = _attempt;
    if (attempt == null || _cooldown || _stage != _Stage.playing) return;
    final st = attempt.statements[_idx];
    final repo = AppScope.of(context).gamesRepository;
    final known =
        repo is MockGamesRepository ? repo.statementAnswer(st.id) : null;
    final isCorrect = known == null ? true : value == known;

    _answers.add({'statementId': st.id, 'value': value});
    setState(() {
      _cooldown = true;
      _feedbackCorrect = isCorrect;
      _feedbackNote = isCorrect ? null : st.shortNote;
      if (isCorrect) {
        _correct++;
        _combo++;
      } else {
        _wrong++;
        _combo = 0;
        _shakeTrigger++;
      }
    });
    GameFx.answer(isCorrect, _combo);

    await Future<void>.delayed(Duration(milliseconds: isCorrect ? 220 : 420));
    if (!mounted || _stage != _Stage.playing) return;

    final nextIdx = _idx + 1;
    final total = attempt.statements.length;
    final perCp = (total / 3).ceil();
    if (_isTimed && nextIdx % perCp == 0 && _checkpointPassed < 3) {
      await _submitCheckpoint(_checkpointPassed + 1);
    }
    if (!mounted || _stage != _Stage.playing) return;

    if (nextIdx >= total) {
      await _finishRun(expired: false);
    } else {
      setState(() {
        _idx = nextIdx;
        _feedbackCorrect = null;
        _feedbackNote = null;
        _cooldown = false;
      });
    }
  }

  Future<void> _submitCheckpoint(int stepNo) async {
    final attempt = _attempt;
    if (attempt == null) return;
    try {
      final res = await AppScope.of(context).gamesRepository.completeStep(
            attemptId: attempt.attemptId,
            stepNo: stepNo,
            answerPayload: {
              'answers': List<Map<String, Object>>.from(_answers),
              'correctCount': _correct,
              'totalCount': attempt.statements.length,
            },
            idempotencyKey: newIdempotencyKey(),
          );
      if (!mounted) return;
      setState(() {
        _checkpointPassed = stepNo;
        _earnedXp = res.attemptXp;
      });
      GameFx.levelUp();
    } catch (_) {}
  }

  Future<void> _finishRun({required bool expired}) async {
    _timer?.cancel();
    final attempt = _attempt;
    if (attempt == null) return;
    if (!expired) {
      await _submitCheckpoint(_isTimed ? 3 : 1);
    }
    if (!mounted) return;
    try {
      final summary = await AppScope.of(context).gamesRepository.finishAttempt(
            attemptId: attempt.attemptId,
            idempotencyKey: newIdempotencyKey(),
          );
      if (!mounted) return;
      setState(() {
        if (summary.totalXpAwarded > _earnedXp) {
          _earnedXp = summary.totalXpAwarded;
        }
        _stage = _Stage.done;
      });
    } catch (_) {
      if (mounted) setState(() => _stage = _Stage.done);
    }
    GameFx.complete(perfect: _wrong == 0 && _correct > 0);
    widget.onFinished?.call();
  }

  Future<void> _buyBoost() async {
    final attempt = _attempt;
    if (attempt == null || _boostBusy || _boostUsed) return;
    setState(() => _boostBusy = true);
    try {
      final res = await AppScope.of(context).gamesRepository.purchaseTimeBoost(
            attemptId: attempt.attemptId,
            stepNo: 0,
            expectedPriceDiamonds: _priceDiamonds,
            idempotencyKey: newIdempotencyKey(),
          );
      if (!mounted) return;
      GameFx.timeBoost();
      setState(() {
        _boostUsed = true;
        _remaining += Duration(seconds: res.addedSec);
        _totalTime += Duration(seconds: res.addedSec);
      });
      _startCountdown();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'INSUFFICIENT_DIAMONDS') {
        await showDiamondSheet(context);
      } else if (e.code == 'TIME_BOOST_ALREADY_USED') {
        setState(() => _boostUsed = true);
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _boostBusy = false);
    }
  }

  Future<void> _confirmExit() async {
    if (_stage == _Stage.lobby || _stage == _Stage.done) {
      Navigator.of(context).pop();
      return;
    }
    final leave = await showGameExitSheet(
      context,
      levelNumber: 1,
      tierRewards: widget.levelXp,
      completedInTier: _checkpointPassed,
    );
    if (!leave || !mounted) return;
    _timer?.cancel();
    final attempt = _attempt;
    if (attempt != null) {
      unawaited(
        AppScope.of(context).gamesRepository.abandonAttempt(
              attemptId: attempt.attemptId,
              idempotencyKey: newIdempotencyKey(),
            ),
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final maxXp = _isTimed
        ? widget.levelXp.fold<int>(0, (a, b) => a + b)
        : 10;
    if (_stage == _Stage.lobby || _stage == _Stage.done) {
      return GameLobbyScaffold(
        title: 'Doğru / Yanlış',
        backgroundColor: _tfOrange,
        accentDarkColor: _tfDark,
        ctaTextColor: _tfDark,
        ctaShadowColor: const Color(0xFFFFD6AE),
        emblem: const Icon(Icons.flaky_rounded, size: 88, color: Colors.white),
        maxXp: maxXp,
        tierRewards: _isTimed ? [widget.levelXp] : [const [10]],
        activeTierIndex: 0,
        activeStepInTier: _checkpointPassed,
        energyCost: _isTimed ? widget.energyCost : 0,
        showEnergyChip: _isTimed && _stage == _Stage.lobby && _attempt == null,
        ctaLabel: _stage == _Stage.done ? 'Bağla' : 'BAŞLA',
        subtitle: _stage == _Stage.done
            ? '$_correct düzgün · $_wrong səhv'
            : _isTimed
                ? '3 mərhələ · ${GameTimerBadge.format(Duration(seconds: widget.timeLimitSec))} dəqiqə'
                : 'Taymersiz sakit məşq',
        busy: _busy,
        finished: _stage == _Stage.done,
        earnedXp: _earnedXp,
        onStart:
            _stage == _Stage.done ? () => Navigator.of(context).pop() : _onStart,
        onClose: () => Navigator.of(context).pop(),
      );
    }

    if (_stage == _Stage.intro) {
      return GameIntroScreen(
        timeLimit: _totalTime,
        accentColor: _tfOrange,
        speechText:
            'Başladıq! Bu tapşırıq üçün ${GameTimerBadge.format(_totalTime)} vaxtın var.',
        onContinue: () async {
          GameFx.tap();
          final active = _attempt;
          if (_isTimed && active != null && !active.timerBegun) {
            try {
              final updated = await AppScope.of(context)
                  .gamesRepository
                  .beginTimer(active.attemptId);
              if (!mounted) return;
              _attempt = updated;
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
          setState(() => _stage = _Stage.playing);
          _startCountdown();
        },
        onClose: _confirmExit,
      );
    }

    final p = context.palette;
    final attempt = _attempt!;
    final st = attempt.statements[_idx];
    final progress = (_idx + 1) / attempt.statements.length;
    final showBoost =
        _isTimed && !_boostUsed && _remaining <= const Duration(seconds: 15);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        backgroundColor: p.canvas,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    CloseButton(onPressed: _confirmExit, color: p.muted),
                    Expanded(
                      child: ChunkyProgressBar(
                        value: progress,
                        height: 14,
                        color: _tfOrange,
                        trackColor: p.border,
                        animate: false,
                      ),
                    ),
                    if (_isTimed) ...[
                      const SizedBox(width: 10),
                      GameTimerBadge(
                        remaining: _remaining,
                        total: _totalTime,
                        accentColor: _tfOrange,
                        textColor: p.ink,
                      ),
                    ],
                  ],
                ),
                Expanded(
                  child: Center(
                    child: ShakeWrapper(
                      trigger: _shakeTrigger,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const HazirolMascot(
                            mood: MascotMood.reading,
                            size: 82,
                            showShadowPad: false,
                          ),
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: p.surface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _feedbackCorrect == null
                                    ? p.borderStrong
                                    : _feedbackCorrect!
                                        ? AppColors.success
                                        : AppColors.error,
                                width: 2.5,
                              ),
                            ),
                            child: Text(
                              st.statementText,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: p.ink,
                                fontSize: AppFontSize.lg,
                                fontWeight: FontWeight.w800,
                                height: 1.35,
                              ),
                            ),
                          ),
                          if (_feedbackNote != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              _feedbackNote!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.error,
                                fontSize: AppFontSize.sm,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                if (showBoost)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: GameTimerBoostPill(
                      addSec: widget.timeBoostAddSec,
                      priceDiamonds: _priceDiamonds,
                      busy: _boostBusy,
                      onPressed: _buyBoost,
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: TactileButton(
                        label: 'YANLIŞ',
                        backgroundColor: AppColors.error,
                        foregroundColor: Colors.white,
                        shadowColor: AppColors.errorShadow,
                        onPressed: _cooldown ? null : () => _answer(false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TactileButton(
                        label: 'DOĞRU',
                        backgroundColor: AppColors.success,
                        foregroundColor: Colors.white,
                        shadowColor: AppColors.successShadow,
                        onPressed: _cooldown ? null : () => _answer(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
