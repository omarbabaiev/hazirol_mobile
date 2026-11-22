import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/floating_bottom_nav.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_academic_stats_card.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_achievements_section.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_header.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_load_states.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/plan_app_bar_button.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_menu_section.dart'
    show ProfileSettingsAppBarButton, ProfileTitleActions;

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
                final trackName = controller.activeTrackName;
                final title = name.isNotEmpty ? name : 'profile'.tr;
                if (handle.isEmpty && trackName.isEmpty) return Text(title);
                final subtitle = trackName.isNotEmpty
                    ? (handle.isNotEmpty ? '@$handle • $trackName' : trackName)
                    : '@$handle';
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
                PlanAppBarButton(
                  onTap: () {
                    HapticHelper.selection();
                    controller.onSubscriptionTap();
                  },
                ),
                const ProfileSettingsAppBarButton(),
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
              child: Obx(() {
                controller.progressRx.value;
                final bottomPad = embedded ? _bottomScrollPadding : 0.0;

                if (controller.showLoadError) {
                  return ProfileErrorBody(bottomPadding: bottomPad);
                }

                if (controller.showInitialSkeleton) {
                  return ListView(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      embedded ? AppSpacing.md : AppSpacing.lg,
                      AppSpacing.screenHorizontal,
                      embedded ? _bottomScrollPadding : AppSpacing.lg,
                    ),
                    children: const [
                      ProfileSkeletonBody(),
                    ],
                  );
                }

                final refreshing = controller.isRefreshing.value &&
                    controller.hasLoadedOnce.value;

                return _RefreshContentFade(
                  dimmed: refreshing,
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
                    children: const [
                      _SoftAppear(
                        delay: Duration(milliseconds: 40),
                        child: ProfileHeader(),
                      ),
                      SizedBox(height: AppSpacing.sm),
                      _SoftAppear(
                        delay: Duration(milliseconds: 70),
                        child: ProfileAcademicStatsCard(),
                      ),
                      SizedBox(height: AppSpacing.sm),
                      _SoftAppear(
                        delay: Duration(milliseconds: 100),
                        child: ProfileAchievementsSection(previewBadges: true),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

/// Soft dim while pull-to-refresh runs over existing content (no skeleton flash).
class _RefreshContentFade extends StatelessWidget {
  const _RefreshContentFade({
    required this.dimmed,
    required this.child,
  });

  final bool dimmed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: dimmed ? 0.72 : 1,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      child: AnimatedScale(
        scale: dimmed ? 0.992 : 1,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: child,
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
