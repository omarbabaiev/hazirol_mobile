import 'package:hazirol_mobile/features/shop/diamond_sheet.dart';
import 'dart:async';

import 'dart:math' as math;

import 'chest_hold_hint.dart';
import 'izi_back_button.dart';
import 'diamond_count.dart';
import 'reward_art.dart';
import 'reward_reveal.dart';
import 'tactile_button.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';

Future<void> showStreakChest(BuildContext context,
    {TopicChest? chest, bool goal = false, bool repair = false}) {
  final deps = AppScope.of(context);
  final rewards = deps.rewards;
  final day = rewards.state.day;
  final claimGoal = goal && rewards is GoalRewardRepository
      ? () => rewards.claimGoal(
          day: day, dailySolved: deps.progressRepository.getDailySolvedCount)
      : null;
  Sfx.uiPopupOpen.play();
  return showGeneralDialog<void>(
      context: context,
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 160),
      pageBuilder: (_, __, ___) => StreakChest(
          rewards: rewards,
          chest: chest,
          repair: repair,
          claimGoal: claimGoal));
}

class StreakChest extends StatefulWidget {
  const StreakChest({
    super.key,
    required this.rewards,
    this.chest,
    this.claimGoal,
    this.repair = false,
  });
  final RewardRepository rewards;
  final TopicChest? chest;
  final Future<int> Function()? claimGoal;
  final bool repair;

  @override
  State<StreakChest> createState() => _StreakChestState();
}

