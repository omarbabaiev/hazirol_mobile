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

/// Home shortcuts (2×2).
class HomeActionGrid extends StatelessWidget {
  const HomeActionGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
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
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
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
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
        ),
        radius: AppSpacing.radiusLg,
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconBg ??
                    AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.12),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 22, color: accent),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                      letterSpacing: -0.1,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
