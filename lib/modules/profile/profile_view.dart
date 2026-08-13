import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/core/widgets/floating_bottom_nav.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_header.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_menu_section.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_stats_card.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';

class ProfileView extends GetView<ProfileController> {
  final bool embedded;

  const ProfileView({super.key, this.embedded = false});

  static const _bottomScrollPadding =
      FloatingBottomNav.clearanceHeight + AppSpacing.xxl;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: embedded
          ? null
          : AppBar(
              title: Text('profile'.tr),
              leading: AppBackButton(
              onPressed: Get.back,
            ),
              actions: [
                IconButton(
                  icon: const Icon(AppIcons.settings),
                  onPressed: () {
                    HapticHelper.selection();
                    controller.openSettings();
                  },
                ),
                IconButton(
                  icon: const Icon(AppIcons.notification),
                  onPressed: () {
                    HapticHelper.selection();
                    controller.onNotificationsTap();
                  },
                ),
              ],
            ),
      body: RefreshIndicator(
        onRefresh: controller.refreshProfile,
        color: AppColors.primary,
        displacement: 40,
        strokeWidth: 2.5,
        child: Obx(
          () => AppSkeletonizer(
            enabled: controller.isRefreshing.value,
            child: ListView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                embedded
                    ? MediaQuery.paddingOf(context).top + AppSpacing.sm
                    : AppSpacing.lg,
                AppSpacing.screenHorizontal,
                embedded ? _bottomScrollPadding : AppSpacing.lg,
              ),
              children: [
                if (embedded) ...[
                  const _SoftAppear(
                    delay: Duration.zero,
                    child: ProfileTitleActions(),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                const _SoftAppear(
                  delay: Duration(milliseconds: 40),
                  child: ProfileHeader(),
                ),
                if (controller.hasProfile) ...[
                  const SizedBox(height: AppSpacing.xl),
                  const _SoftAppear(
                    delay: Duration(milliseconds: 90),
                    child: ProfileStatsCard(),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const _SoftAppear(
                    delay: Duration(milliseconds: 140),
                    child: ProfileMenuSection(),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Gentle fade + rise entrance used across profile sections.
class _SoftAppear extends StatefulWidget {
  final Widget child;
  final Duration delay;

  const _SoftAppear({
    required this.child,
    this.delay = Duration.zero,
  });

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
      duration: const Duration(milliseconds: 520),
    );
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _offset = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    Future<void>.delayed(widget.delay, () {
      if (mounted) _controller.forward();
    });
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
