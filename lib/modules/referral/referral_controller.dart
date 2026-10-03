import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/billing_models.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';

class ReferralController extends GetxController {
  final SubscriptionService _subscription = Get.find<SubscriptionService>();
  final AuthService _auth = Get.find<AuthService>();

  final referral = Rxn<ReferralInfo>();
  final isLoading = false.obs;
  final loadError = false.obs;

  bool get hasAccount => _auth.hasAccount;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    if (!hasAccount) return;
    isLoading.value = true;
    loadError.value = false;
    try {
      referral.value = await _subscription.loadReferral();
    } on ApiException catch (e) {
      loadError.value = referral.value == null;
      if (referral.value != null) SnackbarHelper.showError(e.message);
    } catch (_) {
      loadError.value = referral.value == null;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> copyCode() async {
    final code = referral.value?.code ?? '';
    if (code.isEmpty) return;
    HapticHelper.light();
    await Clipboard.setData(ClipboardData(text: code));
    SnackbarHelper.showSuccess('referral_copied'.tr);
  }
}
