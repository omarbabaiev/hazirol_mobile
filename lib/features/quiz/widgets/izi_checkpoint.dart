import 'package:hazirol_mobile/core/design_system/widgets/reveal_action.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

enum QuizCheckpoint {
  five(5, MascotMood.highFive, Sfx.checkpoint5),
  ten(10, MascotMood.clapping, Sfx.checkpoint10),
  twenty(20, MascotMood.celebrating, Sfx.checkpoint20);

  const QuizCheckpoint(this.count, this.mood, this.sound);
  final int count;
  final MascotMood mood;
  final Sfx sound;

  static QuizCheckpoint? at(int answered, int remaining) {
    if (remaining <= 0) return null;
    for (final step in values) {
      if (answered == step.count) return step;
    }
    return null;
  }
}

class IziCheckpoint extends StatelessWidget {
  const IziCheckpoint(
      {super.key,
      required this.step,
      this.serverGraded = false,
      required this.energy});
  final bool serverGraded;
  final QuizCheckpoint step;
  final int energy;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
        backgroundColor: palette.canvas,
        body: SafeArea(
            child: TweenAnimationBuilder<double>(
                tween: Tween(begin: reduced ? 1.0 : 0.0, end: 1.0),
                duration: reduced
                    ? Duration.zero
                    : const Duration(milliseconds: 1250),
                builder: (context, t, _) {
                  final pop = const Interval(.04, .6, curve: Curves.easeOutBack)
                      .transform(t);
                  final bounce =
                      math.sin(math.pi * const Interval(.25, .78).transform(t));
                  return Column(children: [
                    Expanded(
                        child: Center(
                            child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Transform.translate(
                                          offset: Offset(
                                              0, 24 * (1 - pop) - 12 * bounce),
                                          child: Transform.scale(
                                              scale: pop,
                                              child: CustomPaint(
                                                  foregroundPainter: _Sparks(
                                                      const Interval(.24, .9)
                                                          .transform(t)),
                                                  child: HazirolMascot(
                                                      size: 220,
                                                      mood: step.mood,
                                                      showShadowPad: false)))),
                                      const SizedBox(height: 24),
                                      Transform.scale(
                                          scale: const Interval(.29, .68,
                                                  curve: Curves.easeOutBack)
                                              .transform(t),
                                          child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 18),
                                              child: Text(
                                                  serverGraded
                                                      ? '${step.count} sual'
                                                      : '${step.count} düzgün cavab!',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .headlineSmall
                                                      ?.copyWith(
                                                          fontWeight: FontWeight
                                                              .w900)))),
                                      if (energy > 0)
                                        Opacity(
                                            opacity: const Interval(.48, .73)
                                                .transform(t),
                                            child: Text('+$energy enerji',
                                                style: TextStyle(
                                                    color:
                                                        palette.successShadow,
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: AppFontSize.lg))),
                                    ])))),
                    Padding(
                        padding: const EdgeInsets.all(20),
                        child: RevealAction(
                            progress: t,
                            child: TactileButton(
                                label: 'Növbəti',
                                variant: TactileButtonVariant.success,
                                onPressed: () {
                                  if (ModalRoute.isCurrentOf(context) == true) {
                                    Navigator.pop(context);
                                  }
                                }))),
                  ]);
                })));
  }
}

class _Sparks extends CustomPainter {
  const _Sparks(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final paint = Paint();
    for (int i = 0; i < 8; i++) {
      final r = (5 + i % 3 * 2) * math.sin(math.pi * t);
      canvas.save();
      canvas.translate(
          size.width * (.16 + .22 * (i % 4)),
          (i < 4 ? 0 : size.height) +
              (i < 4 ? -1 : 1) *
                  (10 + 55 * Curves.easeOut.transform(t) * (1 - i % 3 * .2)));
      canvas.rotate(t * 2 + i);
      paint.color =
          [AppColors.primary, AppColors.premium, AppColors.info][i % 3];
      canvas.drawPath(
          Path()
            ..moveTo(0, -r)
            ..lineTo(r * .28, -r * .28)
            ..lineTo(r, 0)
            ..lineTo(r * .28, r * .28)
            ..lineTo(0, r)
            ..lineTo(-r * .28, r * .28)
            ..lineTo(-r, 0)
            ..lineTo(-r * .28, -r * .28)
            ..close(),
          paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Sparks oldDelegate) => oldDelegate.t != t;
}
