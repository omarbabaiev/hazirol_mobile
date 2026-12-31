import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';

const _aqua = Color(0xff52f5fa);
const _blue = Color(0xff197eff);

void _spark(Canvas canvas, Offset center, double radius, Color color) {
  final path = Path();
  for (var i = 0; i < 8; i++) {
    final p = center +
        Offset.fromDirection(i * math.pi / 4, radius * (i.isEven ? 1 : .38));
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  canvas.drawPath(path..close(), Paint()..color = color);
}

/// Finite effects share one clock each. Keep the underlying controls live.
class _Effect extends StatelessWidget {
  const _Effect(this.ms, this.paint, {super.key});

  final int ms;
  final void Function(Canvas, Size, double) paint;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          duration: Duration(milliseconds: ms),
          tween: Tween(begin: 0, end: 1),
          builder: (_, t, __) => t == 1
              ? const SizedBox.shrink()
              : CustomPaint(painter: _Frame(t, paint)),
        ),
      ),
    );
  }
}

class _Frame extends CustomPainter {
  const _Frame(this.t, this.draw);
  final double t;
  final void Function(Canvas, Size, double) draw;

  @override
  void paint(Canvas canvas, Size size) => draw(canvas, size, t);

  @override
  bool shouldRepaint(_Frame oldDelegate) =>
      oldDelegate.t != t || oldDelegate.draw != draw;
}

class AnswerShine extends StatelessWidget {
  const AnswerShine({super.key});

  @override
  Widget build(BuildContext context) => const _Effect(520, _paint);

  static void _paint(Canvas c, Size size, double t) {
    final w = size.width;
    final h = size.height - 3;
    final x = w * (1.65 * t - .32);
    final opacity = math.sin(t * math.pi);
    c.save();
    c.clipRRect(
        RRect.fromLTRBR(0, 0, w, h, const Radius.circular(AppRadius.md)));
    c.drawPath(
        Path()
          ..moveTo(x, 0)
          ..relativeLineTo(.24 * w, 0)
          ..relativeLineTo(-.44 * h, h)
          ..relativeLineTo(-.24 * w, 0)
          ..close(),
        Paint()..color = Colors.white.withValues(alpha: .32 * opacity));
    for (final p in [Offset(16, 10), Offset(w - 16, h - 10)]) {
      _spark(c, p, 8 * opacity, Colors.white.withValues(alpha: .9 * opacity));
    }
    c.restore();
  }
}

class QuizProgress extends StatelessWidget {
  const QuizProgress(
      {super.key, required this.progress, required this.perfect});
  final double progress;
  final bool perfect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: Stack(alignment: Alignment.center, children: [
        ChunkyProgressBar(value: progress, color: AppColors.iziOrange),
        if (perfect) ...[
          Positioned.fill(
            bottom: 28,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('QÜSURSUZ',
                  style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? _aqua
                          : const Color(0xff075eb7),
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .8)),
            ),
          ),
          Positioned.fill(
            top: 14,
            bottom: 14,
            child: TweenAnimationBuilder<double>(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 520),
              tween: Tween(begin: 0, end: 1),
              builder: (_, t, __) => Opacity(
                opacity: Curves.easeOut.transform(t),
                child: DecoratedBox(
                    decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  gradient: LinearGradient(
                    colors: const [_aqua, Color(0xff00d8d9), _blue],
                    stops: [0, .5 + .36 * math.sin(2 * math.pi * t), 1],
                  ),
                )),
              ),
            ),
          ),
        ],
        if (progress > 0)
          Positioned.fill(
            child: _Effect(1150, _shine, key: ValueKey((progress, perfect))),
          ),
      ]),
    );
  }

  void _shine(Canvas c, Size size, double t) {
    final w = size.width * progress;
    final x = w * (t * 1.5 - .25);
    final y = size.height / 2;
    c.save();
    c.clipRRect(RRect.fromLTRBR(0, y - 7, w, y + 7, const Radius.circular(7)));
    final rect =
        Rect.fromCenter(center: Offset(x, y), width: w * .56, height: 14);
    c.drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0x00ffffff), Color(0x91ffffff), Color(0x00ffffff)],
          ).createShader(rect));
    c.restore();
    if (w < 25) return;
    final color = perfect ? _aqua : AppColors.primary;
    for (var i = 0; i < 3; i++) {
      final p = const Interval(.22, 1).transform(t);
      _spark(
          c,
          Offset(w * (.2 + .3 * i), y + (i.isEven ? 1 : -1) * (5 + 11 * p)),
          5 * math.sin(p * math.pi),
          color);
    }
  }
}

