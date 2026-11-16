import 'package:hazirol_mobile/data/models/entitlement_models.dart';
import 'package:hazirol_mobile/data/models/json_read.dart';

Map<String, String> _stringMap(Object? v) {
  final map = jMap(v);
  if (map == null) return const {};
  return {
    for (final e in map.entries)
      if (e.value != null) e.key: e.value.toString(),
  };
}

/// `SubscriptionOffer`.
class SubscriptionOffer {
  final String code;
  final PlanTier tier;

  /// MONTHLY | YEARLY
  final String period;
  final double price;
  final double? monthlyEquivalent;
  final int? savingPct;
  final bool bestValue;
  final bool current;
  final Map<String, String> storeProductIds;

  const SubscriptionOffer({
    required this.code,
    required this.tier,
    required this.period,
    required this.price,
    this.monthlyEquivalent,
    this.savingPct,
    this.bestValue = false,
    this.current = false,
    this.storeProductIds = const {},
  });

  factory SubscriptionOffer.fromJson(Map<String, dynamic> json) =>
      SubscriptionOffer(
        code: jStr(json['code']) ?? '',
        tier: PlanTier.fromApi(json['tier']),
        period: jStr(json['period']) ?? 'MONTHLY',
        price: jDouble(json['price']),
        monthlyEquivalent: jDoubleOrNull(json['monthlyEquivalent']),
        savingPct: jIntOrNull(json['savingPct']),
        bestValue: jBool(json['bestValue']),
        current: jBool(json['current']),
        storeProductIds: _stringMap(json['storeProductIds']),
      );

  bool get isYearly => period == 'YEARLY';
}

/// `ItemOffer` (mock packs / topic quiz packages).
class ItemOffer {
  final String code;
  final double price;
  final int units;
  final double? unitPrice;
  final int? savingPct;
  final bool includedInPlan;
  final Map<String, String> storeProductIds;

  const ItemOffer({
    required this.code,
    required this.price,
    required this.units,
    this.unitPrice,
    this.savingPct,
    this.includedInPlan = false,
    this.storeProductIds = const {},
  });

  factory ItemOffer.fromJson(Map<String, dynamic> json) => ItemOffer(
        code: jStr(json['code']) ?? '',
        price: jDouble(json['price']),
        units: jInt(json['units'], 1),
        unitPrice: jDoubleOrNull(json['unitPrice']),
        savingPct: jIntOrNull(json['savingPct']),
        includedInPlan: jBool(json['includedInPlan']),
        storeProductIds: _stringMap(json['storeProductIds']),
      );
}

class BundleComparison {
  final int subjects;
  final double allSingleSubjects;

  /// Deprecated by the API. Kept so older payloads still parse.
  final double threeSingleSubjects;
  final double fullPlan;
  final double monthlySaving;
  final int savingPct;

  const BundleComparison({
    this.subjects = 0,
    this.allSingleSubjects = 0,
    this.threeSingleSubjects = 0,
    required this.fullPlan,
    required this.monthlySaving,
    required this.savingPct,
  });

  factory BundleComparison.fromJson(Map<String, dynamic> json) =>
      BundleComparison(
        subjects: jInt(json['subjects']),
        allSingleSubjects: jDouble(json['allSingleSubjects']),
        threeSingleSubjects: jDouble(json['threeSingleSubjects']),
        fullPlan: jDouble(json['fullPlan']),
        monthlySaving: jDouble(json['monthlySaving']),
        savingPct: jInt(json['savingPct']),
      );
}

class ActiveDiscount {
  final String code;
  final int discountPct;
  final DateTime? endsAt;

  const ActiveDiscount({
    required this.code,
    required this.discountPct,
    this.endsAt,
  });

  factory ActiveDiscount.fromJson(Map<String, dynamic> json) => ActiveDiscount(
        code: jStr(json['code']) ?? '',
        discountPct: jInt(json['discountPct']),
        endsAt: jDate(json['endsAt']),
      );
}

/// `StorefrontView`.
class Storefront {
  final String? trackId;
  final String currency;
  final List<SubscriptionOffer> subscriptions;
  final List<ItemOffer> mocks;
  final List<ItemOffer> packages;
  final BundleComparison? bundle;
  final ActiveDiscount? activeDiscount;

  const Storefront({
    this.trackId,
    this.currency = 'AZN',
    this.subscriptions = const [],
    this.mocks = const [],
    this.packages = const [],
    this.bundle,
    this.activeDiscount,
  });

