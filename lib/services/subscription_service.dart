import 'package:get/get.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/billing_models.dart';
import 'package:hazirol_mobile/data/models/entitlement_models.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/data/repositories/billing_repository.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/catalog_service.dart';

/// Plan, limits, store and promo codes (`/entitlements/*`, `/billing/*`).
///
/// Access to individual topics / quizzes / explanations is decided by the
/// backend (`accessible` + `paywall` on catalog and result objects).
class SubscriptionService extends GetxService {
  SubscriptionService(this._auth, this._billing);

  final AuthService _auth;
  final BillingRepository _billing;

  final access = const EntitlementSummary().obs;
  final subscription = Rxn<BillingSubscription>();
  final storefront = Rxn<Storefront>();
  final owned = const OwnedItems().obs;
  final promos = const MyPromoCodes().obs;
  final coinWallet = const CoinWallet().obs;
  final isStoreLoading = false.obs;

  bool get _canUseRemote => _auth.hasAccount;

  PlanTier get tier => access.value.tier;

  SubscriptionPlan get plan => SubscriptionPlanX.fromTier(tier);

  bool get isPaid => tier.isPaid;

  bool get isFull => tier == PlanTier.full;

  String? get planSubjectId => access.value.planSubjectId;

  DateTime? get expiresAt =>
      subscription.value?.accessUntil ?? access.value.planExpiresAt;

  BillingPeriod? get billingPeriod {
    final period = subscription.value?.period;
    if (period == null) return null;
    return period == 'YEARLY' ? BillingPeriod.yearly : BillingPeriod.monthly;
  }

  String get planBadgeLabelKey => plan.shortLabelKey;

  ActiveDiscount? get activeDiscount => storefront.value?.activeDiscount;

  PromoRedemption? get activeTrial {
    for (final p in promos.value.active) {
      if (p.isTrial) return p;
    }
    return null;
  }

  LimitUsage? usage(String limitType) => access.value.usage(limitType);

  Future<void> syncRemote() async {
    if (!_canUseRemote) return;
    await Future.wait([
      _guard(() async => access.value = await _billing.getAccess()),
      _guard(() async => subscription.value = await _billing.getSubscription()),
      _guard(() async => promos.value = await _billing.getMyPromoCodes()),
      _guard(() async => coinWallet.value = await _billing.getCoinWallet()),
    ]);
  }

  Future<Storefront?> loadStore({bool force = false}) async {
    if (!_canUseRemote) return null;
    if (storefront.value != null && !force) return storefront.value;
    isStoreLoading.value = true;
    try {
      storefront.value = await _billing.getStore();
      owned.value = await _billing.getPurchases();
    } finally {
      isStoreLoading.value = false;
    }
    return storefront.value;
  }

  Future<PromoRedemption> redeemPromo(String code) async {
    final result = await _billing.redeemPromo(code.trim());
    await _afterEntitlementChange();
    return result;
  }

  Future<PromoQuote> quotePromo({
    required String code,
    required String productCode,
  }) {
    return _billing.quotePromo(code: code.trim(), productCode: productCode);
  }

  Future<CancelSubscriptionResult> cancelSubscription() async {
    final result = await _billing.cancelSubscription();
    await syncRemote();
    return result;
  }

  Future<void> changeSubject(String subjectId) async {
    subscription.value = await _billing.changeSubject(subjectId);
    await _afterEntitlementChange();
  }

  /// Confirms a completed App Store / Play purchase with the backend.
  Future<PurchaseResult> confirmPurchase({
    required String store,
    required String productId,
    required String token,
    String? subjectId,
    String? topicId,
    String? promoCode,
  }) async {
    final result = await _billing.confirmPurchase(
      store: store,
      productId: productId,
      token: token,
      subjectId: subjectId,
      topicId: topicId,
      promoCode: promoCode,
    );
    await _afterEntitlementChange();
    return result;
  }

  Future<List<BillingPayment>> loadPayments({int page = 0, int size = 20}) =>
      _billing.getPayments(page: page, size: size);

  Future<ReferralInfo?> loadReferral() => _billing.getReferral();

  Future<CoinWallet> loadCoinWallet() async {
    final wallet = await _billing.getCoinWallet();
    coinWallet.value = wallet;
    return wallet;
  }

  Future<List<CoinTransaction>> loadCoinTransactions({
    int page = 0,
    int size = 20,
  }) =>
      _billing.getCoinTransactions(page: page, size: size);

  double discountedPrice(double base) {
    final pct = activeDiscount?.discountPct ?? 0;
    if (pct <= 0) return base;
    return base * (1 - pct / 100);
  }

  Future<void> reset() async {
    access.value = const EntitlementSummary();
    subscription.value = null;
    storefront.value = null;
    owned.value = const OwnedItems();
    promos.value = const MyPromoCodes();
    coinWallet.value = const CoinWallet();
  }

  Future<void> _afterEntitlementChange() async {
    if (Get.isRegistered<CatalogService>()) {
      Get.find<CatalogService>().invalidate();
    }
    storefront.value = null;
    await syncRemote();
  }

  Future<void> _guard(Future<void> Function() body) async {
    try {
      await body();
    } on ApiException {
      // Keep last known state.
    } catch (_) {}
  }
}
