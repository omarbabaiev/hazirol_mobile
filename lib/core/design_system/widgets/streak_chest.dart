import 'package:hazirol_mobile/core/sounds.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';

Future<void> showStreakChest(BuildContext context,
    {TopicChest? chest, bool reveal = false, bool goal = false}) {
  final deps = AppScope.of(context);
  final rewards = deps.rewards;
  final day = rewards.state.day;
  final claimGoal = goal && rewards is GoalRewardRepository
      ? () => rewards.claimGoal(
          day: day, dailySolved: deps.progressRepository.getDailySolvedCount)
      : null;
  return showDialog<void>(
    context: context,
    builder: (_) => Dialog(
      insetPadding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
        child: StreakChest(
            rewards: rewards,
            chest: chest,
            reveal: reveal,
            claimGoal: claimGoal),
      ),
    ),
  );
}

class StreakChest extends StatefulWidget {
  const StreakChest({
    super.key,
    required this.rewards,
    this.chest,
    this.claimGoal,
    this.reveal = false,
    this.showCloseButton = true,
  });
  final RewardRepository rewards;
  final TopicChest? chest;
  final Future<int> Function()? claimGoal;
  final bool reveal;
  final bool showCloseButton;

  @override
  State<StreakChest> createState() => _StreakChestState();
}

