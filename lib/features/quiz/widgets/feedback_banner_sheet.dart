import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/features/quiz/widgets/quiz_motion.dart';

/// Slide-up feedback panel revealed immediately after checking an answer.
class FeedbackBannerSheet extends StatelessWidget {
  const FeedbackBannerSheet({
    super.key,
    required this.isCorrect,
    required this.correctOptionId,
    required this.explanation,
    required this.isLastQuestion,
    required this.isSubmitting,
    required this.onContinue,
    this.run = 0,
    this.continueLabel,
    this.finishKey,
  });

  final Key? finishKey;
  final int run;
  final bool isCorrect;
  final String correctOptionId;
  final String explanation;
  final bool isLastQuestion;
  final bool isSubmitting;
  final VoidCallback onContinue;
  final String? continueLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bgColor = isCorrect ? palette.successTint : palette.errorTint;
    final accentColor = isCorrect ? palette.success : palette.error;
    final combo = isCorrect && (run == 5 || run == 10);
    final title = combo
        ? 'Ardıcıl $run düzgün cavab!'
        : isCorrect
            ? 'Düz tapdın!'
            : 'Düzgün cavab $correctOptionId variantıdır.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
        border: Border(
          top: BorderSide(color: accentColor, width: 2.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.50),
            child: SingleChildScrollView(
                child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 450),
                      builder: (_, t, child) {
                        final pulse = math.sin(t * math.pi);
                        return Transform.translate(
                          offset: Offset(
                              isCorrect
                                  ? 0
                                  : 5 * pulse * math.sin(t * math.pi * 6),
                              0),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: isCorrect
                                    ? [
                                        BoxShadow(
                                            color: accentColor.withValues(
                                                alpha: .5 * pulse),
                                            blurRadius: 16,
                                            spreadRadius: 5 * pulse)
                                      ]
                                    : null),
                            child: child,
                          ),
                        );
                      },
                      child: RewardAnimation(
                          combo
                              ? (run == 5
                                  ? RewardMotion.comboFive
                                  : RewardMotion.comboTen)
                              : isCorrect
                                  ? RewardMotion.correct
                                  : RewardMotion.encourage,
                          size: 38),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        title,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: accentColor,
                                  fontWeight: FontWeight.w800,
                                ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  explanation,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: palette.ink,
                        fontWeight: FontWeight.w500,
                      ),
                ),
                const SizedBox(height: AppSpacing.lg),
                FinishButton(
                  key: finishKey,
                  active: finishKey != null && !isSubmitting,
                  child: TactileButton(
                    label: continueLabel ??
                        (isLastQuestion ? 'Nəticəyə bax' : 'Davam et'),
                    variant: isCorrect
                        ? TactileButtonVariant.success
                        : TactileButtonVariant.error,
                    onPressed: isSubmitting ? null : onContinue,
                  ),
                ),
              ],
            ))),
      ),
    );
  }
}