  factory Storefront.fromJson(Map<String, dynamic> json) => Storefront(
        trackId: jStr(json['trackId']),
        currency: jStr(json['currency']) ?? 'AZN',
        subscriptions: jList(json['subscriptions'], SubscriptionOffer.fromJson),
        mocks: jList(json['mocks'], ItemOffer.fromJson),
        packages: jList(json['packages'], ItemOffer.fromJson),
        bundle: jMap(json['bundle']) == null
            ? null
            : BundleComparison.fromJson(jMap(json['bundle'])!),
        activeDiscount: jMap(json['activeDiscount']) == null
            ? null
            : ActiveDiscount.fromJson(jMap(json['activeDiscount'])!),
      );

  SubscriptionOffer? subscription(String code) {
    for (final o in subscriptions) {
      if (o.code == code) return o;
    }
    return null;
  }
}

class SubscriptionChangeOption {
  final String target;

  /// IMMEDIATE | AT_PERIOD_END | NOT_ALLOWED
  final String timing;
  final DateTime? effectiveAt;
  final double? credit;
  final int? creditDays;

  const SubscriptionChangeOption({
    required this.target,
    required this.timing,
    this.effectiveAt,
    this.credit,
    this.creditDays,
  });

  factory SubscriptionChangeOption.fromJson(Map<String, dynamic> json) =>
      SubscriptionChangeOption(
        target: jStr(json['target']) ?? '',
        timing: jStr(json['timing']) ?? 'NOT_ALLOWED',
        effectiveAt: jDate(json['effectiveAt']),
        credit: jDoubleOrNull(json['credit']),
        creditDays: jIntOrNull(json['creditDays']),
      );
}

/// `SubscriptionView`.
class BillingSubscription {
  final String? subscriptionId;
  final String? trackId;
  final String? productCode;
  final PlanTier tier;
  final String? period;
  final String? subjectId;
  final String? store;

  /// ACTIVE | CANCELED | EXPIRED | REPLACED | REFUNDED
  final String? status;
  final bool autoRenew;
  final DateTime? renewsAt;
  final DateTime? accessUntil;
  final int paidPeriods;
  final String? pendingProductCode;
  final String? manageUrl;
  final PaywallDecision? subjectChange;
  final List<SubscriptionChangeOption> changeOptions;

  const BillingSubscription({
    this.subscriptionId,
    this.trackId,
    this.productCode,
    this.tier = PlanTier.free,
    this.period,
    this.subjectId,
    this.store,
    this.status,
    this.autoRenew = false,
    this.renewsAt,
    this.accessUntil,
    this.paidPeriods = 0,
    this.pendingProductCode,
    this.manageUrl,
    this.subjectChange,
    this.changeOptions = const [],
  });

  factory BillingSubscription.fromJson(Map<String, dynamic> json) =>
      BillingSubscription(
        subscriptionId: jStr(json['subscriptionId']),
        trackId: jStr(json['trackId']),
        productCode: jStr(json['productCode']),
        tier: PlanTier.fromApi(json['tier']),
        period: jStr(json['period']),
        subjectId: jStr(json['subjectId']),
        store: jStr(json['store']),
        status: jStr(json['status']),
        autoRenew: jBool(json['autoRenew']),
        renewsAt: jDate(json['renewsAt']),
        accessUntil: jDate(json['accessUntil']),
        paidPeriods: jInt(json['paidPeriods']),
        pendingProductCode: jStr(json['pendingProductCode']),
        manageUrl: jStr(json['manageUrl']),
        subjectChange: PaywallDecision.tryParse(json['subjectChange']),
        changeOptions:
            jList(json['changeOptions'], SubscriptionChangeOption.fromJson),
      );

  bool get isActive => status == 'ACTIVE' || status == 'CANCELED';
  bool get isYearly => period == 'YEARLY';
}

class RetentionOffer {
  final String type;
  final String? product;
  final String? promoCode;
  final int? discountPct;
  final DateTime? expiresAt;

  const RetentionOffer({
    required this.type,
    this.product,
    this.promoCode,
    this.discountPct,
    this.expiresAt,
  });

  factory RetentionOffer.fromJson(Map<String, dynamic> json) => RetentionOffer(
        type: jStr(json['type']) ?? '',
        product: jStr(json['product']),
        promoCode: jStr(json['promoCode']),
        discountPct: jIntOrNull(json['discountPct']),
        expiresAt: jDate(json['expiresAt']),
      );
}

/// `CancelView`.
class CancelSubscriptionResult {
  final bool canceled;
  final bool requiresStoreAction;
  final String? manageUrl;
  final DateTime? accessUntil;
  final List<RetentionOffer> retentionOffers;

  const CancelSubscriptionResult({
    required this.canceled,
    required this.requiresStoreAction,
    this.manageUrl,
    this.accessUntil,
    this.retentionOffers = const [],
  });

  factory CancelSubscriptionResult.fromJson(Map<String, dynamic> json) =>
      CancelSubscriptionResult(
        canceled: jBool(json['canceled']),
        requiresStoreAction: jBool(json['requiresStoreAction']),
        manageUrl: jStr(json['manageUrl']),
        accessUntil: jDate(json['accessUntil']),
        retentionOffers:
            jList(json['retentionOffers'], RetentionOffer.fromJson),
      );
}

