import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/billing_models.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/modules/store/store_controller.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';

class PaymentsController extends GetxController {
  static const _pageSize = 20;

  final SubscriptionService _subscription = Get.find<SubscriptionService>();
  final AuthService _auth = Get.find<AuthService>();
  final scrollController = ScrollController();

  final payments = <BillingPayment>[].obs;
  final isLoading = false.obs;
  final isLoadingMore = false.obs;
  final hasMore = true.obs;
  final loadError = false.obs;

  int _page = 0;

  bool get hasAccount => _auth.hasAccount;

  @override
  void onInit() {
    super.onInit();
    scrollController.addListener(_onScroll);
    load();
  }

  @override
  void onClose() {
    scrollController.dispose();
    super.onClose();
  }

  Future<void> load() async {
    if (!hasAccount) return;
    isLoading.value = true;
    loadError.value = false;
    try {
      final first = await _subscription.loadPayments(size: _pageSize);
      _page = 0;
      payments.assignAll(first);
      hasMore.value = first.length >= _pageSize;
    } on ApiException catch (e) {
      loadError.value = payments.isEmpty;
      if (payments.isNotEmpty) SnackbarHelper.showError(e.message);
    } catch (_) {
      loadError.value = payments.isEmpty;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMore() async {
    if (!hasAccount || isLoading.value || isLoadingMore.value) return;
    if (!hasMore.value) return;
    isLoadingMore.value = true;
    try {
      final next = await _subscription.loadPayments(
        page: _page + 1,
        size: _pageSize,
      );
      _page++;
      payments.addAll(next);
      hasMore.value = next.length >= _pageSize;
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isLoadingMore.value = false;
    }
  }

  void _onScroll() {
    if (!scrollController.hasClients) return;
    final position = scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) loadMore();
  }

  String productName(BillingPayment p) => productLabel(p.productCode);

  String amountLabel(BillingPayment p) =>
      formatAzn(p.amount, currency: p.currency);

  String statusLabel(BillingPayment p) =>
      _enumLabel('payment_status', p.status);

  String storeLabel(BillingPayment p) => _enumLabel('payment_store', p.store);

  String typeLabel(BillingPayment p) => _enumLabel('payment_type', p.type);

  bool isRefunded(BillingPayment p) => p.status == 'REFUNDED';

  String formatDate(DateTime date) {
    final local = date.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    return '$d.$m.${local.year}';
  }

  String _enumLabel(String prefix, String value) {
    if (value.isEmpty) return '';
    final key = '${prefix}_$value';
    final tr = key.tr;
    return tr == key ? value : tr;
  }
}