/// The two highlights move at constant speed even around the corners.
class FinishButton extends StatelessWidget {
  const FinishButton({super.key, required this.child, required this.active});
  final Widget child;
  final bool active;

  @override
  Widget build(BuildContext context) => Stack(children: [
        child,
        if (active) const Positioned.fill(child: _Effect(3600, _rim)),
      ]);

  static void _rim(Canvas c, Size size, double t) {
    final edge = RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(1.5), const Radius.circular(AppRadius.md));
    final metric = (Path()..addRRect(edge)).computeMetrics().first;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final fade = (1 - const Interval(.82, 1).transform(t));
    for (final offset in [0.0, .5]) {
      final start = (t * 2 + offset) % 1;
      for (var i = 0; i < 4; i++) {
        final a = (start + i * .045) % 1;
        final b = a + .046;
        paint
          ..color = Color.lerp(_aqua, Colors.white, i / 3)!
              .withValues(alpha: (.35 + i * .21) * fade)
          ..strokeWidth = 3;
        c.drawPath(
            metric.extractPath(
                a * metric.length, math.min(1.0, b) * metric.length),
            paint);
        if (b > 1) {
          c.drawPath(metric.extractPath(0, (b - 1) * metric.length), paint);
        }
      }
    }
  }
}

/// Resolve both endpoints after layout, including safe insets and sheet motion.
class PerfectStrike extends StatelessWidget {
  const PerfectStrike({super.key, required this.bar, required this.button});
  final GlobalKey bar;
  final GlobalKey button;

  @override
  Widget build(BuildContext context) => _Effect(1150, (c, size, t) {
        if (t < .22) return;
        final layer = context.findRenderObject() as RenderBox?;
        final top = bar.currentContext?.findRenderObject() as RenderBox?;
        final bottom = button.currentContext?.findRenderObject() as RenderBox?;
        if (layer == null || top == null || bottom == null) return;
        final a = layer
            .globalToLocal(top.localToGlobal(top.size.center(Offset.zero)));
        final b = layer.globalToLocal(
            bottom.localToGlobal(bottom.size.topCenter(Offset.zero)));
        if (b.dy <= a.dy || b.dy > size.height) return;
        _strike(c, size, t, a, b);
      });
}

void _strike(Canvas c, Size size, double t, Offset a, Offset b) {
  final split = const Interval(.56, .95, curve: Curves.easeOut).transform(t);
  final power = const Interval(.22, .34, curve: Curves.easeOut).transform(t) *
      (1 - split);
  final axis = b - a;
  final bolt = Path()..moveTo(a.dx, a.dy);
  for (var i = 1; i <= 8; i++) {
    final p = a + axis * (i / 8);
    final dx =
        i == 8 ? 0.0 : (i.isEven ? 1 : -1) * (8 + 9 * math.sin(i + t * 18));
    bolt.lineTo(p.dx + dx, p.dy);
  }
  final paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.bevel;
  for (final width in [36.0, 16.0, 5.0]) {
    paint
      ..strokeWidth = width * power
      ..color = (width == 5 ? Colors.white : _aqua)
          .withValues(alpha: power * (width == 36 ? .28 : .9));
    if (power > 0) c.drawPath(bolt, paint);
  }
  if (split == 0) return;
  final fade = 1 - const Interval(.62, 1).transform(t);
  for (var i = 0; i < 14; i++) {
    final origin = a + axis * (.1 + (i * .31) % .8);
    final delta = Offset(
        (i.isEven ? 1 : -1) * size.width * (.19 + .23 * (i % 4) / 3),
        56 * math.cos(i.toDouble()));
    final end = origin + delta * split;
    final tail = end - delta * (.35 * (1 - split));
    c.drawPath(
        Path()
          ..moveTo(tail.dx, tail.dy)
          ..relativeLineTo(6, -8)
          ..lineTo(end.dx, end.dy),
        paint
          ..color = _aqua.withValues(alpha: fade)
          ..strokeWidth = 5 * fade);
    _spark(c, end, (6 + i % 5) * fade, _aqua.withValues(alpha: fade));
  }
}

