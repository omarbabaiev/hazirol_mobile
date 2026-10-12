import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/data/models/content_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/saved/widgets/save_toggle_button.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_models.dart';
import 'package:hazirol_mobile/modules/subjects/widgets/subjects_stars_row.dart';
import 'package:hazirol_mobile/modules/subjects/widgets/tile_center_lock.dart';

class QuizExpandTile extends StatelessWidget {
  const QuizExpandTile({
    super.key,
    required this.quiz,
    required this.accent,
    required this.onStart,
  });

  final SubjectsQuizItem quiz;
  final Color accent;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final locked = quiz.isLocked || quiz.comingSoon;

    const quizColor = AppColors.secondary;
    final effectiveAccent = locked
        ? Color.lerp(
            quizColor,
            isDark ? Colors.grey : Colors.grey.shade600,
            0.55,
          )!
        : quizColor;

    final cardBg = locked
        ? AppColors.surface(isDark)
        : AppColors.accentFill(quizColor, isDark);
    final chipBg = locked
        ? (isDark ? AppColors.darkInput : AppColors.lightInput)
        : AppColors.accentChip(quizColor, isDark);
    final titleColor = locked
        ? AppColors.textSecondary(isDark)
        : (isDark ? AppColors.darkText : AppColors.lightText);
    final mutedColor = AppColors.textSecondary(isDark);

    return PremiumCard(
      onTap: onStart,
      color: cardBg,
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: locked ? 0.42 : 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${quiz.index}',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: effectiveAccent,
                        height: 1,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const Spacer(),
                    if (!locked) ...[
                      SaveToggleButton(
                        type: SavedTypes.topicQuiz,
                        targetId: quiz.id,
                        size: 20,
                        compact: true,
                        color: mutedColor,
                      ),
                      const SizedBox(width: 4),
                      _PlayButton(
                        accent: effectiveAccent,
                        onTap: onStart,
                      ),
                    ] else
                      const SizedBox(width: 40, height: 40),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  quiz.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                    height: 1.15,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _ActionChip(
                        background: chipBg,
                        icon: AppIcons.quiz,
                        label: '${quiz.answeredCount}/${quiz.questionCount}',
                        foreground: mutedColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: chipBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: SubjectsStarsRow(
                            filled: quiz.bestStars,
                            size: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (locked) const TileCenterLock(),
        ],
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({
    required this.accent,
    required this.onTap,
  });

  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ScalePress(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: accent,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.play_arrow_rounded,
          color: Colors.white,
          size: 24,
        ),
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.background,
    required this.icon,
    required this.label,
    required this.foreground,
  });

  final Color background;
  final IconData icon;
  final String label;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
