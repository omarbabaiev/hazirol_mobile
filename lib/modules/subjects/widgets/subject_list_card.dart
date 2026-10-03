import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_models.dart';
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
                _PlayButton(
                  accent: accent,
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
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: accent,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.play_arrow_rounded,
          color: Colors.white,
          size: 28,
        ),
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
