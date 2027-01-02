import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_option_card.dart';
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

const _blitzPurple = Color(0xFF7B3FE4);
const _blitzDark = Color(0xFF5D27B8);
const _blitzRewards = [10, 20, 40];

enum _Stage { lobby, intro, playing, done }

class BlitzGameScreen extends StatefulWidget {
  const BlitzGameScreen({
    super.key,
    this.placement = GamePlacement.leaderboardFab,
    this.energyCost = 10,
    this.timeLimitSec = 105,
    this.levelXp = _blitzRewards,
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
  State<BlitzGameScreen> createState() => _BlitzGameScreenState();
}

class _BlitzGameScreenState extends State<BlitzGameScreen> {
  _Stage _stage = _Stage.lobby;
  bool _busy = false;
  bool _boostBusy = false;
  bool _boostUsed = false;
  bool _cooldown = false;
  int _priceDiamonds = 10;
  int _shakeTrigger = 0;
  int _qIndex = 0;
  int _correct = 0;
  int _wrong = 0;
  int _combo = 0;
  int _earnedXp = 0;
  int _checkpointPassed = 0;
  int _lastTickSec = -1;
  String? _selectedOption;
  bool? _lastCorrect;
  GameAttempt? _attempt;
  final List<Map<String, String>> _answers = [];
  Timer? _timer;
  Duration _remaining = Duration.zero;
  Duration _totalTime = const Duration(seconds: 105);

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
      final deps = AppScope.of(context);
      final attempt = await deps.gamesRepository.startAttempt(
        gameCode: GameCode.blitz,
        placement: widget.placement,
        expectedEnergyCost: widget.energyCost,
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
        _qIndex = 0;
        _correct = 0;
        _wrong = 0;
        _combo = 0;
        _earnedXp = 0;
        _checkpointPassed = 0;
        _answers.clear();
        _stage = widget.placement == GamePlacement.practiceHub
            ? _Stage.playing
            : _Stage.intro;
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
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Oyun açılmadı. Yenidən cəhd et.')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _beginFromIntro() async {
    GameFx.tap();
    final active = _attempt;
    if (active != null && !active.timerBegun) {
      try {
        final updated =
            await AppScope.of(context).gamesRepository.beginTimer(active.attemptId);
        if (!mounted) return;
        _attempt = updated;
        if (updated.expiresAt != null && updated.serverTime != null) {
          final offset = updated.serverTime!.difference(DateTime.now().toUtc());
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
  }

  Future<void> _selectOption(String optionId) async {
    final attempt = _attempt;
    if (attempt == null || _cooldown || _stage != _Stage.playing) return;
    final q = attempt.questions[_qIndex];
    final repo = AppScope.of(context).gamesRepository;
    final known = repo is MockGamesRepository
        ? repo.blitzCorrectOption(q.id)
        : null;
    final isCorrect = known == null ? true : optionId == known;

    _answers.add({'questionId': q.id, 'label': optionId});
    setState(() {
      _cooldown = true;
      _selectedOption = optionId;
      _lastCorrect = isCorrect;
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

    await Future<void>.delayed(Duration(milliseconds: isCorrect ? 220 : 320));
    if (!mounted || _stage != _Stage.playing) return;

    final nextIdx = _qIndex + 1;
    final total = attempt.questions.length;
    final perCp = (total / 3).ceil();
    if (nextIdx > 0 && nextIdx % perCp == 0 && _checkpointPassed < 3) {
      await _submitCheckpoint(_checkpointPassed + 1);
    }
    if (!mounted || _stage != _Stage.playing) return;

    if (nextIdx >= total) {
      await _finishRun(expired: false);
    } else {
      setState(() {
        _qIndex = nextIdx;
        _selectedOption = null;
        _lastCorrect = null;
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
              'answers': List<Map<String, String>>.from(_answers),
              'correctCount': _correct,
              'totalCount': attempt.questions.length,
            },
            idempotencyKey: newIdempotencyKey(),
          );
      if (!mounted) return;
      setState(() {
        _checkpointPassed = stepNo;
        _earnedXp = res.attemptXp;
      });
      GameFx.levelUp();
    } catch (_) {
      // Checkpoint retry happens on finish.
    }
  }

  Future<void> _finishRun({required bool expired}) async {
    _timer?.cancel();
    final attempt = _attempt;
    if (attempt == null) return;
    if (!expired && _checkpointPassed < 3) {
      await _submitCheckpoint(3);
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
    final maxXp = widget.levelXp.fold<int>(0, (a, b) => a + b);
    if (_stage == _Stage.lobby || _stage == _Stage.done) {
      return GameLobbyScaffold(
        title: 'Sürətli Blitz',
        backgroundColor: _blitzPurple,
        accentDarkColor: _blitzDark,
        ctaTextColor: _blitzPurple,
        ctaShadowColor: const Color(0xFFD9C3FF),
        emblem: const HazirolMascot(
          mood: MascotMood.excited,
          size: 98,
          showShadowPad: false,
        ),
        maxXp: maxXp,
        tierRewards: [widget.levelXp],
        activeTierIndex: 0,
        activeStepInTier: _checkpointPassed,
        energyCost: widget.energyCost,
        showEnergyChip: _stage == _Stage.lobby && _attempt == null,
        ctaLabel: _stage == _Stage.done ? 'Bağla' : 'BAŞLA',
        subtitle: _stage == _Stage.done
            ? '$_correct düzgün · $_wrong səhv'
            : '3 mərhələ · ${GameTimerBadge.format(Duration(seconds: widget.timeLimitSec))} dəqiqə',
        busy: _busy,
        finished: _stage == _Stage.done,
        earnedXp: _earnedXp,
        onStart: _stage == _Stage.done ? () => Navigator.of(context).pop() : _onStart,
        onClose: () => Navigator.of(context).pop(),
      );
    }

    if (_stage == _Stage.intro) {
      return GameIntroScreen(
        timeLimit: _totalTime,
        accentColor: _blitzPurple,
        speechText:
            'Başladıq! Bu tapşırıq üçün ${GameTimerBadge.format(_totalTime)} vaxtın var.',
        onContinue: _beginFromIntro,
        onClose: _confirmExit,
      );
    }

    final p = context.palette;
    final attempt = _attempt!;
    final q = attempt.questions[_qIndex];
    final progress = (_qIndex + 1) / attempt.questions.length;
    final showBoost = widget.placement != GamePlacement.practiceHub &&
        !_boostUsed &&
        _remaining <= const Duration(seconds: 15);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        backgroundColor: p.canvas,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            child: Column(
              children: [
                Row(
                  children: [
                    CloseButton(onPressed: _confirmExit, color: p.muted),
                    Expanded(
                      child: ChunkyProgressBar(
                        value: progress,
                        height: 14,
                        color: _blitzPurple,
                        trackColor: p.border,
                        animate: false,
                      ),
                    ),
                    const SizedBox(width: 10),
                    GameTimerBadge(
                      remaining: _remaining,
                      total: _totalTime,
                      accentColor: _blitzPurple,
                      textColor: p.ink,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const HazirolMascot(
                      mood: MascotMood.thinking,
                      size: 64,
                      showShadowPad: false,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: p.borderStrong, width: 1.5),
                        ),
                        child: Text(
                          q.prompt,
                          style: TextStyle(
                            color: p.ink,
                            fontSize: AppFontSize.md,
                            fontWeight: FontWeight.w800,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: ShakeWrapper(
                    trigger: _shakeTrigger,
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          for (final opt in q.options) ...[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: TactileOptionCard(
                                labelId: opt.id,
                                text: opt.text,
                                state: _selectedOption == opt.id
                                    ? (_lastCorrect == true
                                        ? OptionCardState.correct
                                        : OptionCardState.incorrect)
                                    : OptionCardState.idle,
                                onTap: _cooldown
                                    ? null
                                    : () => _selectOption(opt.id),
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
                    padding: const EdgeInsets.only(top: 6),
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
}