class _StreakChestState extends State<StreakChest>
    with TickerProviderStateMixin {
  int _holdBeat = 0;
  void _pulseHold() {
    if (_pointer == null || _hold.status != AnimationStatus.forward) return;
    const beats = [.34, .61, .81, .95];
    if (_holdBeat < beats.length && _hold.value >= beats[_holdBeat]) {
      _holdBeat++;
      if (_holdBeat < 3) {
        AppHaptics.select();
      } else {
        AppHaptics.light();
      }
    }
  }

  late final _hold = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 930),
    reverseDuration: const Duration(milliseconds: 180),
    animationBehavior: AnimationBehavior.preserve,
  )
    ..addListener(_pulseHold)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) _open();
    });
  // The lid settles after 48 frames. The prize continues to frame 80.
  late final _reward = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2667),
  );
  late final _lid =
      _reward.drive(CurveTween(curve: const Interval(0, 48 / 80)));
  // Start after the opening flash, then clear the space above the fox.
  late final _coins =
      _reward.drive(CurveTween(curve: const Interval(16 / 80, 71 / 80)));
  late final _coinOpacity = _reward.drive(TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(0.0), weight: 16),
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 6),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 44),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 14),
  ]));
  int _earned = 0;
  bool _revealed = false;
  RewardMotion? _walletMotion;
  bool _busy = false;
  bool _repaired = false;
  String? _error;
  int? _pointer;

  @override
  void initState() {
    super.initState();
    if (widget.reveal) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _open();
      });
    }
  }

  bool _claimed(RewardState state) => widget.claimGoal != null
      ? state.goalClaimed
      : state.claimed(widget.chest);

  Future<void> _open() async {
    if (_busy ||
        _earned > 0 ||
        _claimed(widget.rewards.state) ||
        ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    _pointer = null;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final amount = await (widget.claimGoal?.call() ??
          widget.rewards.claim(widget.chest));
      if (!mounted) return;
      if (amount == 0 && !_claimed(widget.rewards.state)) {
        _hold.reset();
        return;
      }
      _revealed = true;
      _earned = amount;
      if (amount > 0) _walletMotion = RewardMotion.coinWallet;
      if (amount > 0) {
        Sfx.chestOpen.play();
        if (Sfx.enabled.value) {
          Future<void>.delayed(const Duration(milliseconds: 850), () {
            if (mounted && ModalRoute.of(context)?.isCurrent == true) {
              Sfx.coinCollect.play();
            }
          });
        }
      }
      if (amount > 0) AppHaptics.reward();
      if (!MediaQuery.disableAnimationsOf(context)) _reward.forward();
    } catch (_) {
      if (!mounted) return;
      _hold.reset();
      _error = 'Sandıq açılmadı. Yenidən cəhd et.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _repair(int day) async {
    if (_busy || _pointer != null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final success = await widget.rewards.repair(day: day);
      if (!mounted) return;
      _repaired = success;
      if (success) {
        AppHaptics.success();
        Sfx.streakFire.play();
        _walletMotion = RewardMotion.coinSpend;
      }
      if (!success) _error = 'Seriyanı bərpa etmək mümkün olmadı.';
    } catch (_) {
      _error = 'Bərpa alınmadı. Yenidən cəhd et.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _release(PointerEvent event) {
    if (_pointer != event.pointer) return;
    _pointer = null;
    Sfx.chestHold.stop();
    _hold.reverse();
  }

  @override
  void dispose() {
    Sfx.chestHold.stop();
    _hold.dispose();
    _reward.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.rewards,
        builder: (context, _) => _content(context, widget.rewards.state),
      );

  Widget _content(BuildContext context, RewardState state) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final days =
        widget.chest == null && widget.claimGoal == null ? state.streak : null;
    final claimed = _claimed(state);
    final opened = claimed || _earned > 0;
    final price = widget.rewards.repairCost;
    final hint = reduce ? 'Açmaq üçün toxun' : 'Açmaq üçün basıb saxla';
    final status = _earned > 0
        ? '+$_earned coin qazandın!'
        : claimed
            ? (days == null
                ? 'Mükafatı artıq almısan'
                : 'Bugünkü mükafatı almısan')
            : hint;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (days != null) RewardAnimation(RewardMotion.streak(days), size: 42),
        Flexible(
            child: Text(
                widget.claimGoal != null
                    ? 'Hədəf sandığı'
                    : days == null
                        ? 'Mövzu sandığı'
                        : '$days günlük seriya',
                style: Theme.of(context).textTheme.titleLarge)),
      ]),
      ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 42),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_walletMotion != null) ...[
                RewardAnimation(_walletMotion!, size: 42),
                const SizedBox(width: 6),
              ],
              Flexible(
                  child: TweenAnimationBuilder<int>(
                      tween: IntTween(end: state.balance),
                      duration: reduce
                          ? Duration.zero
                          : const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (_, amount, __) => Text('Balans: $amount coin',
                          key: const Key('chest_balance'),
                          style: Theme.of(context).textTheme.titleMedium))),
            ],
          )),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: AspectRatio(
          aspectRatio: 1,
          child: Semantics(
              button: !opened,
              label: opened ? 'Sandıq açıldı' : 'Sandığı aç',
              onTap: opened || _busy ? null : _open,
              child: Builder(
                builder: (target) => Listener(
                  key: const Key('hold_chest'),
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (event) {
                    if (opened || _busy || _pointer != null) return;
                    if (reduce) {
                      _open();
                      return;
                    }
                    _pointer = event.pointer;
                    AppHaptics.select();
                    Sfx.chestHold.play();
                    _holdBeat = 0;
                    _hold.forward(from: 0);
                  },
                  onPointerUp: _release,
                  onPointerCancel: _release,
                  onPointerMove: (event) {
                    final bounds = Offset.zero & target.size!;
                    if (!bounds.contains(event.localPosition)) _release(event);
                  },
                  child: AnimatedBuilder(
                    animation: _hold,
                    builder: (context, _) => Stack(
                      fit: StackFit.expand,
                      children: [
                        if (widget.chest != null || widget.claimGoal != null)
                          Transform.scale(
                            scale: opened ? 1 : 1 - 0.09 * _hold.value,
                            child: RewardAnimation(
                              RewardMotion.legendaryChest,
                              controller: !opened
                                  ? const AlwaysStoppedAnimation(0.0)
                                  : _revealed
                                      ? _reward
                                      : const AlwaysStoppedAnimation(1.0),
                            ),
                          )
                        else ...[
                          Offstage(
                              offstage: opened || _hold.value > 0,
                              child: const RewardAnimation(
                                  RewardMotion.chestIdle)),
                          Offstage(
                              offstage: opened || _hold.value == 0,
                              child: RewardAnimation(RewardMotion.chestPress,
                                  controller: _hold)),
                          Offstage(
                              offstage: !opened,
                              child: RewardAnimation(RewardMotion.chestOpen,
                                  controller: _revealed
                                      ? _lid
                                      : const AlwaysStoppedAnimation(1.0))),
                          Offstage(
                              offstage: _earned == 0,
                              child: RewardAnimation(RewardMotion.burst,
                                  controller: _reward)),
                        ],
                        if (!opened && _hold.value > 0)
                          Padding(
                              padding: const EdgeInsets.all(22),
                              child: CircularProgressIndicator(
                                value: _hold.value,
                                strokeWidth: 6,
                                strokeCap: StrokeCap.round,
                                color: const Color(0xffff9820),
                              )),
                        if (_earned > 0 && !reduce)
                          FractionallySizedBox(
                            alignment: const Alignment(0.94, -0.9),
                            widthFactor: 0.46,
                            heightFactor: 0.46,
                            child: FadeTransition(
                              opacity: _coinOpacity,
                              child: RewardAnimation(RewardMotion.coin,
                                  controller: _coins),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              )),
        ),
      ),
      Text(_busy ? 'Gözlə…' : status,
          key: const Key('chest_status'),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium),
      if (!opened) Text('Mükafat: ${widget.rewards.amount(widget.chest)} coin'),
      if (state.canRepair && widget.claimGoal == null) ...[
        const Divider(height: 28),
        Text(
            'Dünən tətbiqə daxil olmadın. Bu gün seriyanı ${state.repairedStreak} günə çatdıra bilərsən.',
            textAlign: TextAlign.center),
        const SizedBox(height: 8),
        FilledButton(
          key: const Key('repair_streak'),
          onPressed: !_busy && state.balance >= price && _pointer == null
              ? () => _repair(state.day)
              : null,
          child: Text('$price coinə bərpa et'),
        ),
        if (state.balance < price)
          Text('Daha ${price - state.balance} coin lazımdır.'),
      ],
      if (_repaired) ...[
        const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          RewardAnimation(RewardMotion.streakUnfreeze, size: 68),
          RewardAnimation(RewardMotion.repair, size: 72),
        ]),
        Text('Seriyan bərpa olundu! −$price coin'),
      ],
      if (_error != null) Text(_error!, textAlign: TextAlign.center),
      if (widget.showCloseButton) ...[
        const SizedBox(height: 12),
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(opened || _repaired ? 'Davam et' : 'Bağla')),
      ],
    ]);
  }
}
