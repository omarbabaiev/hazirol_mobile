import 'package:get/get.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';

class StoreController extends GetxController {
  final SubscriptionService _subscription = Get.find<SubscriptionService>();

  final billingPeriod = BillingPeriod.yearly.obs;
  final selectedSingleSubject = SubjectId.logic.obs;
  final isPurchasing = false.obs;

  Rx<SubscriptionState> get stateRx => _subscription.state;

  SubscriptionPlan get currentPlan => _subscription.plan;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map && args['subject'] is String) {
      final parsed = SubjectIdX.tryParse(args['subject'] as String);
      if (parsed != null) selectedSingleSubject.value = parsed;
    }
  }

  void setBilling(BillingPeriod period) {
    billingPeriod.value = period;
  }

  void selectSubject(SubjectId id) {
    selectedSingleSubject.value = id;
  }

  Future<void> buyFull() async {
    await _buy(
      plan: SubscriptionPlan.full,
      subject: null,
    );
  }

  Future<void> buySingle() async {
    await _buy(
      plan: SubscriptionPlan.singleSubject,
      subject: selectedSingleSubject.value,
    );
  }

  Future<void> _buy({
    required SubscriptionPlan plan,
    required SubjectId? subject,
  }) async {
    isPurchasing.value = true;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 700));
      await _subscription.activatePlan(
        plan: plan,
        period: billingPeriod.value,
        singleSubjectId: subject,
      );
      SnackbarHelper.showSuccess(
        'store_purchase_success'.tr,
        title: plan.labelKey.tr,
      );
      Get.back();
    } finally {
      isPurchasing.value = false;
    }
  }

  String priceLabel(PlanPricing pricing) {
    final base = pricing.price(billingPeriod.value);
    final finalPrice = _subscription.discountedPrice(base);
    final suffix = billingPeriod.value == BillingPeriod.yearly
        ? 'store_per_year'.tr
        : 'store_per_month'.tr;
    final text = finalPrice == finalPrice.roundToDouble()
        ? finalPrice.toStringAsFixed(0)
        : finalPrice.toStringAsFixed(2);
    return '$text AZN$suffix';
  }
}
