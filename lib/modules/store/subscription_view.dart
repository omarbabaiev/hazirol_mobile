import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';

class SubscriptionView extends StatelessWidget {
  const SubscriptionView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sub = Get.find<SubscriptionService>();

    return Scaffold(
      appBar: AppBar(title: Text('subscription_title'.tr)),
      body: Obx(() {
        final state = sub.state.value;
        final plan = sub.plan;
        final expires = state.expiresAt;

        return ListView(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          children: [
            PremiumCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'subscription_plan_label'.trParams({
                      'plan': plan.labelKey.tr,
                    }),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  if (state.singleSubjectId != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'subscription_subject'.trParams({
                        'subject': state.singleSubjectId!.labelKey.tr,
                      }),
                    ),
                  ],
                  if (expires != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'subscription_until'.trParams({
                        'date': _fmt(expires),
                      }),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary(isDark),
                          ),
                    ),
                  ],
                  if (state.billingPeriod != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      state.billingPeriod == BillingPeriod.yearly
                          ? 'store_yearly'.tr
                          : 'store_monthly'.tr,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: () {
                HapticHelper.light();
                Get.toNamed(AppRoutes.store);
              },
              child: Text(
                plan == SubscriptionPlan.free
                    ? 'subscription_upgrade'.tr
                    : 'subscription_change'.tr,
              ),
            ),
            if (plan != SubscriptionPlan.free) ...[
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton(
                onPressed: () {
                  HapticHelper.selection();
                  SnackbarHelper.showInfo(
                    'subscription_cancel_title'.tr,
                    'subscription_cancel_msg'.tr,
                  );
                },
                child: Text('subscription_cancel'.tr),
              ),
            ],
          ],
        );
      }),
    );
  }

  String _fmt(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day.$month.${d.year}';
  }
}
