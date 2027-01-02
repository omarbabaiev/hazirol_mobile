import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/network_image_view.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';

class ReviewQuestionCard extends StatelessWidget {
  const ReviewQuestionCard({
    super.key,
    required this.number,
    required this.answered,
    required this.accent,
  });

  final int number;
  final AnsweredQuestion answered;
  final SubjectAccent accent;

  String _optionText(String optionId) {
    if (optionId.isEmpty) return 'Cavablandırılmayıb';
    for (final opt in answered.question.options) {
      if (opt.id == optionId) return '${opt.id}) ${opt.text}';
    }
    return optionId;
  }

  String? _optionImageUrl(String optionId) {
    if (optionId.isEmpty) return null;
    for (final opt in answered.question.options) {
      if (opt.id == optionId) return opt.imageUrl;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isCorrect = answered.isCorrect;
    final isBlank = answered.isBlank;
    final isDark = palette.brightness == Brightness.dark;
    final statusColor = isCorrect
        ? (isDark ? palette.success : const Color(0xFF2F7A00))
        : (isBlank
            ? (isDark ? palette.warning : const Color(0xFF9C4900))
            : (isDark ? palette.error : const Color(0xFFC62828)));
    final statusTint = isCorrect
        ? palette.successTint
        : (isBlank ? palette.warningTint : palette.errorTint);
    final selectedImage = _optionImageUrl(answered.selectedOptionId);
    final correctImage = _optionImageUrl(answered.question.correctOptionId);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: palette.border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: accent.tint(palette.brightness),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  'Sual $number',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontSize: AppFontSize.xs,
                        color: accent.inkFor(palette.brightness),
                      ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusTint,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppSvgIcon(
                      isCorrect
                          ? AppIconAssets.statusCorrect
                          : (isBlank
                              ? AppIconAssets.statusBlank
                              : AppIconAssets.statusWrong),
                      size: 16,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isCorrect ? 'Düzgün' : (isBlank ? 'Boş' : 'Yanlış'),
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontSize: AppFontSize.xs,
                            color: statusColor,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            answered.question.prompt,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (answered.question.imageUrl != null &&
              answered.question.imageUrl!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            NetworkImageView(
              url: answered.question.imageUrl,
              maxHeight: 160,
              semanticLabel: 'Sual $number şəkli',
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          _AnswerBadge(
            prefix: 'Sənin cavabın:',
            text: _optionText(answered.selectedOptionId),
            imageUrl: selectedImage,
            color: statusColor,
            tint: statusTint,
          ),
          if (!isCorrect) ...[
            const SizedBox(height: AppSpacing.sm),
            _AnswerBadge(
              prefix: 'Düzgün cavab:',
              text: _optionText(answered.question.correctOptionId),
              imageUrl: correctImage,
              color: isDark ? palette.success : const Color(0xFF2F7A00),
              tint: palette.successTint,
            ),
          ],
          if (answered.question.explanation.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: palette.canvas,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: palette.border, width: 1),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSvgIcon(
                    AppIconAssets.hintBulb,
                    size: 18,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      answered.question.explanation,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: palette.ink,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AnswerBadge extends StatelessWidget {
  const _AnswerBadge({
    required this.prefix,
    required this.text,
    required this.color,
    required this.tint,
    this.imageUrl,
  });

  final String prefix;
  final String text;
  final Color color;
  final Color tint;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            textScaler: MediaQuery.textScalerOf(context),
            text: TextSpan(
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.palette.ink,
                  ),
              children: [
                TextSpan(
                  text: '$prefix ',
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    color: color,
                  ),
                ),
                TextSpan(
                  text: text,
                  style: const TextStyle(fontWeight: FontWeight.w400),
                ),
              ],
            ),
          ),
          if (imageUrl != null && imageUrl!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            NetworkImageView(
              url: imageUrl,
              maxHeight: 84,
              borderRadius: AppRadius.sm,
              semanticLabel: '$prefix şəkil',
            ),
          ],
        ],
      ),
    );
  }
}
