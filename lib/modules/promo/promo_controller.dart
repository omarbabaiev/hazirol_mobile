import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/modules/promo/promo_models.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';

class PromoController extends GetxController {
  final SubscriptionService _subscription = Get.find<SubscriptionService>();
  final codeController = TextEditingController();
  final isApplying = false.obs;
  final codes = <PromoCode>[].obs;

  @override
  void onInit() {
    super.onInit();
    codes.assignAll(PromoMockData.items);
  }

  @override
  void onClose() {
    codeController.dispose();
    super.onClose();
  }

  List<PromoCode> get activeCodes =>
      codes.where((c) => c.status == PromoStatus.active).toList();

  List<PromoCode> get oldCodes =>
      codes.where((c) => c.status == PromoStatus.expired).toList();

  Future<void> applyCode() async {
    final raw = codeController.text.trim().toUpperCase();
    if (raw.isEmpty) {
      SnackbarHelper.showError('promo_error_empty'.tr);
      return;
    }

    if (codes.any((c) => c.code == raw)) {
      SnackbarHelper.showError('promo_error_already_used'.tr);
      return;
    }

    final known = PromoCatalog.known[raw];
    if (known == null) {
      SnackbarHelper.showError('promo_error_invalid'.tr);
      return;
    }

    isApplying.value = true;
    await Future<void>.delayed(const Duration(milliseconds: 600));

    switch (known.type) {
      case PromoRewardType.trialDays:
        await _subscription.applyTrialPromo(code: raw, days: known.value);
      case PromoRewardType.discountPercent:
        await _subscription.applyDiscountPromo(
          code: raw,
          percent: known.value.toDouble(),
        );
      case PromoRewardType.yearlyDiscount:
        await _subscription.applyDiscountPromo(
          code: raw,
          percent: known.value.toDouble(),
        );
    }

    codes.insert(
      0,
      PromoCode(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        code: raw,
        rewardType: known.type,
        rewardValue: known.value,
        appliedAt: DateTime.now(),
        status: PromoStatus.active,
      ),
    );

    codeController.clear();
    isApplying.value = false;

    SnackbarHelper.showSuccess(
      'promo_applied_success'.trParams({'code': raw}),
      title: 'promo_title'.tr,
    );
  }

  void onCodeTap(PromoCode code) {
    SnackbarHelper.showInfo(
      code.code,
      '${code.rewardLabel} · ${code.formattedDate}',
    );
  }
}