class OwnedItem {
  final String type;
  final String? topicId;
  final int? remainingCredits;
  final DateTime? acquiredAt;

  const OwnedItem({
    required this.type,
    this.topicId,
    this.remainingCredits,
    this.acquiredAt,
  });

  factory OwnedItem.fromJson(Map<String, dynamic> json) => OwnedItem(
        type: jStr(json['type']) ?? '',
        topicId: jStr(json['topicId']),
        remainingCredits: jIntOrNull(json['remainingCredits']),
        acquiredAt: jDate(json['acquiredAt']),
      );
}

/// `OwnedItemsView`.
class OwnedItems {
  final List<OwnedItem> items;
  final int subjectMockCredits;
  final int generalMockCredits;
  final bool ownsAllGeneralMocks;

  const OwnedItems({
    this.items = const [],
    this.subjectMockCredits = 0,
    this.generalMockCredits = 0,
    this.ownsAllGeneralMocks = false,
  });

  factory OwnedItems.fromJson(Map<String, dynamic> json) => OwnedItems(
        items: jList(json['items'], OwnedItem.fromJson),
        subjectMockCredits: jInt(json['subjectMockCredits']),
        generalMockCredits: jInt(json['generalMockCredits']),
        ownsAllGeneralMocks: jBool(json['ownsAllGeneralMocks']),
      );
}

/// `PaymentView`.
class BillingPayment {
  final String paymentId;
  final String productCode;
  final String type;
  final String status;
  final String store;
  final double amount;
  final String currency;
  final String? promoCode;
  final int? discountPct;
  final DateTime? purchasedAt;

  const BillingPayment({
    required this.paymentId,
    required this.productCode,
    required this.type,
    required this.status,
    required this.store,
    required this.amount,
    required this.currency,
    this.promoCode,
    this.discountPct,
    this.purchasedAt,
  });

  factory BillingPayment.fromJson(Map<String, dynamic> json) => BillingPayment(
        paymentId: jStr(json['paymentId']) ?? '',
        productCode: jStr(json['productCode']) ?? '',
        type: jStr(json['type']) ?? '',
        status: jStr(json['status']) ?? '',
        store: jStr(json['store']) ?? '',
        amount: jDouble(json['amount']),
        currency: jStr(json['currency']) ?? 'AZN',
        promoCode: jStr(json['promoCode']),
        discountPct: jIntOrNull(json['discountPct']),
        purchasedAt: jDate(json['purchasedAt']),
      );
}

/// `RedemptionView`.
class PromoRedemption {
  final String code;

  /// WELCOME_DISCOUNT | FREE_TRIAL | SEASONAL_DISCOUNT | …
  final String type;

  /// ANY_SUBSCRIPTION | YEARLY_SUBSCRIPTION | MONTHLY_SUBSCRIPTION | ONE_TIME | ANY
  final String scope;

  /// ACTIVE | USED | EXPIRED
  final String status;
  final int? discountPct;
  final int? trialDays;
  final DateTime? redeemedAt;
  final DateTime? effectEndsAt;
  final int? daysLeft;

  const PromoRedemption({
    required this.code,
    required this.type,
    required this.scope,
    required this.status,
    this.discountPct,
    this.trialDays,
    this.redeemedAt,
    this.effectEndsAt,
    this.daysLeft,
  });

  factory PromoRedemption.fromJson(Map<String, dynamic> json) =>
      PromoRedemption(
        code: jStr(json['code']) ?? '',
        type: jStr(json['type']) ?? '',
        scope: jStr(json['scope']) ?? 'ANY',
        status: jStr(json['status']) ?? 'ACTIVE',
        discountPct: jIntOrNull(json['discountPct']),
        trialDays: jIntOrNull(json['trialDays']),
        redeemedAt: jDate(json['redeemedAt']),
        effectEndsAt: jDate(json['effectEndsAt']),
        daysLeft: jIntOrNull(json['daysLeft']),
      );

  bool get isTrial => type == 'FREE_TRIAL' || (trialDays ?? 0) > 0;
  bool get isActive => status == 'ACTIVE';
}

/// `MyPromoCodesView`.
class MyPromoCodes {
  final List<PromoRedemption> active;
  final List<PromoRedemption> old;

  const MyPromoCodes({this.active = const [], this.old = const []});

  factory MyPromoCodes.fromJson(Map<String, dynamic> json) => MyPromoCodes(
        active: jList(json['active'], PromoRedemption.fromJson),
        old: jList(json['old'], PromoRedemption.fromJson),
      );
}

/// `PromoQuoteView`.
class PromoQuote {
  final String code;
  final String productCode;
  final bool valid;
  final String? rejection;
  final double? price;
  final int? discountPct;
  final double? finalPrice;
  final Map<String, String> storeOfferIds;

