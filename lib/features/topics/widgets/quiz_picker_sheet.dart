import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/widgets/star_rating_row.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/data/models/topic.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

Future<QuizSummary?> showQuizPickerSheet({
  required BuildContext context,
  required Topic topic,
  required SubjectAccent accent,
}) {
  return showModalBottomSheet<QuizSummary>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _QuizPickerSheet(
      topic: topic,
      accent: accent,
    ),
  );
}

class _QuizPickerSheet extends StatefulWidget {
  const _QuizPickerSheet({
    required this.topic,
    required this.accent,
  });

  final Topic topic;
  final SubjectAccent accent;

  @override
  State<_QuizPickerSheet> createState() => _QuizPickerSheetState();
}

class _QuizPickerSheetState extends State<_QuizPickerSheet> {
  late int _selectedIndex = () {
    final idx = widget.topic.quizzes.indexWhere((q) => q.isAccessible);
    return idx >= 0 ? idx : 0;
  }();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final quizzes = widget.topic.quizzes;
    final selectedQuiz = quizzes.isEmpty ? null : quizzes[_selectedIndex];
    final canStart = selectedQuiz != null && selectedQuiz.isAccessible;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: palette.borderStrong,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: widget.accent.tint(palette.brightness),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text(
              'Mövzu ${widget.topic.ordinal}',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: widget.accent.primary,
                    fontSize: 12,
                  ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.topic.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              if (canStart)
                RewardAnimation(
                  widget.topic.isCompleted
                      ? RewardMotion.topicMastered
                      : RewardMotion.lessonStart,
                  size: 50,
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            widget.topic.subtitle,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: palette.muted),
          ),
          const SizedBox(height: AppSpacing.lg),
          for (var i = 0; i < quizzes.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            _QuizOptionTile(
              quiz: quizzes[i],
              accent: widget.accent,
              selected: i == _selectedIndex,
              onTap: () => setState(() => _selectedIndex = i),
            ),
          ],
          if (!canStart &&
              selectedQuiz?.denyReason != null &&
              selectedQuiz!.denyReason!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              selectedQuiz.denyReason!,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: palette.error),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          TactileButton(
            label: !canStart && selectedQuiz != null
                ? 'Hazırkı plana daxil deyil'
                : (selectedQuiz?.isAttempted == true
                    ? 'Yenidən başla'
                    : 'Testə başla'),
            icon: !canStart && selectedQuiz != null
                ? null
                : PhosphorIconsFill.play,
            svgAsset: !canStart && selectedQuiz != null
                ? AppIconAssets.nodeLock
                : null,
            backgroundColor: widget.accent.primary,
            shadowColor: widget.accent.shadow,
            onPressed: !canStart
                ? null
                : () => Navigator.of(context).pop(selectedQuiz),
          ),
        ],
      ),
    );
  }
}

class _QuizOptionTile extends StatelessWidget {
  const _QuizOptionTile({
    required this.quiz,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final QuizSummary quiz;
  final SubjectAccent accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.all(AppSpacing.md + 2),
        decoration: BoxDecoration(
          color: selected ? accent.tint(palette.brightness) : palette.canvas,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected ? accent.primary : palette.borderStrong,
            width: selected ? 2 : 1.5,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    quiz.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${quiz.questionCount} sual • ~${quiz.estimatedMinutes} dəq',
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: palette.muted),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                StarRatingRow(earned: quiz.earnedStars, size: 16),
                if (!quiz.isAccessible) ...[
                  const SizedBox(height: 4),
                  const AppSvgIcon(AppIconAssets.nodeLock, size: 14),
                ] else if (quiz.bestScorePercent != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${quiz.bestScorePercent}%',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: accent.primary,
                          fontSize: 12,
                        ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
