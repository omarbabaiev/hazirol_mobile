import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/xp_level.dart';
import 'package:hazirol_mobile/core/widgets/remote_avatar.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/services/avatar_service.dart';
import 'package:hazirol_mobile/services/notifications_service.dart';
import 'package:hazirol_mobile/core/widgets/app_bottom_sheet.dart';
import 'package:hazirol_mobile/modules/tracks/track_switch_sheet.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';
import 'package:hazirol_mobile/services/track_service.dart';

/// Pinned SliverAppBar: avatar, XP and plan badge stay fixed while content scrolls.
class HomeSliverAppBar extends StatelessWidget {
  const HomeSliverAppBar({super.key});

  static const toolbarHeight = 80.0;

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
      toolbarHeight: toolbarHeight,
      collapsedHeight: toolbarHeight,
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
    return Row(
      children: [
        Obx(() {
          controller.progressRx.value;
          final xp = controller.energyPoints;
          final fileId = Get.isRegistered<AvatarService>()
              ? Get.find<AvatarService>().myPhotoFileId
              : null;
          return ScalePress(
            onTap: () {
              HapticHelper.light();
              controller.onProfileTap();
            },
            child: _HomeAvatar(
              fileId: fileId,
              initial: controller.userInitial,
              xp: xp,
            ),
          );
        }),
        const SizedBox(width: 12),
        Expanded(
          child: Obx(() {
            final trackName = Get.isRegistered<TrackService>()
                ? (Get.find<TrackService>().active?.name ?? '')
                : '';
            return GestureDetector(
              onTap: trackName.isEmpty
                  ? null
                  : () {
                      HapticHelper.selection();
                      showAppSheet<void>(
                        builder: (_) => const TrackSwitchSheet(),
                      );
                    },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    controller.userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      letterSpacing: -0.3,
                      height: 1.1,
                      color: isDark ? AppColors.darkText : AppColors.lightText,
                    ),
                  ),
                  if (trackName.isNotEmpty)
                    Text(
                      trackName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        color: AppColors.textSecondary(isDark),
                      ),
                    ),
                ],
              ),
            );
          }),
        ),
        const SizedBox(width: 8),
        Obx(() {
          final unread = Get.isRegistered<NotificationsService>() &&
              Get.find<NotificationsService>().hasUnread.value;
          return _NotifyButton(
            isDark: isDark,
            showBadge: unread,
            onTap: () {
              HapticHelper.selection();
              controller.onNotificationsTap();
            },
          );
        }),
        const SizedBox(width: 8),
        Obx(() {
          final sub = Get.find<SubscriptionService>();
          sub.access.value;
          sub.subscription.value;
          return _PlanPill(
            plan: sub.plan,
            planKey: sub.planBadgeLabelKey,
            isDark: isDark,
            onTap: () {
              HapticHelper.selection();
              if (sub.plan == SubscriptionPlan.full) {
                Get.toNamed(AppRoutes.vip);
              } else if (sub.plan == SubscriptionPlan.free) {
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

class _HomeAvatar extends StatelessWidget {
  final String? fileId;
  final String initial;
  final int xp;

  const _HomeAvatar({
    required this.fileId,
    required this.initial,
    required this.xp,
  });

  static const _size = 60.0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tier = XpLevel.tierFor(xp);
    final level = '${XpLevel.levelFor(xp)}';
    return SizedBox(
      width: _size,
      height: _size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          RemoteAvatar(
            fileId: fileId,
            initial: initial,
            xp: xp,
            size: _size,
            showProgressRing: true,
            showLevelBadge: false,
          ),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              height: 18,
              constraints: const BoxConstraints(minWidth: 18),
              padding: EdgeInsets.symmetric(horizontal: level.length > 1 ? 4 : 0),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: tier.badgeColor,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(
                  color: isDark ? AppColors.darkBackground : Colors.white,
                  width: 1.5,
                ),
              ),
              child: Text(
                level,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  height: 1,
                  color: tier.badgeTextColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotifyButton extends StatelessWidget {
  final bool isDark;
  final bool showBadge;
  final VoidCallback onTap;

  const _NotifyButton({
    required this.isDark,
    required this.showBadge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ScalePress(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.darkSurface.withValues(alpha: 0.85)
              : Colors.white.withValues(alpha: 0.92),
          shape: BoxShape.circle,
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : AppColors.primary.withValues(alpha: 0.2),
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              AppIcons.notification,
              size: 18,
              color: isDark ? AppColors.darkText : AppColors.lightText,
            ),
            if (showBadge)
              Positioned(
                top: 7,
                right: 8,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark ? AppColors.darkSurface : Colors.white,
                      width: 1.2,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PlanPill extends StatelessWidget {
  final SubscriptionPlan plan;
  final String planKey;
  final bool isDark;
  final VoidCallback onTap;

  const _PlanPill({
    required this.plan,
    required this.planKey,
    required this.isDark,
    required this.onTap,
  });

  bool get _isVip => plan == SubscriptionPlan.full;

  @override
  Widget build(BuildContext context) {
    final accent = _isVip ? const Color(0xFF3BADE0) : AppColors.primary;
    return ScalePress(
      onTap: onTap,
      child: Container(
        height: 34,
        width: _isVip ? 34 : null,
        padding: _isVip ? EdgeInsets.zero : const EdgeInsets.fromLTRB(12, 0, 10, 0),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.darkSurface.withValues(alpha: 0.85)
              : Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: accent.withValues(alpha: _isVip ? 0.55 : 0.35),
          ),
        ),
        child: _isVip
            ? Icon(AppIcons.diamond, size: 16, color: accent)
            : Text(
                planKey.tr,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  letterSpacing: -0.2,
                  color: isDark ? AppColors.darkText : AppColors.lightText,
                ),
              ),
      ),
    );
  }
}