class _StreakChestState extends State<StreakChest>
    with TickerProviderStateMixin {
  bool _impactPlayed = false;
  void _impact() {
    if (_impactPlayed ||
        _reward.value < .103 ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    _impactPlayed = true;
    Sfx.chestOpen.play();
    AppHaptics.reward();
  }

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

  late final AnimationController _hold;
  late final AnimationController _reward;
  void _initAnimations() {
    _hold = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 930),
      reverseDuration: const Duration(milliseconds: 180),
      animationBehavior: AnimationBehavior.preserve,
    )
      ..addListener(_pulseHold)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _open();
      });
    _reward = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1650),
    )..addListener(_impact);
  }

  int _earned = 0;
  final _artKey = GlobalKey();

  bool _busy = false;
  bool _repaired = false;
  String? _error;
  int? _pointer;

  @override
  void initState() {
    super.initState();
    _initAnimations();
  }

  void _down(PointerDownEvent event) {
    if (_busy ||
        _earned > 0 ||
        _pointer != null ||
        _claimed(widget.rewards.state)) {
      return;
    }
    _pointer = event.pointer;
    AppHaptics.select();
    Sfx.chestHold.play();
    _holdBeat = 0;
    _hold.forward(from: 0);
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
    Sfx.chestHold.stop();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final amount = await (widget.claimGoal?.call() ??
          widget.rewards.claim(widget.chest));
      if (!mounted) return;
      if (amount == 0) {
        if (!_claimed(widget.rewards.state)) {
          _error = 'Sandıq açılmadı. Yenidən cəhd et.';
        }
        _hold.reset();
        return;
      }

      setState(() => _earned = amount);
      final deps = AppScope.maybeOf(context);
      final user = deps?.authRepository.currentUser;
      if (deps != null && user != null) {
        final state = widget.rewards.state;
        final chestKey = widget.claimGoal != null
            ? 'goal_${state.day}'
            : widget.chest == null
                ? 'daily_${state.day}'
                : 'topic_${widget.chest!.subjectId}/${widget.chest!.topicId}';
        unawaited(
            deps.achievements.recordChestOpened(user.accountKey, chestKey));
      }
      Sfx.preload(Sfx.gemNotes);
      if (MediaQuery.disableAnimationsOf(context)) {
        _reward.value = 1;
      } else {
        await _reward.forward().orCancel;
      }
      if (!mounted || ModalRoute.isCurrentOf(context) != true) return;
      final art = _artKey.currentContext?.findRenderObject();
      if (!MediaQuery.disableAnimationsOf(context) &&
          art is RenderBox &&
          art.hasSize) {
        // Center of the raised gem in the final 300-unit RevealChest pose.
        DiamondCount.deliver(
            widget.rewards,
            amount,
            art.localToGlobal(
                Offset(art.size.width / 2, art.size.height * 29 / 300)));
      } else {
        Sfx.diamondCollect.play();
      }
      Navigator.of(context).pop();
    } on TickerCanceled {
      return;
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
    if (widget.repair) return _repairView(state);
    final opened = _earned > 0;
    final claimed = !opened && !_busy && _claimed(state);
    final kind = widget.chest != null
        ? Chest.legendary
        : widget.claimGoal != null
            ? Chest.epic
            : Chest.gold;
    return PopScope(
      canPop: !_busy,
      child: Material(
        color: kind == Chest.legendary
            ? const Color(0xff342374)
            : const Color(0xff004d60),
        child: LayoutBuilder(builder: (context, bounds) {
          final safe = MediaQuery.paddingOf(context);
          final h = bounds.maxHeight - safe.vertical;
          final w = bounds.maxWidth - safe.horizontal;
          final extent = math.min(350.0, math.min(w * .81, h * .50));
          final origin = Offset(safe.left + w / 2, safe.top + h * .46);
          return Stack(fit: StackFit.expand, children: [
            AnimatedBuilder(
              animation: Listenable.merge([_hold, _reward]),
              builder: (_, __) {
                final t = claimed || (opened && reduce) ? 1.0 : _reward.value;
                final charge = reduce || t > 0 ? 0.0 : _hold.value;
                final pulse =
                    math.sin(math.pi * ((t - .103) / .16).clamp(0.0, 1.0));
                return Stack(fit: StackFit.expand, children: [
                  CustomPaint(painter: ChestBurst(t, charge, origin, extent)),
                  if (opened)
                    Positioned(
                      top: origin.dy + extent * .41,
                      left: safe.left + 20,
                      right: safe.right + 20,
                      child: RewardSlide(
                          progress: const Interval(.27, .52).transform(t),
                          child: Center(
                              child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: DecoratedBox(
                                      decoration: BoxDecoration(
                                          color: const Color(0x66031c36),
                                          borderRadius:
                                              BorderRadius.circular(24)),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 22, vertical: 7),
                                        child: Text('+$_earned almaz',
                                            style: Theme.of(context)
                                                .textTheme
                                                .headlineSmall
                                                ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                    color: Colors.white)),
                                      ))))),
                    ),
                  Positioned.fromRect(
                    rect: Rect.fromCenter(
                        center: origin, width: extent, height: extent),
                    child: Semantics(
                      label: claimed || opened ? 'Sandıq açıldı' : 'Sandığı aç',
                      button: !claimed && !opened,
                      onTap: claimed || _busy || opened ? null : _open,
                      child: Listener(
                        key: const Key('hold_chest'),
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: _down,
                        onPointerUp: _release,
                        onPointerCancel: _release,
                        onPointerMove: (event) {
                          if (!(Offset.zero & Size.square(extent))
                              .contains(event.localPosition)) {
                            _release(event);
                          }
                        },
                        child: Transform.translate(
                            key: _artKey,
                            offset: Offset(0, 6 * pulse * math.sin(t * 85)),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                if (!reduce)
                                  IgnorePointer(
                                    child: Opacity(
                                      opacity: 0.22,
                                      child: RewardAnimation(
                                        opened
                                            ? RewardMotion.chestOpen
                                            : _pointer != null
                                                ? RewardMotion.chestPress
                                                : RewardMotion.chestIdle,
                                        size: extent,
                                      ),
                                    ),
                                  ),
                                CustomPaint(
                                    key: const Key('chest_art'),
                                    painter: RevealChest(kind,
                                        hold: charge, open: t)),
                              ],
                            )),
                      ),
                    ),
                  ),
                ]);
              },
            ),
            if (!opened && !_busy)
              Positioned(
                top: safe.top + 8,
                left: safe.left + 8,
                child: IziBackButton(color: Colors.white, enabled: !_busy),
              ),
            if (!opened && !_busy)
              Positioned(
                  left: safe.left + 22,
                  right: safe.right + 22,
                  bottom: safe.bottom + h * .09,
                  child: Center(
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 390),
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                            if (claimed || _error != null)
                              Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: Text(
                                      _error ??
                                          (widget.chest == null &&
                                                  widget.claimGoal == null
                                              ? 'Bugünkü mükafatı almısan'
                                              : 'Mükafatı artıq almısan'),
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(color: Colors.white))),
                            if (claimed)
                              TactileButton(
                                  variant: TactileButtonVariant.success,
                                  onPressed: () => Navigator.of(context).pop(),
                                  label: 'Davam et')
                            else
                              ChestHoldHint(
                                  hold: _hold,
                                  onStart: _down,
                                  onRelease: _release,
                                  onActivate: _open),
                          ])))),
          ]);
        }),
      ),
    );
  }

  Widget _repairView(RewardState state) {
    final price = widget.rewards.repairCost;
    final available = state.canRepair && !_repaired;
    return PopScope(
        canPop: !_busy,
        child: Material(
            color: const Color(0xff004d60),
            child: SafeArea(
                child: Column(children: [
              if (available)
                Align(
                  alignment: Alignment.topLeft,
                  child: IziBackButton(color: Colors.white, enabled: !_busy),
                ),
              Expanded(
                  child: Center(
                      child: SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                            RewardAnimation(
                                _repaired
                                    ? RewardMotion.repair
                                    : RewardMotion.streakUnfreeze,
                                size: 120),
                            const SizedBox(height: 16),
                            Text(
                                _error ??
                                    (_repaired
                                        ? 'Seriyan bərpa olundu!'
                                        : available
                                            ? 'Bu gün seriyanı ${state.repairedStreak} günə çatdıra bilərsən.'
                                            : 'Seriyanı bərpa etməyə ehtiyac yoxdur.'),
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(color: Colors.white)),
                            if (available) ...[
                              const SizedBox(height: 16),
                              TactileButton(
                                  key: const Key('repair_streak'),
                                  onPressed: _busy
                                      ? null
                                      : state.balance >= price
                                          ? () => _repair(state.day)
                                          : () => showDiamondSheet(context,
                                              cost: price),
                                  label: 'Bərpa et · $price almaz'),
                              if (state.balance < price)
                                Text(
                                    'Daha ${price - state.balance} almaz lazımdır.',
                                    style:
                                        const TextStyle(color: Colors.white)),
                            ],
                            if (!available) ...[
                              const SizedBox(height: 12),
                              TactileButton(
                                  variant: TactileButtonVariant.neutral,
                                  onPressed: _busy
                                      ? null
                                      : () => Navigator.of(context).pop(),
                                  label: 'Davam et'),
                            ],
                          ])))),
            ]))));
  }
}
