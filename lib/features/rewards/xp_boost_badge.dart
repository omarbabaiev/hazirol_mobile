import 'package:hazirol_mobile/core/design_system/widgets/reward_reveal.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';

/// Only the badge ticks. Its parent passes a new wallet after purchases.
class XpBoostBadge extends StatefulWidget {
  const XpBoostBadge(this.wallet, {super.key, this.inactive});

  final RewardState wallet;
  final Widget? inactive;

  @override
  State<XpBoostBadge> createState() => _XpBoostBadgeState();
}

class _XpBoostBadgeState extends State<XpBoostBadge> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(XpBoostBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.wallet.xpBoostUntil != oldWidget.wallet.xpBoostUntil) {
      _schedule();
    }
  }

  void _schedule() {
    _timer?.cancel();
    if (!widget.wallet.isXpBoostActive(DateTime.now())) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (!widget.wallet.isXpBoostActive(DateTime.now())) timer.cancel();
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.wallet.xpBoostRemaining(DateTime.now());
    if (remaining == Duration.zero) {
      return widget.inactive ?? const SizedBox.shrink();
    }
    final seconds = (remaining.inMilliseconds / 1000).ceil();
    final time =
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.questionBackground,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          TweenAnimationBuilder<double>(
              key: ValueKey(seconds ~/ 4),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 740),
              tween: Tween(begin: 0, end: 1),
              builder: (_, t, child) => CustomPaint(
                  painter: RewardFlare(t, const Color(0xffad61ff)),
                  child: Transform.scale(
                      scale: 1 + .8 * t * (1 - t), child: child)),
              child: const AppSvgIcon(AppIconAssets.xpBolt, size: 18)),
          const SizedBox(width: 4),
          Text('2× XP · $time',
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(color: p.questionInk)),
        ]),
      ),
    );
  }
}
