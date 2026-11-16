import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

class HomeAlertsStrip extends GetView<HomeController> {
  const HomeAlertsStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      controller.progressRx.value;
      final alerts = controller.homeAlerts;
      if (alerts.isEmpty) return const SizedBox.shrink();

      final alert = alerts.first;
      final message = alert.messageParams.isEmpty
          ? alert.messageKey.tr
          : alert.messageKey.trParams(alert.messageParams);

      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: ScalePress(
          onTap: () {
            HapticHelper.light();
            controller.onAlertTap(alert);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  alert.accent.withValues(alpha: isDark ? 0.18 : 0.14),
                  alert.accent.withValues(alpha: isDark ? 0.08 : 0.06),
                ],
              ),
              borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
              border: Border.all(
                color: alert.accent.withValues(alpha: 0.28),
              ),
              boxShadow: [
                BoxShadow(
                  color: alert.accent.withValues(alpha: 0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: alert.accent.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color:
                          Colors.white.withValues(alpha: isDark ? 0.08 : 0.5),
                    ),
                  ),
                  child: Icon(alert.icon, size: 18, color: alert.accent),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    message,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                        ),
                  ),
                ),
                Icon(
                  AppIcons.forward,
                  size: 14,
                  color: AppColors.textSecondary(isDark),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
