import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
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
      return PremiumCard(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        child: Row(
          children: [
            _StatCell(
              icon: AppIcons.flash,
              iconColor: const Color(0xFFE09428),
              value: _formatXp(controller.energyPoints),
              label: 'XP',
              isDark: isDark,
              onTap: controller.onXpTap,
            ),
            _divider(isDark),
            _StatCell(
              icon: AppIcons.medal,
              iconColor: const Color(0xFF3BADE0),
              value: controller.rankLabel,
              label: 'profile_indicator_league'.tr,
              isDark: isDark,
              onTap: controller.onLeagueTap,
            ),
            _divider(isDark),
            _StatCell(
              icon: AppIcons.streak,
              iconColor: const Color(0xFFFF8A3D),
              value: '${controller.streakDays}',
              label: 'profile_indicator_streak'.tr,
              isDark: isDark,
              onTap: controller.onStreakTap,
            ),
            _divider(isDark),
            _StatCell(
              icon: AppIcons.starFilled,
              iconColor: const Color(0xFFF0AD4E),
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
      height: 36,
      color: isDark
          ? Colors.white.withValues(alpha: 0.08)
          : AppColors.lightBorder,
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

  const _StatCell({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: ScalePress(
        onTap: () {
          HapticHelper.selection();
          onTap();
        },
        child: Column(
          children: [
            Icon(icon, size: 18, color: iconColor),
            const SizedBox(height: 6),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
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
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 10,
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
