import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/level_avatar.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/services/prep_profile_service.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';

/// Pinned SliverAppBar: greeting + plan badge stay fixed while content scrolls.
class HomeSliverAppBar extends StatelessWidget {
  const HomeSliverAppBar({super.key});

  static const _toolbarHeight = 80.0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final controller = Get.find<HomeController>();
    final barColor =
        (isDark ? AppColors.darkBackground : AppColors.lightBackground)
            .withValues(alpha: isDark ? 0.92 : 0.94);

    return SliverAppBar(
      pinned: true,
      floating: false,
      snap: false,
      stretch: false,
      primary: true,
      toolbarHeight: _toolbarHeight,
      collapsedHeight: _toolbarHeight,
      backgroundColor: barColor,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: 0,
      centerTitle: false,
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: const SizedBox.expand(),
        ),
      ),
      title: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
        ),
        child: _GreetingRow(controller: controller, isDark: isDark),
      ),
    );
  }
}

class _GreetingRow extends StatelessWidget {
  final HomeController controller;
  final bool isDark;

  const _GreetingRow({
    required this.controller,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Obx(() {
          controller.progressRx.value;
          final xp = controller.energyPoints;
          return ScalePress(
            onTap: () {
              HapticHelper.light();
              controller.onProfileTap();
            },
            child: LevelAvatar(
              initial: controller.userInitial,
              xp: xp,
            ),
          );
        }),
        const SizedBox(width: 12),
        Expanded(
          child: Obx(() {
            controller.progressRx.value;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'home_greeting'.trParams({'name': controller.userName}),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                    letterSpacing: -0.35,
                    height: 1.15,
                    color: isDark ? AppColors.darkText : AppColors.lightText,
                  ),
                ),
                const SizedBox(height: 2),
                Obx(() {
                  Get.find<PrepProfileService>().profile.value;
                  controller.progressRx.value;
                  return Text(
                    controller.greetingSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                      letterSpacing: -0.1,
                      height: 1.1,
                      color: AppColors.textSecondary(isDark),
                    ),
                  );
                }),
              ],
            );
          }),
        ),
        const SizedBox(width: 10),
        Obx(() {
          final sub = Get.find<SubscriptionService>();
          sub.state.value;
          return _PlanPill(
            planKey: sub.planBadgeLabelKey,
            isDark: isDark,
            onTap: () {
              HapticHelper.selection();
              if (sub.plan == SubscriptionPlan.free) {
                Get.toNamed(AppRoutes.store);
              } else {
                Get.toNamed(AppRoutes.subscription);
              }
            },
          );
        }),
      ],
    );
  }
}

class _PlanPill extends StatelessWidget {
  final String planKey;
  final bool isDark;
  final VoidCallback onTap;

  const _PlanPill({
    required this.planKey,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ScalePress(
      onTap: onTap,
      child: Container(
        height: 34,
        padding: const EdgeInsets.fromLTRB(12, 0, 10, 0),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.darkSurface.withValues(alpha: 0.85)
              : Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              planKey.tr,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                letterSpacing: -0.2,
                color: isDark ? AppColors.darkText : AppColors.lightText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