/// One tap skips the reveal without passing the tap to a result action.
class QuizFinishIntro extends StatelessWidget {
  const QuizFinishIntro(
      {super.key, required this.onFinish, required this.serverGraded});
  final bool serverGraded;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      label: 'Test bitdi. Nəticəyə keç',
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onFinish,
        child: ExcludeSemantics(
          child: IgnorePointer(
            child: LayoutBuilder(builder: (context, constraints) {
              final size = constraints.biggest;
              final d = math.min(size.width * .88, size.height * .55);
              final safeTop = MediaQuery.paddingOf(context).top;
              final destination =
                  safeTop + AppSpacing.xxl + AppSpacing.sm + 118 * .56;
              return TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 1700),
                tween: Tween(begin: 0, end: 1),
                onEnd: onFinish,
                child: const HazirolMascot(
                    size: 118, mood: MascotMood.highFive, showShadowPad: false),
                builder: (context, t, fox) {
                  final enter =
                      const Interval(0, .28, curve: Curves.easeOutCubic)
                          .transform(t);
                  final lift =
                      const Interval(.5, .84, curve: Curves.easeInOutCubic)
                          .transform(t);
                  final center = Offset(
                    size.width * (.5 - .76 * (1 - enter)),
                    size.height * .4 * (1 - lift) + destination * lift,
                  );
                  return Stack(clipBehavior: Clip.hardEdge, children: [
                    Positioned.fill(
                      child: CustomPaint(
                          painter: _Frame(
                              t,
                              (c, s, t) =>
                                  _burst(c, s, t, center, d, palette.canvas))),
                    ),
                    // Server sessions never show an answer verdict in the
                    // question UI. Play the strike here once grading is final.
                    if (serverGraded &&
                        t < .58 &&
                        safeTop + 50 < size.height * .17) ...[
                      Positioned.fill(
                          child: _Effect(960, (c, s, phase) {
                        if (phase < .22) return;
                        _strike(c, s, phase, Offset(s.width / 2, safeTop + 29),
                            Offset(s.width / 2, s.height * .7));
                      })),
                      Positioned(
                        top: safeTop + 8,
                        left: size.width * .14,
                        right: size.width * .14,
                        child: Opacity(
                          opacity: 1 - const Interval(.42, .58).transform(t),
                          child: const QuizProgress(progress: 1, perfect: true),
                        ),
                      ),
                    ],
                    Positioned(
                      left: center.dx - 118 * .59,
                      top: center.dy - 59,
                      child: Transform.scale(
                          scale: d / 118 * (1 - lift) + lift, child: fox),
                    ),
                    Positioned(
                      left: 20,
                      right: 20,
                      top: size.height * .71,
                      child: Opacity(
                        opacity:
                            enter * (1 - const Interval(.46, .57).transform(t)),
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Test bitdi!',
                                style: TextStyle(
                                    fontSize: 36,
                                    fontWeight: FontWeight.w900,
                                    color: palette.brightness == Brightness.dark
                                        ? _aqua
                                        : const Color(0xff075eb7)))),
                      ),
                    ),
                  ]);
                },
              );
            }),
          ),
        ),
      ),
    );
  }

  static void _burst(
      Canvas c, Size s, double t, Offset center, double d, Color bg) {
    final reach = s.longestSide * 1.4;
    final wave =
        const Interval(.46, .65, curve: Curves.easeInCubic).transform(t);
    final clear =
        const Interval(.78, .99, curve: Curves.easeInCubic).transform(t);
    final paint = Paint();
    c.save();
    c.clipRect(Offset.zero & s);
    c.translate(center.dx, center.dy);
    c.rotate(-.16);
    if (wave < 1) {
      final band = Path()
        ..moveTo(-reach, -d * .42)
        ..lineTo(-d * .18, -d * .42)
        ..relativeLineTo(-14, 19)
        ..lineTo(reach, -d * .42)
        ..lineTo(reach, d * .42)
        ..lineTo(d * .18, d * .42)
        ..relativeLineTo(14, -19)
        ..lineTo(-reach, d * .42)
        ..close();
      c.drawPath(band, paint..color = const Color(0xff1edbef));
      c.drawPath(
          band,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = const Color(0xffa3f6ff)
            ..strokeWidth = 16);
    }
    if (wave > 0) {
      c.drawCircle(
          Offset.zero, reach * wave, paint..color = const Color(0xff1edbef));
      c.drawCircle(
          Offset.zero,
          d * wave,
          Paint()
            ..shader = const RadialGradient(
                    colors: [Color(0xdfffffff), Color(0x00ffffff)])
                .createShader(
                    Rect.fromCircle(center: Offset.zero, radius: d * wave)));
      for (var i = 0; i < 12; i++) {
        c.rotate(math.pi / 6);
        final r = reach * wave * (i.isEven ? 1 : .62);
        c.drawPath(
            Path()
              ..moveTo(r * .08, 0)
              ..lineTo(r * .48, -7)
              ..relativeLineTo(-12, 13)
              ..lineTo(r, -30)
              ..lineTo(r, 16)
              ..lineTo(r * .38, 26)
              ..relativeLineTo(12, -19)
              ..close(),
            paint
              ..color =
                  i.isEven ? const Color(0x99ffffff) : const Color(0x44267cff));
      }
    }
    if (clear > 0) c.drawCircle(Offset.zero, reach * clear, paint..color = bg);
    c.restore();
  }
}

