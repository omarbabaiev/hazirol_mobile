import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'energy_art.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

class EnergyCharge extends StatelessWidget {
  const EnergyCharge(
      {super.key,
      required this.amount,
      required this.target,
      this.targetFraction = .94,
      required this.onDone});
  final int amount;
  final GlobalKey target;
  final double targetFraction;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final canvas = context.palette.canvas;
    return Semantics(
        liveRegion: true,
        label: '+$amount enerji əlavə olundu!',
        child: TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 2050),
            tween: Tween(begin: 0, end: 2.05),
            onEnd: onDone,
            child: const HazirolMascot(size: 184, mood: MascotMood.highFive),
            builder: (context, t, fox) {
              double phase(double start, double end) =>
                  ((t - start) / (end - start)).clamp(0.0, 1.0);
              final enter = Curves.easeOutCubic.transform(phase(0, .44));
              final exit = Curves.easeIn.transform(phase(1.39, 1.82));
              final flight = Curves.easeInOut.transform(phase(1.52, 1.91));
              final pop = Curves.easeOutBack.transform(phase(.46, .75));
              final charge = phase(.58, 1.29);
              final jump = math.sin(math.pi * phase(1.17, 1.71));
              return LayoutBuilder(builder: (context, box) {
                final center = box.biggest.center(Offset.zero);
                final bar =
                    target.currentContext?.findRenderObject() as RenderBox?;
                final origin = context.findRenderObject() as RenderBox;
                final dest = bar != null && bar.hasSize
                    ? origin.globalToLocal(bar.localToGlobal(Offset(
                        bar.size.width * targetFraction, bar.size.height / 2)))
                    : Offset(center.dx, 70);
                final scale = math.min(1.0, box.maxHeight / 440);
                final start = center + Offset(0, 64 * scale);
                final point = Offset.lerp(start, dest, flight)! +
                    Offset(-46 * math.sin(math.pi * flight), 0);
                return Stack(clipBehavior: Clip.hardEdge, children: [
                  Positioned.fill(
                      child: ColoredBox(
                          color: canvas.withValues(
                              alpha: phase(0, .18) * (1 - phase(1.55, 1.91))))),
                  Positioned(
                      left: center.dx -
                          92 +
                          (1 - enter + exit) * (center.dx + 130),
                      top: center.dy -
                          92 +
                          scale *
                              (-95 +
                                  36 * math.sin(math.pi * phase(.35, .8)) -
                                  42 * jump),
                      child: Transform.rotate(
                          angle: .55 * (1 - enter) + exit,
                          child: Transform.scale(scale: scale, child: fox))),
                  if (t > .46)
                    Positioned(
                        left: point.dx - 100,
                        top: point.dy - 70,
                        child: Transform.scale(
                            scale: scale *
                                pop *
                                (1 - flight * .87) *
                                (1 - phase(1.89, 2.03)),
                            child: CustomPaint(
                                size: const Size(200, 140),
                                painter: _ChargePainter(t, charge, amount)))),
                  if (t > 1.82)
                    Positioned(
                        left: dest.dx - 32,
                        top: dest.dy - 32,
                        child: Opacity(
                            opacity: 1 - phase(1.83, 2.05),
                            child: const Icon(Icons.auto_awesome,
                                size: 64, color: Color(0xffffce36)))),
                ]);
              });
            }));
  }
}

class _ChargePainter extends CustomPainter {
  const _ChargePainter(this.time, this.charge, this.amount);
  final double time, charge;
  final int amount;
  @override
  void paint(Canvas c, Size size) {
    const gold = Color(0xffffd52e);
    final paint = Paint()
      ..color = gold
      ..strokeJoin = StrokeJoin.round;
    c.translate(100, 70);
    final burst = ((time - 1.22) / .41).clamp(0.0, 1.0);
    if (burst > 0) {
      for (int i = 0; i < 12; i++) {
        c.save();
        c.rotate(i * math.pi / 6 + .18);
        c.translate(70 + 74 * burst, 0);
        c.rotate(burst * 3);
        c.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(
                    center: Offset.zero,
                    width: 12 * (1 - burst),
                    height: 18 * (1 - burst)),
                const Radius.circular(3)),
            paint);
        c.restore();
      }
    }
    if (time < 1.24) {
      for (final side in [-1, 1]) {
        final x = side * 32.0;
        final flicker = math.sin(time * 49) * 5;
        final path = Path()
          ..moveTo(x, -97)
          ..lineTo(x + side * 13 + flicker, -74)
          ..lineTo(x + flicker, -70)
          ..lineTo(x + side * 14, -42);
        c.drawPath(
            path,
            paint
              ..style = PaintingStyle.stroke
              ..strokeWidth = 8);
        c.drawPath(
            path,
            paint
              ..color = Colors.white
              ..strokeWidth = 3);
        paint
          ..color = gold
          ..style = PaintingStyle.fill;
      }
    }
    final face = Color.lerp(EnergyColors.pink, const Color(0xffffaa16),
        burst.clamp(0.0, .45) / .45)!;
    RRect body(double inset) => RRect.fromRectAndRadius(
        Rect.fromLTRB(-76 + inset, -52 + inset, 68 - inset, 52 - inset),
        Radius.circular(28 - inset));
    c.drawRRect(body(0).shift(const Offset(0, 5)),
        paint..color = EnergyColors.pinkDeep);
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTRB(52, -24, 85, 24), const Radius.circular(14)),
        paint..color = gold);
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTRB(68, -16, 78, 16), const Radius.circular(6)),
        paint..color = face);
    c.drawRRect(body(0), paint..color = gold);
    c.drawRRect(body(8), paint..color = face);
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-55, -35, 42, 9), const Radius.circular(5)),
        paint..color = Colors.white54);
    final text = TextPainter(
        text: TextSpan(
            text: '+${math.max(1, (amount * charge).round())}',
            style: const TextStyle(
                fontSize: AppFontSize.display,
                fontFamily: "IziRounded",
                fontWeight: FontWeight.w700,
                color: Colors.white,
                shadows: [
                  Shadow(color: Colors.black26, offset: Offset(0, 3))
                ])),
        textDirection: TextDirection.ltr)
      ..layout();
    text.paint(c, Offset(-4 - text.width / 2, 4 - text.height / 2));
    text.dispose();
  }

  @override
  bool shouldRepaint(_ChargePainter old) =>
      old.time != time || old.amount != amount;
}
