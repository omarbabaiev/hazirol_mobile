import 'package:hazirol_mobile/core/design_system/widgets/reward_reveal.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';

/// Celebrates an already confirmed streak. Tapping never spends protection.
class StreakUnfreezeScreen extends StatefulWidget {
  const StreakUnfreezeScreen({super.key, required this.onComplete});

  final VoidCallback onComplete;

  @override
  State<StreakUnfreezeScreen> createState() => _StreakUnfreezeScreenState();
}

class _StreakUnfreezeScreenState extends State<StreakUnfreezeScreen>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 960),
  );
  bool _thawing = false;
  double _angle = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_thawing) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _motion.value = 0;
    } else if (!_motion.isAnimating) {
      _motion.repeat(period: const Duration(milliseconds: 1550));
    }
  }

  double get _sway => .065 * math.sin(2 * math.pi * _motion.value);

  Future<void> _thaw() async {
    if (_thawing) return;
    _angle = _sway;
    _thawing = true;
    AppHaptics.success();
    if (!MediaQuery.disableAnimationsOf(context)) {
      await _motion.forward(from: 0);
    }
    if (mounted) widget.onComplete();
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size =
        (MediaQuery.sizeOf(context).shortestSide * .46).clamp(112.0, 208.0);
    final flame = AppSvgIcon(AppIconAssets.streakFlame, size: size);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xff205ab2),
        body: Semantics(
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _thaw,
            child: SizedBox.expand(
              child: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 28, vertical: 24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      AnimatedBuilder(
                        animation: _motion,
                        child: ColorFiltered(
                          // Map the fox flame's warm layers to ice and snow.
                          colorFilter: const ColorFilter.matrix([
                            0,
                            .94,
                            0,
                            0,
                            0,
                            .58,
                            .45,
                            0,
                            0,
                            0,
                            .93,
                            .12,
                            0,
                            0,
                            0,
                            0,
                            0,
                            0,
                            1,
                            0,
                          ]),
                          child: flame,
                        ),
                        builder: (context, ice) {
                          final t = _thawing ? _motion.value : 0.0;
                          final melt = const Interval(.08, .48).transform(t);
                          final glow = Color.lerp(
                              AppColors.info, AppColors.iziOrange, melt)!;
                          return Transform.rotate(
                            angle: _thawing ? _angle * (1 - melt) : _sway,
                            child: Transform.scale(
                              scale: 1 -
                                  .09 * math.sin(math.pi * math.min(1, t * 5)) +
                                  .14 *
                                      math.sin(math.pi *
                                          const Interval(.2, .8).transform(t)),
                              child: CustomPaint(
                                  foregroundPainter: RewardFlare(
                                      const Interval(.14, .96).transform(t),
                                      const Color(0xff87e8ff),
                                      ice: true),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                            color: glow,
                                            blurRadius: size * .5,
                                            spreadRadius: size * .12)
                                      ],
                                    ),
                                    child: Stack(
                                        alignment: Alignment.center,
                                        clipBehavior: Clip.none,
                                        children: [
                                          if (melt > 0) flame,
                                          Opacity(
                                              opacity: 1 - melt, child: ice),
                                          for (var i = 0; i < 8; i++)
                                            if (i.isEven || t > 0)
                                              Transform.translate(
                                                offset: Offset.fromDirection(
                                                    i * math.pi / 4 - .55,
                                                    size * (.44 + .43 * melt)),
                                                child: Opacity(
                                                  opacity: (1 - melt) *
                                                      (i.isEven
                                                          ? 1
                                                          : math.sin(
                                                              math.pi * melt)),
                                                  child: Icon(
                                                      Icons
                                                          .auto_awesome_rounded,
                                                      size: size *
                                                          (i % 3 == 0
                                                              ? .12
                                                              : .075),
                                                      color: Colors.white),
                                                ),
                                              ),
                                        ]),
                                  )),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 36),
                      Text('Seriyanın buzunu əritmək üçün ekrana toxun!',
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  height: 1.3)),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