  const PromoQuote({
    required this.code,
    required this.productCode,
    required this.valid,
    this.rejection,
    this.price,
    this.discountPct,
    this.finalPrice,
    this.storeOfferIds = const {},
  });

  factory PromoQuote.fromJson(Map<String, dynamic> json) => PromoQuote(
        code: jStr(json['code']) ?? '',
        productCode: jStr(json['productCode']) ?? '',
        valid: jBool(json['valid']),
        rejection: jStr(json['rejection']),
        price: jDoubleOrNull(json['price']),
        discountPct: jIntOrNull(json['discountPct']),
        finalPrice: jDoubleOrNull(json['finalPrice']),
        storeOfferIds: _stringMap(json['storeOfferIds']),
      );
}

/// `PurchaseResultView`.
class PurchaseResult {
  final String? paymentId;
  final String? productCode;
  final String? type;
  final bool alreadyProcessed;
  final DateTime? accessUntil;

  const PurchaseResult({
    this.paymentId,
    this.productCode,
    this.type,
    this.alreadyProcessed = false,
    this.accessUntil,
  });

  factory PurchaseResult.fromJson(Map<String, dynamic> json) => PurchaseResult(
        paymentId: jStr(json['paymentId']),
        productCode: jStr(json['productCode']),
        type: jStr(json['type']),
        alreadyProcessed: jBool(json['alreadyProcessed']),
        accessUntil: jDate(json['accessUntil']),
      );
}

/// `ReferralView`.
class ReferralInfo {
  final String code;
  final int rewardCoins;
  final int invited;
  final int rewarded;
  final int rewardsRemaining;

  const ReferralInfo({
    required this.code,
    required this.rewardCoins,
    required this.invited,
    required this.rewarded,
    required this.rewardsRemaining,
  });

  factory ReferralInfo.fromJson(Map<String, dynamic> json) => ReferralInfo(
        code: jStr(json['code']) ?? '',
        rewardCoins: jInt(json['rewardCoins']),
        invited: jInt(json['invited']),
        rewarded: jInt(json['rewarded']),
        rewardsRemaining: jInt(json['rewardsRemaining']),
      );
}

/// Server-authoritative wallet state. Coins are rewards, not money and are
/// only spendable on eligible mock-exam attempts.
class CoinWallet {
  final int balance;
  final int walletCap;
  final bool nearWalletCap;
  final int xpCoinsThisMonth;
  final int monthlyXpCoinCap;
  final int xpToNextCoin;
  final int subjectMockCost;
  final int generalMockCost;

  const CoinWallet({
    this.balance = 0,
    this.walletCap = 0,
    this.nearWalletCap = false,
    this.xpCoinsThisMonth = 0,
    this.monthlyXpCoinCap = 0,
    this.xpToNextCoin = 0,
    this.subjectMockCost = 0,
    this.generalMockCost = 0,
  });

  factory CoinWallet.fromJson(Map<String, dynamic> json) => CoinWallet(
        balance: jInt(json['balance']),
        walletCap: jInt(json['walletCap']),
        nearWalletCap: jBool(json['nearWalletCap']),
        xpCoinsThisMonth: jInt(json['xpCoinsThisMonth']),
        monthlyXpCoinCap: jInt(json['monthlyXpCoinCap']),
        xpToNextCoin: jInt(json['xpToNextCoin']),
        subjectMockCost: jInt(json['subjectMockCost']),
        generalMockCost: jInt(json['generalMockCost']),
      );

  double get fillRatio {
    if (walletCap <= 0) return 0;
    return (balance / walletCap).clamp(0.0, 1.0);
  }

  double get monthlyXpRatio {
    if (monthlyXpCoinCap <= 0) return 0;
    return (xpCoinsThisMonth / monthlyXpCoinCap).clamp(0.0, 1.0);
  }
}

/// One immutable server-recorded coin movement, newest first.
class CoinTransaction {
  final String id;
  final String source;
  final int amount;
  final int balanceAfter;
  final String? referenceKey;
  final String? note;
  final DateTime? occurredAt;

  const CoinTransaction({
    required this.id,
    required this.source,
    required this.amount,
    required this.balanceAfter,
    this.referenceKey,
    this.note,
    this.occurredAt,
  });

  factory CoinTransaction.fromJson(Map<String, dynamic> json) =>
      CoinTransaction(
        id: jStr(json['id']) ?? '',
        source: jStr(json['source']) ?? 'ADMIN',
        amount: jInt(json['amount']),
        balanceAfter: jInt(json['balanceAfter']),
        referenceKey: jStr(json['referenceKey']),
        note: jStr(json['note']),
        occurredAt: jDate(json['occurredAt']),
      );
}
