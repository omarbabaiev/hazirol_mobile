import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';

import 'reward_art.dart';

/// A confirmed chest reward is consumed by one visible wallet only. Hidden
/// tabs can still animate their number later without replaying the sounds.
class DiamondCount extends StatefulWidget {
  const DiamondCount(this.balance,
      {super.key,
      this.style,
      this.suffix = '',
      this.wallet,
      this.iconSize = 24});
  final int balance;
  final TextStyle? style;
  final String suffix;
  final RewardRepository? wallet;
  final double iconSize;

  static final _pending = Expando<DiamondDelivery>();

  static void deliver(RewardRepository wallet, int amount, Offset source) {
    final balance = wallet.state.balance;
    final previous = _pending[wallet];
    if (previous != null && previous.balance == balance - amount) {
      amount += previous.amount;
    }
    _pending[wallet] = DiamondDelivery(amount, balance, source);
  }

  @override
  State<DiamondCount> createState() => _DiamondCountState();
}

class _DiamondCountState extends State<DiamondCount>
    with SingleTickerProviderStateMixin {
  final _icon = GlobalKey();
  final _portal = OverlayPortalController();
  late final _pulse = AnimationController(vsync: this, value: 1)
    ..addListener(_sound)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed && _portal.isShowing) {
        _portal.hide();
      }
    });
  late int _from = widget.balance;
  late int _target = widget.balance;
  bool _visible = false;
  bool _reduce = false;
  DiamondDelivery? _flight;
  int _played = 0;
  int get _ms => (_pulse.value * (_flight?.duration ?? 0)).round();

  void _sound() {
    final flight = _flight;
    if (flight == null || !_visible || _reduce) return;
    final landed = flight.landed(_ms);
    while (_played < landed) {
      final notes = Sfx.gemNotes;
      final last = _played == flight.count - 1;
      notes[last ? notes.length - 1 : _played % (notes.length - 1)].play();
      _played++;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = ModalRoute.isCurrentOf(context) != false &&
        Visibility.of(context) &&
        TickerMode.of(context);
    _reduce = MediaQuery.disableAnimationsOf(context);
    _sync();
  }

  @override
  void didUpdateWidget(DiamondCount oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  int get _number =>
      _flight?.valueAt(_ms) ??
      (_from +
              (_target - _from) *
                  const Interval(.16, .91, curve: Curves.easeInOutCubic)
                      .transform(_pulse.value))
          .round();

  void _sync() {
    final wallet = widget.wallet;
    final pending = wallet == null ? null : DiamondCount._pending[wallet];
    if (_reduce || widget.balance < _target || (!_visible && _flight != null)) {
      if (wallet != null && (_reduce || widget.balance < _target)) {
        DiamondCount._pending[wallet] = null;
      }
      _flight = null;
      _from = _target = widget.balance;
      _pulse.value = 1;
      if (_portal.isShowing) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _flight == null) _portal.hide();
        });
      }
      return;
    }
    if (!_visible) return;
    if (pending != null &&
        wallet != null &&
        pending.balance == widget.balance) {
      DiamondCount._pending[wallet] = null;
      _target = widget.balance;
      _played = 0;
      _flight = pending;
      _pulse.duration = Duration(milliseconds: pending.duration);
      _pulse.value = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _flight != pending || !_visible) return;
        _portal.show();
        _pulse.forward();
      });
    } else if (widget.balance != _target) {
      _from = _number;
      _target = widget.balance;
      _flight = null;
      _pulse.duration = const Duration(milliseconds: 920);
      _pulse.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = AnimatedBuilder(
        animation: _pulse,
        builder: (_, __) {
          final pop = _flight?.impact(_ms) ?? math.sin(math.pi * _pulse.value);
          final text = Transform.scale(
              scale: 1 + .14 * pop,
              child: Text('$_number${widget.suffix}', style: widget.style));
          if (widget.wallet == null) return text;
          return Row(mainAxisSize: MainAxisSize.min, children: [
            Transform.scale(
                key: _icon,
                scale: 1 + .32 * pop,
                child:
                    AppSvgIcon(AppIconAssets.diamond, size: widget.iconSize)),
            const SizedBox(width: 4),
            Flexible(child: text),
          ]);
        });
    if (widget.wallet == null) return value;
    return OverlayPortal.targetsRootOverlay(
      controller: _portal,
      overlayChildBuilder: (_) => Positioned.fill(
          child: IgnorePointer(
              child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (_, __) {
                    final flight = _flight;
                    if (flight == null) return const SizedBox.shrink();
                    return CustomPaint(
                        painter: WalletDiamondFlight(flight, _ms, _icon));
                  }))),
      child: value,
    );
  }
}
