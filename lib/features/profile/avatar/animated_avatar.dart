import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'avatar_style.dart';
import 'avatar_view.dart';

/// A game can set [mood] and aim [gaze] at a board square (-1..1 per axis).
class AnimatedAvatar extends StatefulWidget {
  const AnimatedAvatar(this.style,
      {super.key, this.mood = AvatarMood.idle, this.gaze});
  final AvatarStyle style;
  final AvatarMood mood;
  final Offset? gaze;

  @override
  State<AnimatedAvatar> createState() => _AnimatedAvatarState();
}

class _AnimatedAvatarState extends State<AnimatedAvatar>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1500))
    ..addStatusListener(_schedule);
  Timer? _pause;
  bool _active = false;
  int _cycle = 0;

  void _schedule(AnimationStatus status) {
    if (status != AnimationStatus.completed || !_active) return;
    _pause =
        Timer(Duration(milliseconds: const [1900, 3200, 2400][_cycle % 3]), () {
      _cycle++;
      _motion.forward(from: 0);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final enabled = TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    if (_active == enabled) return;
    _active = enabled;
    _pause?.cancel();
    _cycle = 0;
    if (enabled) {
      _motion.forward(from: 0);
    } else {
      _motion.reset();
    }
  }

  @override
  void didUpdateWidget(AnimatedAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_active && oldWidget.mood != widget.mood) {
      _pause?.cancel();
      _cycle = 0;
      _motion.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pause?.cancel();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
      // Leave space for tall hats when the head rises.
      child: FractionallySizedBox(
          heightFactor: .95,
          alignment: Alignment.bottomCenter,
          child: AnimatedBuilder(
            animation: _motion,
            builder: (context, _) {
              final t = _motion.value;
              final direction = _cycle.isEven ? 1.0 : -1.0;
              double pulse(double center, double radius) {
                final x = ((t - center) / radius).abs().clamp(0.0, 1.0);
                return (1 + math.cos(x * math.pi)) / 2;
              }

              final glance = pulse(.56, .36);
              final lift = _cycle == 0 ? pulse(.22, .22) : 0.0;
              final focus = widget.mood == AvatarMood.thinking;
              final gaze = widget.gaze ??
                  (focus
                      ? const Offset(.65, -.7)
                      : Offset(direction * glance, -.3 * glance));
              return AvatarView(widget.style,
                  pose: AvatarPose(
                    mood: widget.mood,
                    blink: pulse(.16, .075),
                    tilt: direction * (.045 * glance + .065 * lift),
                    rise: 2.5 * pulse(.5, .5) + 6 * lift,
                    gaze: gaze,
                  ));
            },
          )));
}
