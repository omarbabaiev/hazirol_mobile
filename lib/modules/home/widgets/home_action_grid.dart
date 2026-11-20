import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/data/models/content_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/main/main_controller.dart';
import 'package:hazirol_mobile/services/mistakes_service.dart';
import 'package:hazirol_mobile/services/saved_service.dart';

/// Home shortcuts (2×2) with reactive status badges.
class HomeActionGrid extends StatelessWidget {
  const HomeActionGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final mistakesService = Get.isRegistered<MistakesService>()
          ? Get.find<MistakesService>()
          : null;
      final savedService = Get.isRegistered<SavedService>()
          ? Get.find<SavedService>()
          : null;

      final openMistakes = mistakesService?.openCount ?? 0;
      final savedQuestions =
          savedService?.savedIds[SavedTypes.question]?.length ?? 0;

      final mistakesBadge = openMistakes > 0 ? '$openMistakes səhv' : null;
      final savedBadge = savedQuestions > 0 ? '$savedQuestions sual' : null;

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
                  badgeText: 'DİM',
                  badgeColor: AppColors.primary,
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
                  badgeText: mistakesBadge,
                  badgeColor: AppColors.error,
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
                  badgeText: savedBadge,
                  badgeColor: AppColors.secondaryDark,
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
    });
  }
}

class _ShortcutTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? iconBg;
  final String? badgeText;
  final Color? badgeColor;

  const _ShortcutTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
    this.iconBg,
    this.badgeText,
    this.badgeColor,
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                          letterSpacing: -0.1,
                        ),
                  ),
                  if (badgeText != null && badgeText!.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: (badgeColor ?? accent).withValues(
                          alpha: isDark ? 0.24 : 0.12,
                        ),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                      ),
                      child: Text(
                        badgeText!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: badgeColor ?? accent,
                          letterSpacing: -0.1,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
