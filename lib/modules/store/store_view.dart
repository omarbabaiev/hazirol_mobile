import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/core/widgets/app_loading_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_segmented_tabs.dart';
import 'package:hazirol_mobile/data/models/billing_models.dart';
import 'package:hazirol_mobile/data/models/entitlement_models.dart';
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
        if (!controller.hasAccount) {
          return AppEmptyState(
            icon: AppIcons.lock,
            title: 'store_title'.tr,
            message: 'store_guest'.tr,
            actionLabel: 'login'.tr,
            onAction: () => Get.toNamed(AppRoutes.login),
          );
        }
        final store = controller.storefront.value;
        if (store == null) {
          if (controller.loadError.value) {
            return _Message(
              text: 'store_load_error'.tr,
              isDark: isDark,
              onRetry: () => controller.load(force: true),
            );
          }
          return const Center(child: AppLoadingIndicator());
        }

        final periodIndex =
            controller.billingPeriod.value == BillingPeriod.yearly ? 1 : 0;
        final fullOffer = controller.offerFor(PlanTier.full);
        final singleOffer = controller.offerFor(PlanTier.singleSubject);
        final yearlySaving =
            fullOffer?.isYearly == true ? fullOffer?.savingPct : null;
        final discount = store.activeDiscount;

        return AppRefreshIndicator(
          onRefresh: () => controller.load(force: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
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
              if (discount != null && discount.discountPct > 0) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'store_discount_active'.trParams({
                    'code': discount.code,
                    'pct': '${discount.discountPct}',
                  }),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.secondaryDark,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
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
              if (yearlySaving != null && yearlySaving > 0) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'store_saving'.trParams({'pct': '$yearlySaving'}),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.secondaryDark,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              if (fullOffer != null) ...[
                _PlanCard(
                  title: 'plan_full'.tr,
                  offer: fullOffer,
                  features: const [
                    'store_feat_all_topics',
                    'store_feat_all_exams',
                    'store_feat_full_mocks',
                    'store_feat_explanations',
                    'store_feat_no_ads',
                  ],
                  isDark: isDark,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (singleOffer != null)
                _PlanCard(
                  title: 'plan_single'.tr,
                  offer: singleOffer,
                  features: const [
                    'store_feat_one_subject',
                    'store_feat_subject_exams',
                    'store_feat_explanations',
                  ],
                  isDark: isDark,
                  subjectPicker: true,
                ),
              if (store.mocks.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xl),
                _SectionTitle(text: 'store_mocks_title'.tr),
                const SizedBox(height: AppSpacing.sm),
                for (final offer in store.mocks)
                  _ItemOfferTile(
                    offer: offer,
                    currency: controller.currency,
                    isDark: isDark,
                  ),
              ],
              if (store.packages.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                _SectionTitle(text: 'store_packages_title'.tr),
                const SizedBox(height: AppSpacing.sm),
                for (final offer in store.packages)
                  _ItemOfferTile(
                    offer: offer,
                    currency: controller.currency,
                    isDark: isDark,
                  ),
              ],
              if (fullOffer == null &&
                  singleOffer == null &&
                  store.mocks.isEmpty &&
                  store.packages.isEmpty)
                _Message(text: 'store_empty'.tr, isDark: isDark),
              if (controller.quotableProducts.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xl),
                _SectionTitle(text: 'store_promo_check_title'.tr),
                const SizedBox(height: AppSpacing.sm),
                _PromoQuoteCard(isDark: isDark),
              ],
              const SizedBox(height: AppSpacing.lg),
              _SecurityGuaranteeCard(isDark: isDark),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        );
      }),
    );
  }
}

class _SecurityGuaranteeCard extends StatelessWidget {
  final bool isDark;

