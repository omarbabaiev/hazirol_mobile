import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';

/// Mounted over the quiz only while the checked answer is on screen.
class AnswerStreakOverlay extends StatelessWidget {
  const AnswerStreakOverlay({super.key, required this.run});

  final int run;

  static bool isMilestone(int run) => run == 3 || (run > 0 && run % 5 == 0);

  @override
  Widget build(BuildContext context) {
    if (!isMilestone(run)) return const SizedBox.shrink();
    return IgnorePointer(
      child: _Celebration(key: ValueKey(run), run: run),
    );
  }
}

class _Celebration extends StatefulWidget {
  const _Celebration({super.key, required this.run});

  final int run;

  @override
  State<_Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends State<_Celebration>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.run >= 5 ? 1740 : 1150),
    // Keep the static message readable when motion is disabled.
    animationBehavior: AnimationBehavior.preserve,
  )..forward();

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final mood = switch (widget.run) {
      >= 20 => MascotMood.perfectQuiz,
      >= 15 => MascotMood.celebrating,
      >= 10 => MascotMood.proud,
      >= 5 => MascotMood.highFive,
      _ => MascotMood.clapping,
    };
    final label = '${widget.run} ARDICIL DÜZ!';
    const style = TextStyle(
      fontSize: 36,
      fontWeight: FontWeight.w700,
      letterSpacing: .4,
      height: 1.2,
    );
    return AnimatedBuilder(
      animation: _clock,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Stack(
            children: [
              ExcludeSemantics(
                child: Text(label,
                    style: style.copyWith(
                      foreground: Paint()
                        ..style = PaintingStyle.stroke
                        ..strokeJoin = StrokeJoin.round
                        ..strokeWidth = 9
                        ..color = const Color(0xffffb600),
                      shadows: const [
                        Shadow(color: Color(0xffcb6200), offset: Offset(0, 4)),
                        Shadow(
                            color: Colors.black38,
                            blurRadius: 12,
                            offset: Offset(0, 6)),
                      ],
                    )),
              ),
              Semantics(
                container: true,
                liveRegion: true,
                child: Text(label, style: style.copyWith(color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
      builder: (context, child) {
        if (_clock.isCompleted) return const SizedBox.shrink();
        final t = _clock.value;
        final leap = !reduced && widget.run == 5
            ? const Interval(.16, .62).transform(t)
            : 0.0;
        final celebration = Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            child!,
            Positioned(
                bottom: 54 + 88 * leap * (1 - leap),
                child: HazirolMascot(
                  key: ValueKey('combo_mascot_${widget.run}'),
                  size: widget.run >= 10 ? 112 : 88,
                  decorative: true,
                  mood: mood,
                )),
          ],
        );
        if (reduced) return Center(child: celebration);
        final enter =
            const Interval(0, .18, curve: Curves.easeOutBack).transform(t);
        final exit = const Interval(.83, 1, curve: Curves.easeIn).transform(t);
        return CustomPaint(
          painter: widget.run >= 5 && t < .55 ? _Lightning(t / .55) : null,
          child: Center(
            child: Opacity(
              opacity: 1 - exit,
              child: Transform.scale(
                  scale: .55 + .45 * enter - .12 * exit, child: celebration),
            ),
          ),
        );
      },
    );
  }
}

class _Lightning extends CustomPainter {
  const _Lightning(this.phase);

  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final width = math.min(size.width, 480.0);
    final paint = Paint()..color = const Color(0xffffda49);
    // Trace the bolt upwards, then pull its tail away from the answer.
    final path = Path();
    const bends = [0.0, .06, -.14, -.08, .08, -.07, .02];
    for (var i = 0; i < bends.length; i++) {
      final x = center.dx + width * bends[i];
      final y = size.height * (.91 - .135 * i);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final metric = path.computeMetrics().first;
    final bolt = metric.extractPath(
      metric.length * const Interval(.42, 1).transform(phase),
      metric.length * const Interval(0, .32).transform(phase),
    );
    paint
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.bevel
      ..strokeWidth = 3 + 10 * math.sin(math.pi * phase);
    canvas.drawPath(bolt, paint);
    canvas.drawPath(
        bolt,
        paint
          ..color = const Color(0xfffff4b0)
          ..strokeWidth = 2);

    paint
      ..style = PaintingStyle.fill
      ..color = const Color(0xffffc322);
    for (var i = 0; i < 12; i++) {
      final angle = (i + .5) * math.pi / 6;
      final offset = Offset.fromDirection(angle, width * (.22 + .27 * phase));
      final r = (i.isEven ? 9 : 6) * math.sin(math.pi * phase);
      canvas.save();
      canvas.translate(center.dx + offset.dx, center.dy + offset.dy * .66);
      canvas.rotate(angle + phase);
      canvas.drawPath(
          Path()
            ..moveTo(0, -r)
            ..lineTo(r * .45, 0)
            ..lineTo(0, r)
            ..lineTo(-r * .45, 0)
            ..close(),
          paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Lightning oldDelegate) => phase != oldDelegate.phase;
}
