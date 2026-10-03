import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/widgets/app_bottom_sheet.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_loading_indicator.dart';
import 'package:hazirol_mobile/data/models/billing_models.dart';
import 'package:hazirol_mobile/data/models/entitlement_models.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/modules/store/store_controller.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';

Future<void> showPaywallSheet({
  required PaywallReason reason,
  SubjectId? subject,
  String? topicId,
  PaywallDecision? decision,
}) {
  return showAppSheet(
    builder: (_) => _PaywallSheet(
      reason: reason,
      subject: subject,
      topicId: topicId,
      decision: decision,
    ),
  );
}

class _PaywallSheet extends StatefulWidget {
  final PaywallReason reason;
  final SubjectId? subject;
  final String? topicId;
  final PaywallDecision? decision;

  const _PaywallSheet({
    required this.reason,
    this.subject,
    this.topicId,
    this.decision,
  });

  @override
  State<_PaywallSheet> createState() => _PaywallSheetState();
}

class _PaywallSheetState extends State<_PaywallSheet> {
  final SubscriptionService _subscription = Get.find<SubscriptionService>();

  bool get _hasDecisionOffers => widget.decision?.offers.isNotEmpty ?? false;

  @override
  void initState() {
    super.initState();
    if (!_hasDecisionOffers) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _subscription.loadStore().catchError((_) => null);
      });
    }
  }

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
          child: SingleChildScrollView(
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
                if (_hasDecisionOffers)
                  ..._decisionOffers(widget.decision!)
                else
                  Obx(() => _storeOffers()),
                const SizedBox(height: AppSpacing.sm),
                _OptionTile(
                  title: 'paywall_see_plans'.tr,
                  subtitle: 'paywall_full_plan_sub'.tr,
                  onTap: _openStore,
                ),
                const SizedBox(height: AppSpacing.md),
                TextButton(
                  onPressed: Get.back,
                  child: Text('close'.tr),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _decisionOffers(PaywallDecision decision) {
    return [
      for (final offer in decision.offers) ...[
        _OptionTile(
          title: productLabel(offer.code),
          subtitle: formatAzn(offer.price, currency: offer.currency),
          highlighted: offer.primary,
          onTap: _buy,
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    ];
  }

  Widget _storeOffers() {
    final store = _subscription.storefront.value;
    if (store == null) {
      if (_subscription.isStoreLoading.value) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Center(child: AppLoadingIndicator(size: 24)),
        );
      }
      return const SizedBox.shrink();
    }

    final items = <({String code, double price, bool primary})>[];
    final oneTimeCode = switch (widget.reason) {
      PaywallReason.lockedTopic when widget.topicId != null =>
        ProductCodes.topicQuizSet,
      PaywallReason.subjectExamLimit => ProductCodes.subjectMockSingle,
      PaywallReason.fullExamLimit => ProductCodes.generalMockSingle,
      _ => null,
    };
    if (oneTimeCode != null) {
      final item = _itemOffer(store, oneTimeCode);
      if (item != null && !item.includedInPlan) {
        items.add((code: item.code, price: item.price, primary: false));
      }
    }
    final full = _monthly(store, PlanTier.full);
    if (full != null && !full.current) {
      items.add((code: full.code, price: full.price, primary: true));
    }
    if (widget.reason != PaywallReason.upgradeToFull) {
      final single = _monthly(store, PlanTier.singleSubject);
      if (single != null && !single.current && widget.subject != null) {
        items.add((code: single.code, price: single.price, primary: false));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in items) ...[
          _OptionTile(
            title: productLabel(item.code),
            subtitle: formatAzn(
              _subscription.discountedPrice(item.price),
              currency: store.currency,
            ),
            highlighted: item.primary,
            onTap: _buy,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }

  SubscriptionOffer? _monthly(Storefront store, PlanTier tier) {
    for (final o in store.subscriptions) {
      if (o.tier == tier && !o.isYearly) return o;
    }
    return null;
  }

  ItemOffer? _itemOffer(Storefront store, String code) {
    for (final o in [...store.mocks, ...store.packages]) {
      if (o.code == code) return o;
    }
    return null;
  }

  void _buy() {
    HapticHelper.selection();
    Get.back();
    showPurchasePendingInfo();
  }

  void _openStore() {
    Get.back();
    Get.toNamed(
      AppRoutes.store,
      arguments:
          widget.subject == null ? null : {'subject': widget.subject!.name},
    );
  }

  String get _titleKey => switch (widget.reason) {
        PaywallReason.lockedTopic => 'paywall_topic_title',
        PaywallReason.subjectExamLimit => 'paywall_exam_limit_title',
        PaywallReason.fullExamLimit => 'paywall_full_limit_title',
        PaywallReason.explanationLocked => 'paywall_explain_title',
        PaywallReason.upgradeToFull => 'paywall_upgrade_title',
        PaywallReason.yearlyPromo => 'paywall_yearly_title',
      };

  String get _messageKey => switch (widget.reason) {
        PaywallReason.lockedTopic => 'paywall_topic_msg',
        PaywallReason.subjectExamLimit => 'paywall_exam_limit_msg',
        PaywallReason.fullExamLimit => 'paywall_full_limit_msg',
        PaywallReason.explanationLocked => 'paywall_explain_msg',
        PaywallReason.upgradeToFull => 'paywall_upgrade_msg',
        PaywallReason.yearlyPromo => 'paywall_yearly_msg',
      };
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