class StatReveal extends StatelessWidget {
  const StatReveal(
      {super.key,
      required this.index,
      required this.color,
      required this.builder});
  final int index;
  final Color color;
  final Widget Function(double count) builder;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return builder(1);
    final delay = index * 400;
    final total = delay + 720;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      builder: (context, t, _) {
        final ms = (t * total - delay).clamp(0.0, 720.0);
        final enter = (ms / 260).clamp(0.0, 1.0);
        final count = Curves.easeOutCubic.transform((ms / 480).clamp(0.0, 1.0));
        final p = ((ms - 350) / 370).clamp(0.0, 1.0);
        return Transform.scale(
          scale: .78 + .22 * Curves.easeOutBack.transform(enter),
          child: Opacity(
            opacity: enter,
            child: CustomPaint(
              foregroundPainter: _Frame(p, (canvas, size, p) {
                if (p <= 0 || p >= 1) return;
                final pulse = math.sin(math.pi * p);
                canvas.drawRRect(
                  RRect.fromRectAndRadius((Offset.zero & size).deflate(1.5),
                      const Radius.circular(AppRadius.md)),
                  Paint()
                    ..style = PaintingStyle.stroke
                    ..color = color.withValues(alpha: .85 * pulse)
                    ..strokeWidth = 3 * pulse,
                );
                final radius = 7 * pulse;
                _spark(
                    canvas, Offset(size.width - 8, 9 - 12 * p), radius, color);
                _spark(canvas, Offset(8, size.height - 10 + 10 * p), radius,
                    color);
              }),
              child: builder(count),
            ),
          ),
        );
      },
    );
  }
}
