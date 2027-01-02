import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

class QuestionHeader extends StatelessWidget {
  const QuestionHeader({super.key, required this.topic, required this.prompt});

  final String topic;
  final String prompt;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 20;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const AppSvgIcon(AppIconAssets.quizTopic, size: 26),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                topic.trim().replaceAll('i', 'İ').toUpperCase(),
                semanticsLabel: topic,
                style: text.labelLarge?.copyWith(
                  color: AppColors.premium,
                  fontWeight: FontWeight.w600,
                  letterSpacing: .8,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Semantics(
          header: true,
          child: Text(
            prompt,
            style: text.headlineSmall?.copyWith(
              fontSize: largeText ? AppFontSize.lg : AppFontSize.xl,
              fontWeight: FontWeight.w600,
              letterSpacing: -.2,
            ),
          ),
        ),
      ],
    );
  }
}

class QuestionHintButton extends StatelessWidget {
  const QuestionHintButton(
      {super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 36),
        tapTargetSize: MaterialTapTargetSize.padded,
        padding:
            const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 6),
        backgroundColor: palette.primaryTint,
        foregroundColor: palette.primary,
        side: BorderSide(
            color: palette.primary.withValues(alpha: .35), width: 1.5),
        textStyle: Theme.of(context)
            .textTheme
            .labelLarge
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
      icon: const AppSvgIcon(AppIconAssets.hintBulb, size: 22),
      label: Text(label),
    );
  }
}

class QuestionHint extends StatelessWidget {
  const QuestionHint(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: palette.primaryTint,
          border: Border.all(
              color: palette.primary.withValues(alpha: .35), width: 1.5),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppSvgIcon(AppIconAssets.hintBulb),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(message,
                  style: Theme.of(context)
                      .textTheme
                      .bodyLarge
                      ?.copyWith(color: AppColors.primaryLight)),
            ),
          ],
        ),
      ),
    );
  }
}
