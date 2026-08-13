import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/main/main_controller.dart';

/// Home shortcuts row + yearly plan promo.
class HomeActionGrid extends StatelessWidget {
  const HomeActionGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _ShortcutTile(
                icon: AppIcons.book,
                label: 'home_shortcut_subjects'.tr,
                onTap: () {
                  HapticHelper.light();
                  Get.find<MainController>().goToSubjects();
                },
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _ShortcutTile(
                icon: AppIcons.target,
                label: 'home_shortcut_mocks'.tr,
                onTap: () {
                  HapticHelper.light();
                  Get.toNamed(AppRoutes.mockExam);
                },
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _ShortcutTile(
                icon: AppIcons.cancel,
                label: 'home_shortcut_mistakes'.tr,
                iconColor: AppColors.error,
                iconBg: AppColors.error.withValues(alpha: 0.12),
                onTap: () {
                  HapticHelper.light();
                  Get.toNamed(AppRoutes.mistakes);
                },
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _ShortcutTile(
                icon: AppIcons.bookmark,
                label: 'home_shortcut_bookmarks'.tr,
                onTap: () {
                  HapticHelper.selection();
                  Get.toNamed(AppRoutes.saved);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        const _YearlyPlanBanner(),
      ],
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? iconBg;

  const _ShortcutTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
    this.iconBg,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = iconColor ?? AppColors.primary;

    return ScalePress(
      onTap: onTap,
      child: SoftCard(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
        radius: AppSpacing.radiusLg,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg ??
                    AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 22, color: accent),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                    letterSpacing: -0.1,
                    fontSize: 11,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _YearlyPlanBanner extends StatelessWidget {
  const _YearlyPlanBanner();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fill = Color.lerp(
      AppColors.surface(isDark),
      AppColors.primary,
      isDark ? 0.14 : 0.08,
    )!;

    return ScalePress(
      onTap: () {
        HapticHelper.selection();
        Get.toNamed(AppRoutes.store);
      },
      child: SoftCard(
        padding: const EdgeInsets.fromLTRB(14, 16, 12, 16),
        radius: AppSpacing.radiusXl,
        color: fill,
        child: Row(
          children: [
            SizedBox(
              width: 56,
              height: 56,
              child: Image.asset(
                'assets/images/rocket.png',
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'home_yearly_promo_title'.tr,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      height: 1.25,
                    ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(99),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.28),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Text(
                'home_yearly_promo_cta'.tr,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
