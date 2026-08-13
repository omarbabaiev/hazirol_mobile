import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';

Future<void> showPaywallSheet({
  required PaywallReason reason,
  SubjectId? subject,
  String? topicId,
}) {
  return Get.bottomSheet(
    _PaywallSheet(
      reason: reason,
      subject: subject,
      topicId: topicId,
    ),
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
  );
}

class _PaywallSheet extends StatelessWidget {
  final PaywallReason reason;
  final SubjectId? subject;
  final String? topicId;

  const _PaywallSheet({
    required this.reason,
    this.subject,
    this.topicId,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.78,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusXl),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.md,
            AppSpacing.screenHorizontal,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border(isDark),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                _titleKey.tr,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                _messageKey.tr,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary(isDark),
                  height: 1.35,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (reason == PaywallReason.lockedTopic && topicId != null) ...[
                _OptionTile(
                  title: 'paywall_unlock_topic'.trParams({
                    'price': '${OneTimePricing.topicPack}',
                  }),
                  subtitle: 'paywall_unlock_topic_sub'.tr,
                  onTap: () => _buyTopic(topicId!),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (reason == PaywallReason.subjectExamLimit) ...[
                _OptionTile(
                  title: 'paywall_buy_exam'.trParams({
                    'price': '${OneTimePricing.subjectExam}',
                  }),
                  subtitle: 'paywall_buy_exam_sub'.tr,
                  onTap: () => _buyExam('subject_once'),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (reason == PaywallReason.fullExamLimit) ...[
                _OptionTile(
                  title: 'paywall_buy_full_exam'.trParams({
                    'price': '${OneTimePricing.fullExam}',
                  }),
                  subtitle: 'paywall_buy_full_exam_sub'.tr,
                  onTap: () => _buyExam('full_once'),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              _OptionTile(
                title: 'paywall_full_plan'.trParams({
                  'price': '${PlanPricing.full.monthlyAzn}',
                }),
                subtitle: 'paywall_full_plan_sub'.tr,
                highlighted: true,
                onTap: () {
                  Get.back();
                  Get.toNamed(AppRoutes.store);
                },
              ),
              if (subject != null &&
                  reason != PaywallReason.upgradeToFull) ...[
                const SizedBox(height: AppSpacing.sm),
                _OptionTile(
                  title: 'paywall_single_plan'.trParams({
                    'price': '${PlanPricing.single.monthlyAzn}',
                    'subject': subject!.labelKey.tr,
                  }),
                  subtitle: 'paywall_single_plan_sub'.tr,
                  onTap: () {
                    Get.back();
                    Get.toNamed(
                      AppRoutes.store,
                      arguments: {'subject': subject!.name},
                    );
                  },
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: Get.back,
                child: Text('close'.tr),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String get _titleKey => switch (reason) {
        PaywallReason.lockedTopic => 'paywall_topic_title',
        PaywallReason.subjectExamLimit => 'paywall_exam_limit_title',
        PaywallReason.fullExamLimit => 'paywall_full_limit_title',
        PaywallReason.explanationLocked => 'paywall_explain_title',
        PaywallReason.upgradeToFull => 'paywall_upgrade_title',
        PaywallReason.yearlyPromo => 'paywall_yearly_title',
      };

  String get _messageKey => switch (reason) {
        PaywallReason.lockedTopic => 'paywall_topic_msg',
        PaywallReason.subjectExamLimit => 'paywall_exam_limit_msg',
        PaywallReason.fullExamLimit => 'paywall_full_limit_msg',
        PaywallReason.explanationLocked => 'paywall_explain_msg',
        PaywallReason.upgradeToFull => 'paywall_upgrade_msg',
        PaywallReason.yearlyPromo => 'paywall_yearly_msg',
      };

  Future<void> _buyTopic(String id) async {
    HapticHelper.selection();
    await Get.find<SubscriptionService>().purchaseTopic(id);
    Get.back();
    SnackbarHelper.showSuccess('paywall_purchase_ok'.tr);
  }

  Future<void> _buyExam(String id) async {
    HapticHelper.selection();
    await Get.find<SubscriptionService>().purchaseFullExam(id);
    Get.back();
    SnackbarHelper.showSuccess('paywall_purchase_ok'.tr);
  }
}

class _OptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool highlighted;

  const _OptionTile({
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: highlighted
          ? AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.1)
          : AppColors.surface(isDark),
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      child: InkWell(
        onTap: () {
          HapticHelper.light();
          onTap();
        },
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: highlighted ? AppColors.primary : null,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary(isDark),
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
