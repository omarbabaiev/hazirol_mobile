import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/billing_models.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';

class PromoController extends GetxController {
  final SubscriptionService _subscription = Get.find<SubscriptionService>();
  final AuthService _auth = Get.find<AuthService>();
  final codeController = TextEditingController();
  final isApplying = false.obs;
  final isLoading = false.obs;

  bool get hasAccount => _auth.hasAccount;

  List<PromoRedemption> get activeCodes => _subscription.promos.value.active;

  List<PromoRedemption> get oldCodes => _subscription.promos.value.old;

  @override
  void onInit() {
    super.onInit();
    refreshCodes();
  }

  @override
  void onClose() {
    codeController.dispose();
    super.onClose();
  }

  Future<void> refreshCodes() async {
    if (!hasAccount) return;
    isLoading.value = true;
    try {
      await _subscription.syncRemote();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> applyCode() async {
    final raw = codeController.text.trim().toUpperCase();
    if (raw.isEmpty) {
      SnackbarHelper.showError('promo_error_empty'.tr);
      return;
    }
    if (!hasAccount) {
      SnackbarHelper.showError('promo_guest'.tr);
      return;
    }

    isApplying.value = true;
    try {
      final result = await _subscription.redeemPromo(raw);
      codeController.clear();
      final reward = rewardLabel(result);
      final ends = endLabel(result);
      SnackbarHelper.showSuccess(
        [
          'promo_applied_success'.trParams({'code': result.code}),
          if (reward.isNotEmpty) reward,
          if (ends != null) ends,
        ].join(' · '),
        title: 'promo_title'.tr,
      );
    } on ApiException catch (e) {
      SnackbarHelper.showError(
        e.message.isNotEmpty ? e.message : 'promo_error_invalid'.tr,
      );
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isApplying.value = false;
    }
  }

  void onCodeTap(PromoRedemption code) {
    final parts = <String>[
      rewardLabel(code),
      endLabel(code) ?? statusLabel(code),
      if (code.redeemedAt != null) formatDate(code.redeemedAt!),
    ].where((s) => s.isNotEmpty);
    SnackbarHelper.showInfo(code.code, parts.join(' · '));
  }

  String rewardLabel(PromoRedemption code) {
    if (code.type == 'COIN_BONUS') return 'promo_coin_bonus'.tr;
    if (code.isTrial && (code.trialDays ?? 0) > 0) {
      return 'promo_trial_days'.trParams({'days': '${code.trialDays}'});
    }
    if ((code.discountPct ?? 0) > 0) {
      return 'promo_discount'.trParams({'pct': '${code.discountPct}'});
    }
    return '';
  }

  String? endLabel(PromoRedemption code) {
    if (code.isActive && (code.daysLeft ?? 0) > 0) {
      return 'promo_days_left'.trParams({'days': '${code.daysLeft}'});
    }
    final ends = code.effectEndsAt;
    if (ends != null) {
      return 'promo_ends'.trParams({'date': formatDate(ends)});
    }
    return null;
  }

  String statusLabel(PromoRedemption code) => switch (code.status) {
        'USED' => 'promo_status_used'.tr,
        'EXPIRED' => 'promo_status_expired'.tr,
        _ => '',
      };

  String formatDate(DateTime date) {
    final local = date.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    return '$d.$m.${local.year}';
  }
}
