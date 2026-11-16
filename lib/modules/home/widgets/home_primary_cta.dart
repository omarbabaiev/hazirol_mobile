import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

class HomePrimaryCta extends StatelessWidget {
  const HomePrimaryCta({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<HomeController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final fill = Color.lerp(
      AppColors.surface(isDark),
      AppColors.primary,
      isDark ? 0.12 : 0.06,
    )!;

    return Obx(() {
      controller.progressRx.value;
      final progress = controller.primaryCtaProgress.clamp(0.0, 1.0);
      final nextLabel = controller.primaryCtaNextLabel;

      return ScalePress(
        onTap: () {
          HapticHelper.medium();
          controller.onPrimaryCta();
        },
        child: SoftCard(
          color: fill,
          radius: AppSpacing.radiusXl,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            14,
            AppSpacing.sm + AppSpacing.xs,
            14,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      controller.primaryCtaTitle,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(
                        alpha: isDark ? 0.22 : 0.12,
                      ),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      AppIcons.play,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                controller.primaryCtaSubtitle,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary(isDark),
                ),
              ),
              const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  backgroundColor: AppColors.primary.withValues(
                    alpha: isDark ? 0.18 : 0.12,
                  ),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.primary,
                  ),
                ),
              ),
              if (nextLabel != null) ...[
                const SizedBox(height: AppSpacing.sm + 2),
                Text(
                  nextLabel,
                  style: textTheme.labelLarge?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }
}
