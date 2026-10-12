import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/core/widgets/floating_bottom_nav.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_achievements_section.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_header.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_menu_section.dart'
    show ProfileTitleActions;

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
              title: Obx(() {
                controller.userVersion.value;
                final name = controller.userName.trim();
                final handle = controller.username.trim();
                final title = name.isNotEmpty ? name : 'profile'.tr;
                if (handle.isEmpty) return Text(title);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title),
                    Text(
                      '@$handle',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                );
              }),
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
              ],
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (embedded)
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                MediaQuery.paddingOf(context).top + AppSpacing.lg,
                AppSpacing.screenHorizontal,
                0,
              ),
              child: const _SoftAppear(
                delay: Duration.zero,
                child: ProfileTitleActions(),
              ),
            ),
          Expanded(
            child: AppRefreshIndicator(
              onRefresh: controller.refreshProfile,
              child: Obx(
                () => AppSkeletonizer(
                  enabled: controller.isRefreshing.value,
                  child: ListView(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      embedded ? AppSpacing.md : AppSpacing.lg,
                      AppSpacing.screenHorizontal,
                      embedded ? _bottomScrollPadding : AppSpacing.lg,
                    ),
                    children: [
                      const _SoftAppear(
                        delay: Duration(milliseconds: 40),
                        child: ProfileHeader(),
                      ),
                      const SizedBox(height: AppSpacing.sm + 2),
                      const _SoftAppear(
                        delay: Duration(milliseconds: 120),
                        child: ProfileAchievementsSection(previewBadges: true),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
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
