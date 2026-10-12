import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/data/models/leaderboard_models.dart';
import 'package:hazirol_mobile/modules/leaderboard/leaderboard_controller.dart';
import 'package:hazirol_mobile/modules/main/main_controller.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_achievements_section.dart';
import 'package:hazirol_mobile/modules/leaderboard/leaderboard_period.dart';
import 'package:hazirol_mobile/modules/leaderboard/rank_mark.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_rank_avatar.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

void openLeaderboardProfile(LeaderboardEntry entry) {
  HapticHelper.selection();
  if (entry.isCurrentUser && Get.isRegistered<MainController>()) {
    Get.find<MainController>().goToProfile();
    return;
  }
  Get.toNamed(AppRoutes.leaderboardProfile, arguments: entry);
}

class LeaderboardProfileView extends StatelessWidget {
  const LeaderboardProfileView({super.key});

  LeaderboardEntry get entry => Get.arguments is LeaderboardEntry
      ? Get.arguments as LeaderboardEntry
      : const LeaderboardEntry(rank: 0, name: '', points: 0);

  bool get _isMine =>
      entry.isCurrentUser && Get.isRegistered<UserProgressService>();

  @override
  Widget build(BuildContext context) {
    if (_isMine && !Get.isRegistered<ProfileController>()) {
      Get.put(ProfileController(), permanent: true);
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background =
        isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final muted = AppColors.textSecondary(isDark);
    final list = ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.md,
        AppSpacing.screenHorizontal,
        AppSpacing.xl,
      ),
      children: [
        _Header(entry: entry, background: background, muted: muted),
        const SizedBox(height: AppSpacing.lg),
        if (_isMine)
          const ProfileAchievementsSection(showSectionTitle: false)
        else
          _HiddenSection(muted: muted),
      ],
    );

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: Text('profile'.tr),
        leading: AppBackButton(onPressed: Get.back),
      ),
      body: _isMine
          ? AppRefreshIndicator(
              onRefresh: Get.find<UserProgressService>().syncRemote,
              child: list,
            )
          : list,
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.entry,
    required this.background,
    required this.muted,
  });

  final LeaderboardEntry entry;
  final Color background;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final period = _selectedPeriod();
    final rankTitle = leaderboardRankTitle(entry.rankLabel);
    final trimmed = entry.label.trim();
    final initial = trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();

    return Column(
      children: [
        LeaderboardRankAvatar(
          fileId: entry.photoFileId,
          initial: initial,
          xp: entry.displayXp,
          rankLabel: entry.rankLabel,
          surfaceColor: background,
          size: 88,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          entry.label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
        ),
        if (entry.rank > 0) ...[
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (entry.rank == 1) ...[
                const Icon(
                  AppIcons.crown,
                  size: 16,
                  color: AppColors.secondary,
                ),
                const SizedBox(width: 4),
              ],
              Text(
                '#${entry.rank} ${_periodLabel(period)}',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.secondary,
                    ),
              ),
            ],
          ),
        ],
        if (rankTitle != null) ...[
          const SizedBox(height: 2),
          Text(
            rankTitle,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: muted,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ],
    );
  }

  LeaderboardRange? _selectedPeriod() {
    if (!Get.isRegistered<LeaderboardController>()) return null;
    return Get.find<LeaderboardController>().selectedPeriod.value;
  }

  String _periodLabel(LeaderboardRange? period) {
    return switch (period) {
      LeaderboardRange.week => 'leaderboard_week'.tr,
      LeaderboardRange.month => 'leaderboard_month'.tr,
      LeaderboardRange.allTime || null => 'leaderboard_overall'.tr,
    };
  }
}

class _HiddenSection extends StatelessWidget {
  const _HiddenSection({required this.muted});

  final Color muted;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Column(
        children: [
          Icon(AppIcons.lock, color: muted, size: 28),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'leaderboard_profile_hidden'.tr,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: muted,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
          ),
        ],
      ),
    );
  }
}
