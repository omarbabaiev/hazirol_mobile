import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

/// XP, league, streak and rating in one card under the home greeting.
class HomeStatsPanel extends GetView<HomeController> {
  const HomeStatsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      controller.progressRx.value;
      final place = controller.leaderboardPosition.value;
      return SoftCard(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.sm,
          horizontal: AppSpacing.xs,
        ),
        radius: AppSpacing.radiusLg,
        child: Row(
          children: [
            _StatCell(
              icon: AppIcons.flash,
              iconColor: AppColors.secondaryDark,
              value: _formatXp(controller.energyPoints),
              label: 'XP',
              isDark: isDark,
              onTap: controller.onXpTap,
            ),
            _divider(isDark),
            _StatCell(
              icon: AppIcons.medal,
              iconColor: AppColors.primaryLight,
              value: controller.rankLabel,
              label: 'profile_indicator_league'.tr,
              isDark: isDark,
              onTap: controller.onLeagueTap,
            ),
            _divider(isDark),
            _StatCell(
              icon: AppIcons.streak,
              iconColor: AppColors.secondary,
              value: '${controller.streakDays}',
              label: 'profile_indicator_streak'.tr,
              isDark: isDark,
              onTap: controller.onStreakTap,
              highlight: controller.streakDays > 0,
            ),
            _divider(isDark),
            _StatCell(
              icon: AppIcons.starFilled,
              iconColor: AppColors.secondary,
              value: place == null ? '—' : '#$place',
              label: 'profile_indicator_rating'.tr,
              isDark: isDark,
              onTap: controller.onRatingTap,
            ),
          ],
        ),
      );
    });
  }

  Widget _divider(bool isDark) {
    return Container(
      width: 1,
      height: 28,
      color: AppColors.border(isDark),
    );
  }
}

String _formatXp(int xp) {
  final raw = xp.clamp(0, 999999).toString();
  final buffer = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    if (i > 0 && (raw.length - i) % 3 == 0) buffer.write('\u2009');
    buffer.write(raw[i]);
  }
  return buffer.toString();
}

class _StatCell extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;
  final bool isDark;
  final VoidCallback onTap;
  final bool highlight;

  const _StatCell({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    required this.isDark,
    required this.onTap,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Expanded(
      child: ScalePress(
        onTap: () {
          HapticHelper.selection();
          onTap();
        },
        child: Column(
          children: [
            SizedBox(
              height: 22,
              child: Center(
                child: Container(
                  padding: EdgeInsets.all(highlight ? 3 : 0),
                  decoration: highlight
                      ? BoxDecoration(
                          color:
                              iconColor.withValues(alpha: isDark ? 0.22 : 0.14),
                          shape: BoxShape.circle,
                        )
                      : null,
                  child: Icon(icon, size: 16, color: iconColor),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                height: 1.1,
                color: isDark ? AppColors.darkText : AppColors.lightText,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
                color: AppColors.textSecondary(isDark),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
