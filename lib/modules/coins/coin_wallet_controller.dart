import 'package:get/get.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/billing_models.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';

class CoinWalletController extends GetxController {
  CoinWalletController({
    SubscriptionService? subscription,
    AuthService? auth,
  })  : _subscription = subscription ?? Get.find<SubscriptionService>(),
        _auth = auth ?? Get.find<AuthService>();

  final SubscriptionService _subscription;
  final AuthService _auth;

  final transactions = <CoinTransaction>[].obs;
  final isLoading = false.obs;
  final isLoadingMore = false.obs;
  final loadError = false.obs;
  final hasMore = true.obs;

  int _page = 0;
  static const _pageSize = 20;

  bool get hasAccount => _auth.hasAccount;

  CoinWallet get wallet => _subscription.coinWallet.value;

  @override
  void onInit() {
    super.onInit();
    refreshWallet();
  }

  Future<void> refreshWallet() async {
    if (!hasAccount) return;
    isLoading.value = true;
    loadError.value = false;
    _page = 0;
    hasMore.value = true;
    try {
      final values = await Future.wait([
        _subscription.loadCoinWallet(),
        _subscription.loadCoinTransactions(page: 0, size: _pageSize),
      ]);
      transactions.assignAll(values[1] as List<CoinTransaction>);
      hasMore.value = transactions.length == _pageSize;
    } on ApiException catch (e) {
      loadError.value = transactions.isEmpty;
      if (transactions.isNotEmpty) SnackbarHelper.showError(e.message);
    } catch (_) {
      loadError.value = transactions.isEmpty;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMore() async {
    if (!hasAccount || !hasMore.value || isLoadingMore.value) return;
    isLoadingMore.value = true;
    try {
      final next = await _subscription.loadCoinTransactions(
        page: _page + 1,
        size: _pageSize,
      );
      _page++;
      transactions.addAll(next);
      hasMore.value = next.length == _pageSize;
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isLoadingMore.value = false;
    }
  }

  String formatDate(DateTime? date) {
    if (date == null) return '';
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day.$month.${local.year} · $hour:$minute';
  }
}
