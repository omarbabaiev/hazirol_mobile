import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/core/widgets/app_loading_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/data/models/billing_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/payments/payments_controller.dart';

class PaymentsView extends GetView<PaymentsController> {
  const PaymentsView({super.key});

  static final _placeholders = List.generate(
    6,
    (_) => BillingPayment(
      paymentId: '',
      productCode: 'FULL_MONTHLY',
      type: 'SUBSCRIPTION_INITIAL',
      status: 'COMPLETED',
      store: 'APPLE',
      amount: 9.99,
      currency: 'AZN',
      purchasedAt: DateTime(2026),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('payments_title'.tr),
        leading: AppBackButton(onPressed: Get.back),
      ),
      body: Obx(() {
        if (!controller.hasAccount) {
          return AppEmptyState(
            icon: AppIcons.lock,
            title: 'payments_title'.tr,
            message: 'catalog_login_required'.tr,
            actionLabel: 'login'.tr,
            onAction: () => Get.toNamed(AppRoutes.login),
          );
        }
        final payments = controller.payments.toList();
        final loading = controller.isLoading.value && payments.isEmpty;

        if (!loading && payments.isEmpty) {
          return AppRefreshIndicator(
            onRefresh: controller.load,
            child: controller.loadError.value
                ? AppEmptyState(
                    icon: AppIcons.danger,
                    title: 'payments_error'.tr,
                    actionLabel: 'store_retry'.tr,
                    onAction: controller.load,
                  )
                : AppEmptyState(
                    icon: AppIcons.document,
                    title: 'payments_empty_title'.tr,
                    message: 'payments_empty_desc'.tr,
                  ),
          );
        }

        final items = loading ? _placeholders : payments;
        final showFooter = controller.isLoadingMore.value;

        return AppRefreshIndicator(
          onRefresh: controller.load,
          child: AppSkeletonizer(
            enabled: loading,
            child: ListView.separated(
              controller: controller.scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
                AppSpacing.screenHorizontal,
                AppSpacing.xxl,
              ),
              itemCount: items.length + (showFooter ? 1 : 0),
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                if (index >= items.length) {
                  return const Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Center(child: AppLoadingIndicator(size: 24)),
                  );
                }
                return _PaymentTile(payment: items[index]);
              },
            ),
          ),
        );
      }),
    );
  }
}

class _PaymentTile extends GetView<PaymentsController> {
  final BillingPayment payment;

  const _PaymentTile({required this.payment});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final refunded = controller.isRefunded(payment);
    final details = [
      controller.typeLabel(payment),
      controller.storeLabel(payment),
      if (payment.purchasedAt != null)
        controller.formatDate(payment.purchasedAt!),
    ].where((s) => s.isNotEmpty).join(' · ');
    final promo = payment.promoCode;

    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  controller.productName(payment),
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    details,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary(isDark),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                if (promo != null && promo.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    (payment.discountPct ?? 0) > 0
                        ? 'payments_promo_pct'.trParams({
                            'code': promo,
                            'pct': '${payment.discountPct}',
                          })
                        : 'payments_promo'.trParams({'code': promo}),
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.secondaryDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                controller.amountLabel(payment),
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: refunded
                      ? AppColors.textSecondary(isDark)
                      : AppColors.primary,
                  decoration: refunded ? TextDecoration.lineThrough : null,
                ),
              ),
              const SizedBox(height: 4),
              _StatusChip(
                text: controller.statusLabel(payment),
                color: refunded ? AppColors.error : AppColors.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String text;
  final Color color;

  const _StatusChip({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 11,
          color: color,
        ),
      ),
    );
  }
}
