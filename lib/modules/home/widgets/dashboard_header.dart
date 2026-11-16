import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_bottom_sheet.dart';
import 'package:hazirol_mobile/core/widgets/plan_app_bar_button.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_rank_avatar.dart';
import 'package:hazirol_mobile/modules/tracks/track_switch_sheet.dart';
import 'package:hazirol_mobile/services/avatar_service.dart';
import 'package:hazirol_mobile/services/notifications_service.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';
import 'package:hazirol_mobile/services/track_service.dart';

/// Fixed home header — continuous wash with profile; no Material AppBar chrome.
class HomeAppBar extends StatelessWidget {
  const HomeAppBar({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final controller = Get.find<HomeController>();

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        MediaQuery.paddingOf(context).top + AppSpacing.lg,
        AppSpacing.screenHorizontal,
        AppSpacing.sm,
      ),
      child: _SoftAppear(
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

  String get _firstName {
    final parts = controller.userName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? 'İstifadəçi' : parts.first;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = AppColors.textSecondary(isDark);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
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
            child: LeaderboardRankAvatar(
              fileId: fileId,
              initial: controller.userInitial,
              xp: xp,
              rankLabel: controller.rankLabel,
              rankTier: controller.rankTier,
              rankDivision: controller.rankDivision,
              size: 56,
            ),
          );
        }),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Obx(() {
            final trackName = Get.isRegistered<TrackService>()
                ? (Get.find<TrackService>().active?.name ?? '')
                : '';
            final greeting = controller.timeGreetingKey.trParams({
              'name': _firstName,
            });

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  greeting,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    height: 1.15,
                    color: isDark ? AppColors.darkText : AppColors.lightText,
                  ),
                ),
                if (trackName.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs + 2),
                  _TrackChip(
                    label: trackName,
                    isDark: isDark,
                    muted: muted,
                    onTap: () {
                      HapticHelper.selection();
                      showAppSheet<void>(
                        builder: (_) => const TrackSwitchSheet(),
                      );
                    },
                  ),
                ],
              ],
            );
          }),
        ),
        const SizedBox(width: AppSpacing.sm),
        Obx(() {
          final unread = Get.isRegistered<NotificationsService>() &&
              Get.find<NotificationsService>().hasUnread.value;
          return _HeaderIconButton(
            icon: AppIcons.notification,
            isDark: isDark,
            showBadge: unread,
            tooltip: 'notifications'.tr,
            onTap: () {
              HapticHelper.selection();
              controller.onNotificationsTap();
            },
          );
        }),
        const SizedBox(width: AppSpacing.sm),
        PlanAppBarButton(
          onTap: () {
            HapticHelper.selection();
            final sub = Get.find<SubscriptionService>();
            if (sub.plan == SubscriptionPlan.full) {
              Get.toNamed(AppRoutes.vip);
            } else if (sub.plan == SubscriptionPlan.free) {
              Get.toNamed(AppRoutes.store);
            } else {
              Get.toNamed(AppRoutes.subscription);
            }
          },
        ),
      ],
    );
  }
}

class _TrackChip extends StatelessWidget {
  const _TrackChip({
    required this.label,
    required this.isDark,
    required this.muted,
    required this.onTap,
  });

  final String label;
  final bool isDark;
  final Color muted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: ScalePress(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 5, 6, 5),
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.darkSurface.withValues(alpha: 0.72)
                : AppColors.lightSurface.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            border: Border.all(
              color: isDark
                  ? AppColors.darkBorder
                  : AppColors.primary.withValues(alpha: 0.16),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 168),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: muted,
                        height: 1.1,
                      ),
                ),
              ),
              Icon(
                AppIcons.expandMore,
                size: 16,
                color: muted.withValues(alpha: 0.9),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.isDark,
    required this.onTap,
    required this.tooltip,
    this.showBadge = false,
  });

  final IconData icon;
  final bool isDark;
  final VoidCallback onTap;
  final String tooltip;
  final bool showBadge;

  static const _size = 42.0;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: ScalePress(
          onTap: onTap,
          child: Container(
            width: _size,
            height: _size,
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: isDark ? AppColors.darkText : AppColors.lightText,
                ),
                if (showBadge)
                  Positioned(
                    top: 9,
                    right: 10,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkSurface
                              : AppColors.lightSurface,
                          width: 1.2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SoftAppear extends StatefulWidget {
  const _SoftAppear({required this.child});

  final Widget child;

  @override
  State<_SoftAppear> createState() => _SoftAppearState();
}

class _SoftAppearState extends State<_SoftAppear>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _offset;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _offset = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _offset,
        child: widget.child,
      ),
    );
  }
}
