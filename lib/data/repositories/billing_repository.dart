import 'package:hazirol_mobile/core/constants/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/billing_models.dart';
import 'package:hazirol_mobile/data/models/entitlement_models.dart';
import 'package:hazirol_mobile/data/models/json_read.dart';

class BillingRepository {
  BillingRepository(this._client);

  final ApiClient _client;

  Future<EntitlementSummary> getAccess() async {
    final json = await _client.get(ApiConstants.entitlementAccess, auth: true);
    return json == null
        ? const EntitlementSummary()
        : EntitlementSummary.fromJson(json);
  }

  Future<Storefront> getStore() async {
    final json = await _client.get(ApiConstants.billingStore, auth: true);
    return json == null ? const Storefront() : Storefront.fromJson(json);
  }

  /// Null when the user has no subscription.
  Future<BillingSubscription?> getSubscription() async {
    final json =
        await _client.get(ApiConstants.billingSubscription, auth: true);
    return json == null ? null : BillingSubscription.fromJson(json);
  }

  Future<CancelSubscriptionResult> cancelSubscription() async {
    final json = await _client.post(
      ApiConstants.billingSubscriptionCancel,
      auth: true,
    );
    if (json == null) throw const ApiException(message: 'Boş cavab alındı');
    return CancelSubscriptionResult.fromJson(json);
  }

  Future<BillingSubscription?> changeSubject(String subjectId) async {
    final json = await _client.put(
      ApiConstants.billingSubscriptionSubject,
      auth: true,
      body: {'subjectId': subjectId},
    );
    return json == null ? null : BillingSubscription.fromJson(json);
  }

  Future<OwnedItems> getPurchases() async {
    final json = await _client.get(ApiConstants.billingPurchases, auth: true);
    return json == null ? const OwnedItems() : OwnedItems.fromJson(json);
  }

  /// Verifies an App Store / Play purchase token with the backend.
  Future<PurchaseResult> confirmPurchase({
    required String store,
    required String productId,
    required String token,
    String? subjectId,
    String? topicId,
    String? promoCode,
  }) async {
    final json = await _client.post(
      ApiConstants.billingPurchases,
      auth: true,
      body: {
        'store': store,
        'productId': productId,
        'token': token,
        if (subjectId != null) 'subjectId': subjectId,
        if (topicId != null) 'topicId': topicId,
        if (promoCode != null) 'promoCode': promoCode,
      },
    );
    return json == null
        ? const PurchaseResult()
        : PurchaseResult.fromJson(json);
  }

  Future<List<BillingPayment>> getPayments(
      {int page = 0, int size = 50}) async {
    final list = await _client.getList(
      ApiConstants.billingPayments,
      auth: true,
      query: {'page': '$page', 'size': '$size'},
    );
    return jList(list, BillingPayment.fromJson);
  }

  Future<ReferralInfo?> getReferral() async {
    final json = await _client.get(ApiConstants.billingReferral, auth: true);
    return json == null ? null : ReferralInfo.fromJson(json);
  }

  Future<CoinWallet> getCoinWallet() async {
    final json = await _client.get(ApiConstants.billingCoins, auth: true);
    return json == null ? const CoinWallet() : CoinWallet.fromJson(json);
  }

  Future<List<CoinTransaction>> getCoinTransactions({
    int page = 0,
    int size = 20,
  }) async {
    final list = await _client.getList(
      ApiConstants.billingCoinTransactions,
      auth: true,
      query: {'page': '$page', 'size': '$size'},
    );
    return jList(list, CoinTransaction.fromJson);
  }

  Future<PromoRedemption> redeemPromo(String code) async {
    final json = await _client.post(
      ApiConstants.promoRedeem,
      auth: true,
      body: {'code': code},
    );
    if (json == null) throw const ApiException(message: 'Boş cavab alındı');
    return PromoRedemption.fromJson(json);
  }

  Future<PromoQuote> quotePromo({
    required String code,
    required String productCode,
  }) async {
    final json = await _client.get(
      ApiConstants.promoQuote,
      auth: true,
      query: {'code': code, 'productCode': productCode},
    );
    if (json == null) throw const ApiException(message: 'Boş cavab alındı');
    return PromoQuote.fromJson(json);
  }

  Future<MyPromoCodes> getMyPromoCodes() async {
    final json = await _client.get(ApiConstants.promoMine, auth: true);
    return json == null ? const MyPromoCodes() : MyPromoCodes.fromJson(json);
  }
}
