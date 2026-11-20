import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

/// Variant 1 Bento Twin Metrics: Side-by-side squared cards for:
/// - Left: Streak (Seriya) + League badge
/// - Right: Readiness score (Hazırlıq) + XP counter
class HomeBentoMetrics extends GetView<HomeController> {
  const HomeBentoMetrics({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      controller.progressRx.value;
      final summary = controller.readinessSummary;
      final prediction = controller.prediction;
      final hasPrediction = prediction?.hasEnoughData ?? false;
      final streakActive = controller.streakDays > 0;

      return Row(
        children: [
          // ─── 1. Streak & League (Left Bento) ──────────────────────────────
          Expanded(
            child: _BentoMetricTile(
              icon: AppIcons.streak,
              iconColor: AppColors.secondary,
              iconBg: AppColors.secondary.withValues(
                alpha: isDark ? 0.22 : 0.14,
              ),
              badgeIcon: AppIcons.medal,
              badgeLabel: controller.rankLabel,
              mainValue: '${controller.streakDays}',
              unitLabel: 'gün seriya',
              caption: streakActive
                  ? 'Aktiv seriya 🔥'
                  : 'profile_indicator_streak'.tr,
              highlightCaption: streakActive,
              isDark: isDark,
              onTap: () {
                HapticHelper.selection();
                controller.onStreakTap();
              },
            ),
          ),

          const SizedBox(width: AppSpacing.sm),

          // ─── 2. Readiness & XP (Right Bento) ──────────────────────────────
          Expanded(
            child: _BentoMetricTile(
              icon: AppIcons.chart,
              iconColor: AppColors.primary,
              iconBg: AppColors.primary.withValues(
                alpha: isDark ? 0.22 : 0.14,
              ),
              badgeIcon: AppIcons.flash,
              badgeLabel: '${_formatXp(controller.energyPoints)} XP',
              mainValue: hasPrediction ? '${summary.percent}%' : '—',
              unitLabel: 'hazırlıq balı',
              caption: hasPrediction
                  ? summary.levelKey.tr
                  : 'home_readiness_cta'.tr,
              highlightCaption: false,
              isDark: isDark,
              onTap: () {
                HapticHelper.medium();
                controller.onCheckReadiness();
              },
            ),
          ),
        ],
      );
    });
  }
}

class _BentoMetricTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final IconData badgeIcon;
  final String badgeLabel;
  final String mainValue;
  final String unitLabel;
  final String caption;
  final bool highlightCaption;
  final bool isDark;
  final VoidCallback onTap;

  const _BentoMetricTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.badgeIcon,
    required this.badgeLabel,
    required this.mainValue,
    required this.unitLabel,
    required this.caption,
    required this.highlightCaption,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ScalePress(
      onTap: onTap,
      child: SoftCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        radius: AppSpacing.radiusLg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top icon & badge row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: iconBg,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 16, color: iconColor),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkInput : AppColors.lightInput,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        badgeIcon,
                        size: 11,
                        color: AppColors.textSecondary(isDark),
                      ),
                      const SizedBox(width: 3),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 68),
                        child: Text(
                          badgeLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary(isDark),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.sm + 2),

            // Metric number + unit
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  mainValue,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        height: 1.0,
                      ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    unitLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary(isDark),
                          letterSpacing: -0.1,
                        ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 4),

            // Bottom caption / call to action
            Text(
              caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.1,
                    color: highlightCaption
                        ? AppColors.secondaryDark
                        : AppColors.primary,
                  ),
            ),
          ],
        ),
      ),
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