  const _SecurityGuaranteeCard({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkInput : AppColors.lightInput,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: isDark ? 0.22 : 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(AppIcons.lock, size: 18, color: AppColors.success),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Təhlükəsiz və Zəmanətli Ödəniş',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  '256-bit SSL şifrələmə • 3D Secure • İstənilən vaxt ləğv etmə imkanı',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary(isDark),
                        fontSize: 11,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PromoQuoteCard extends GetView<StoreController> {
  final bool isDark;

  const _PromoQuoteCard({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Obx(() {
        final products = controller.quotableProducts;
        final selected = controller.selectedQuoteProduct;
        final quote = controller.quote.value;
        final busy = controller.isQuoting.value;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'store_promo_check_desc'.tr,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary(isDark),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              key: ValueKey(selected),
              value: selected,
              isExpanded: true,
              decoration: _inputDecoration('store_promo_product'.tr),
              items: [
                for (final code in products)
                  DropdownMenuItem(
                    value: code,
                    child: Text(
                      productLabel(code),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: busy ? null : controller.selectQuoteProduct,
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller.promoCodeController,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'[A-Za-z0-9]'),
                      ),
                      LengthLimitingTextInputFormatter(20),
                    ],
                    decoration: _inputDecoration('promo_input_hint'.tr),
                    onChanged: (_) => controller.quote.value = null,
                    onSubmitted: (_) => controller.checkPromo(),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 56),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  onPressed: busy ? null : controller.checkPromo,
                  child: busy
                      ? const AppLoadingIndicator(size: 18, color: Colors.white)
                      : Text('store_promo_check'.tr),
                ),
              ],
            ),
            if (quote != null) ...[
              const SizedBox(height: AppSpacing.md),
              if (quote.valid)
                _QuoteResult(
                  quote: quote,
                  currency: controller.currency,
                  isDark: isDark,
                )
              else
                Row(
                  children: [
                    const Icon(
                      AppIcons.danger,
                      size: 18,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        controller.quoteRejectionLabel(quote),
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ],
        );
      }),
    );
  }

  InputDecoration _inputDecoration(String hint) => InputDecoration(
        hintText: hint,
        isDense: true,
        filled: true,
        fillColor: isDark ? AppColors.darkInput : AppColors.lightInput,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          borderSide: BorderSide.none,
        ),
      );
}

class _QuoteResult extends StatelessWidget {
  final PromoQuote quote;
  final String currency;
  final bool isDark;

  const _QuoteResult({
    required this.quote,
    required this.currency,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final price = quote.price;
    final finalPrice = quote.finalPrice;
    final pct = quote.discountPct ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(AppIcons.check, size: 18, color: AppColors.primary),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                pct > 0
                    ? 'store_promo_valid_pct'.trParams({
                        'code': quote.code,
                        'pct': '$pct',
                      })
                    : 'store_promo_valid'.trParams({'code': quote.code}),
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        if (price != null || finalPrice != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (price != null && finalPrice != null && finalPrice < price)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: Text(
                    formatAzn(price, currency: currency),
                    style: textTheme.titleSmall?.copyWith(
                      color: AppColors.textSecondary(isDark),
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ),
              Text(
                formatAzn(finalPrice ?? price!, currency: currency),
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        Text(
          'store_promo_quote_note'.tr,
          style: textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary(isDark),
          ),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  final String text;
  final bool isDark;
  final VoidCallback? onRetry;

  const _Message({required this.text, required this.isDark, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary(isDark),
                  ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton(
                onPressed: onRetry,
                child: Text('store_retry'.tr),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
    );
  }
}

class _ItemOfferTile extends GetView<StoreController> {
  final ItemOffer offer;
  final String currency;
  final bool isDark;

  const _ItemOfferTile({
    required this.offer,
    required this.currency,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final subtitle = <String>[
      if (offer.units > 1) 'store_units'.trParams({'count': '${offer.units}'}),
      if (offer.savingPct != null && offer.savingPct! > 0)
        'store_saving'.trParams({'pct': '${offer.savingPct}'}),
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ScalePress(
        onTap: offer.includedInPlan
            ? () {}
            : () {
                HapticHelper.light();
                controller.buyItem(offer);
              },
        child: PremiumCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      productLabel(offer.code),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary(isDark),
                            ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                offer.includedInPlan
                    ? 'store_included'.tr
                    : formatAzn(offer.price, currency: currency),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanCard extends GetView<StoreController> {
  final String title;
  final SubscriptionOffer offer;
  final List<String> features;
  final bool isDark;
  final bool subjectPicker;

  const _PlanCard({
    required this.title,
    required this.offer,
    required this.features,
    required this.isDark,
    this.subjectPicker = false,
  });

  @override
  Widget build(BuildContext context) {
    final equivalent = controller.monthlyEquivalentLabel(offer);

    return PremiumCard(
      glow: offer.bestValue,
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
              if (offer.current)
                _Badge(text: 'store_current_badge'.tr)
              else if (offer.bestValue)
                _Badge(text: 'store_best_value'.tr),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            controller.priceLabel(offer),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                  letterSpacing: -0.5,
                ),
          ),
          if (equivalent != null) ...[
            const SizedBox(height: 2),
            Text(
              equivalent,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary(isDark),
                  ),
            ),
          ],
          if (subjectPicker && controller.subjects.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final subject in controller.subjects)
                  ChoiceChip(
                    label: Text(subject.name),
                    selected: controller.selectedSubjectId.value == subject.id,
                    onSelected: (_) {
                      HapticHelper.selection();
                      controller.selectSubject(subject.id);
                    },
                  ),
              ],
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
            onPressed: offer.current ? null : () => controller.buy(offer),
            child: Text(
              offer.current ? 'store_current_badge'.tr : 'store_subscribe'.tr,
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;

  const _Badge({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 11,
          color: AppColors.secondaryDark,
        ),
      ),
    );
  }
}
