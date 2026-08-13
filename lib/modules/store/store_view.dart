import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_loading_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_segmented_tabs.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/store/store_controller.dart';

class StoreView extends GetView<StoreController> {
  const StoreView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: Text('store_title'.tr)),
      body: Obx(() {
        controller.stateRx.value;
        final periodIndex =
            controller.billingPeriod.value == BillingPeriod.yearly ? 1 : 0;

        return ListView(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          children: [
            Text(
              'store_subtitle'.tr,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary(isDark),
                  ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'store_current_plan'.trParams({
                'plan': controller.currentPlan.labelKey.tr,
              }),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppSegmentedTabs(
              labels: ['store_monthly'.tr, 'store_yearly'.tr],
              selectedIndex: periodIndex,
              onChanged: (i) {
                HapticHelper.selection();
                controller.setBilling(
                  i == 1 ? BillingPeriod.yearly : BillingPeriod.monthly,
                );
              },
            ),
            if (controller.billingPeriod.value == BillingPeriod.yearly) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'store_yearly_badge'.tr,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.secondaryDark,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            _PlanCard(
              title: 'plan_full'.tr,
              price: controller.priceLabel(PlanPricing.full),
              features: const [
                'store_feat_all_topics',
                'store_feat_all_exams',
                'store_feat_full_mocks',
                'store_feat_explanations',
                'store_feat_no_ads',
              ],
              bestValue: true,
              loading: controller.isPurchasing.value,
              onBuy: controller.buyFull,
              isDark: isDark,
            ),
            const SizedBox(height: AppSpacing.md),
            _PlanCard(
              title: 'plan_single'.tr,
              price: controller.priceLabel(PlanPricing.single),
              features: const [
                'store_feat_one_subject',
                'store_feat_subject_exams',
                'store_feat_explanations',
                'store_feat_no_ads',
              ],
              bestValue: false,
              loading: controller.isPurchasing.value,
              onBuy: controller.buySingle,
              isDark: isDark,
              subjectPicker: true,
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'store_one_time_title'.tr,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'store_one_time_desc'.trParams({
                'exam': '${OneTimePricing.subjectExam}',
                'full': '${OneTimePricing.fullExam}',
                'topic': '${OneTimePricing.topicPack}',
              }),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary(isDark),
                  ),
            ),
          ],
        );
      }),
    );
  }
}

class _PlanCard extends GetView<StoreController> {
  final String title;
  final String price;
  final List<String> features;
  final bool bestValue;
  final bool loading;
  final VoidCallback onBuy;
  final bool isDark;
  final bool subjectPicker;

  const _PlanCard({
    required this.title,
    required this.price,
    required this.features,
    required this.bestValue,
    required this.loading,
    required this.onBuy,
    required this.isDark,
    this.subjectPicker = false,
  });

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      glow: bestValue,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              if (bestValue)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    'store_best_value'.tr,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                      color: AppColors.secondaryDark,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            price,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                  letterSpacing: -0.5,
                ),
          ),
          if (subjectPicker) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: SubjectId.values.map((id) {
                final selected = controller.selectedSingleSubject.value == id;
                return ChoiceChip(
                  label: Text(id.labelKey.tr),
                  selected: selected,
                  onSelected: (_) {
                    HapticHelper.selection();
                    controller.selectSubject(id);
                  },
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          for (final key in features)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(
                    AppIcons.check,
                    size: 18,
                    color: AppColors.primary.withValues(alpha: 0.85),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      key.tr,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: loading ? null : onBuy,
            child: loading
                ? const AppLoadingIndicator(size: 20, color: Colors.white)
                : Text('store_subscribe'.tr),
          ),
        ],
      ),
    );
  }
}
