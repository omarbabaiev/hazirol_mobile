import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_models.dart';
import 'package:hazirol_mobile/modules/subjects/widgets/subjects_progress_play_button.dart';
import 'package:hazirol_mobile/modules/subjects/widgets/subjects_stars_row.dart';

class SubjectListCard extends StatelessWidget {
  const SubjectListCard({
    super.key,
    required this.subject,
    required this.onTap,
    this.onNextTap,
  });

  final SubjectsSubjectItem subject;
  final VoidCallback onTap;
  final VoidCallback? onNextTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final accent = subject.accentColor;

    final cardBg = AppColors.accentFill(accent, isDark);
    final chipBg = Color.lerp(cardBg, accent, isDark ? 0.22 : 0.18)!;
    final titleColor = isDark ? AppColors.darkText : AppColors.lightText;
    final mutedColor = AppColors.textSecondary(isDark);

    final topicsDone = subject.totalTopicCount > 0 &&
        subject.completedTopicCount >= subject.totalTopicCount;
    final completed = topicsDone || subject.percent >= 100;

    return PremiumCard(
      onTap: onTap,
      color: cardBg,
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                subject.comingSoon ? AppIcons.lock : subject.icon,
                color: accent,
                size: 28,
              ),
              const Spacer(),
              if (!subject.comingSoon)
                SubjectsProgressPlayButton(
                  accent: accent,
                  progress: (subject.percent / 100).clamp(0.0, 1.0),
                  completed: completed,
                  onTap: onNextTap ?? onTap,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            subject.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: titleColor,
              height: 1.15,
              letterSpacing: -0.3,
            ),
          ),
          if (subject.comingSoon) ...[
            const SizedBox(height: 8),
            Text(
              subject.lockReason ?? 'feature_coming_soon'.tr,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodyMedium?.copyWith(
                color: mutedColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _ActionChip(
                    background: chipBg,
                    label: 'subjects_topics_chip'.trParams({
                      'done': '${subject.completedTopicCount}',
                      'total': '${subject.totalTopicCount}',
                    }),
                    foreground: mutedColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: chipBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: SubjectsStarsRow(
                        filled: subject.stars,
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.background,
    required this.label,
    required this.foreground,
  });

  final Color background;
  final String label;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }
}
