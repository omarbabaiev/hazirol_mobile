import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/features/quiz/quiz_controller.dart';
import 'package:hazirol_mobile/features/quiz/widgets/answer_streak_overlay.dart';

enum IziReaction {
  first(MascotMood.wink, 'Əla başladın!'),
  focus(MascotMood.thinking, 'Bir anlıq dayan. Sualda hansı söz əsasdır?'),
  support(MascotMood.hint, 'Əvvəlcə uyğun gəlməyən variantları çıxar.'),
  recovery(MascotMood.comeback, 'Afərin, çətin hissəni keçdin!'),
  corrected(MascotMood.highFive, 'Bu dəfə düz tapdın!'),
  revisited(MascotMood.proud, 'Keçdiyin sualı həll etdin!');

  const IziReaction(this.mood, this.message);
  final MascotMood mood;
  final String message;

  static IziReaction? forAnswer(QuizController quiz) {
    if (!quiz.isChecked || quiz.skipped || quiz.remainingSeconds != null) {
      return null;
    }
    if (!quiz.isCurrentCorrect) {
      return switch (quiz.wrongRun) {
        3 => focus,
        6 => support,
        _ => null,
      };
    }
    if (AnswerStreakOverlay.isMilestone(quiz.currentRun)) return null;
    if (quiz.isInRetryPhase) return quiz.retryingBlank ? revisited : corrected;
    if (quiz.recovered) return recovery;
    return quiz.currentIndex == 0 ? first : null;
  }
}

class IziAnswerNote extends StatelessWidget {
  const IziAnswerNote(this.reaction, {super.key});
  final IziReaction reaction;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(children: [
        HazirolMascot(
          key: ValueKey(reaction),
          mood: reaction.mood,
          size: 58,
          decorative: true,
          showShadowPad: false,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.canvas.withValues(alpha: .8),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(5),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Text(reaction.message,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600, color: palette.ink)),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Short alternating jumps with a pause on each landing.
class IziVictoryDance extends StatelessWidget {
  const IziVictoryDance({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 1640),
      tween: Tween(begin: 0, end: 1),
      child: child,
      builder: (_, t, mascot) {
        final beat = t * 4;
        final phase = beat % 1;
        final side = beat.floor().isEven ? -1.0 : 1.0;
        final jump = ((phase - .1) / .76).clamp(0.0, 1.0);
        final lift = 4 * jump * (1 - jump);
        final landing =
            phase > .86 ? math.sin((phase - .86) / .14 * math.pi) : 0.0;
        return Transform.translate(
          offset: Offset(side * 8 * lift, -11 * lift),
          child: Transform.rotate(
            angle: side * .17 * lift,
            child: Transform.scale(
              alignment: Alignment.bottomCenter,
              scaleY: 1 - .07 * landing,
              scaleX: 1 + .04 * landing,
              child: mascot,
            ),
          ),
        );
      },
    );
  }
}
