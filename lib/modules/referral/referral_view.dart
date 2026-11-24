import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/data/models/billing_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/referral/referral_controller.dart';

class ReferralView extends GetView<ReferralController> {
  const ReferralView({super.key});

  static const _placeholder = ReferralInfo(
    code: 'HAZIROL00',
    rewardCoins: 8,
    invited: 0,
    rewarded: 0,
    rewardsRemaining: 3,
  );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('referral_title'.tr),
        leading: AppBackButton(onPressed: Get.back),
      ),
      body: Obx(() {
        if (!controller.hasAccount) {
          return AppEmptyState(
            icon: AppIcons.lock,
            title: 'referral_title'.tr,
            message: 'catalog_login_required'.tr,
            actionLabel: 'login'.tr,
            onAction: () => Get.toNamed(AppRoutes.login),
          );
        }
        final info = controller.referral.value;
        final loading = controller.isLoading.value && info == null;

        if (!loading && info == null) {
          return AppRefreshIndicator(
            onRefresh: controller.load,
            child: AppEmptyState(
              icon:
                  controller.loadError.value ? AppIcons.danger : AppIcons.gift,
              title: controller.loadError.value
                  ? 'referral_error'.tr
                  : 'referral_empty'.tr,
              actionLabel: 'store_retry'.tr,
              onAction: controller.load,
            ),
          );
        }

        final data = info ?? _placeholder;

        return AppRefreshIndicator(
          onRefresh: controller.load,
          child: AppSkeletonizer(
            enabled: loading,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
                AppSpacing.screenHorizontal,
                AppSpacing.xxl,
              ),
              children: [
                Center(
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: AppColors.primary
                          .withValues(alpha: isDark ? 0.18 : 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      AppIcons.gift,
                      size: 40,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'referral_headline'.trParams({
                    'coins': '${data.rewardCoins}',
                  }),
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'referral_desc'.trParams({'coins': '${data.rewardCoins}'}),
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary(isDark),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                PremiumCard(
                  glow: true,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      Text(
                        'referral_your_code'.tr,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary(isDark),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      SelectableText(
                        data.code,
                        textAlign: TextAlign.center,
                        style: textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed:
                              data.code.isEmpty ? null : controller.copyCode,
                          icon: const Icon(AppIcons.clipboard, size: 18),
                          label: Text('referral_copy'.tr),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        value: '${data.invited}',
                        label: 'referral_invited'.tr,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _StatCard(
                        value: '${data.rewarded}',
                        label: 'referral_rewarded'.tr,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                _StatCard(
                  value: '${data.rewardsRemaining}',
                  label: 'referral_remaining'.tr,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'referral_how_title'.tr,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final (i, key) in const [
                  'referral_step_1',
                  'referral_step_2',
                  'referral_step_3',
                ].indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: AppColors.primary
                              .withValues(alpha: isDark ? 0.25 : 0.12),
                          child: Text(
                            '${i + 1}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            key.trParams({'coins': '${data.rewardCoins}'}),
                            style: textTheme.bodyMedium?.copyWith(height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;

  const _StatCard({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          Text(
            value,
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary(isDark),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
