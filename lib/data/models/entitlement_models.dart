import 'package:hazirol_mobile/data/models/json_read.dart';

/// Backend product codes (`ProductCode`).
abstract class ProductCodes {
  static const singleSubjectMonthly = 'SINGLE_SUBJECT_MONTHLY';
  static const singleSubjectYearly = 'SINGLE_SUBJECT_YEARLY';
  static const fullMonthly = 'FULL_MONTHLY';
  static const fullYearly = 'FULL_YEARLY';
  static const subjectMockSingle = 'SUBJECT_MOCK_SINGLE';
  static const subjectMockPack5 = 'SUBJECT_MOCK_PACK_5';
  static const subjectMockPack10 = 'SUBJECT_MOCK_PACK_10';
  static const generalMockSingle = 'GENERAL_MOCK_SINGLE';
  static const generalMockPack3 = 'GENERAL_MOCK_PACK_3';
  static const generalMockAll15 = 'GENERAL_MOCK_ALL_15';
  static const topicQuizSet = 'TOPIC_QUIZ_SET';
}

/// `Tier`: FREE | SINGLE_SUBJECT | FULL.
enum PlanTier {
  free,
  singleSubject,
  full;

  static PlanTier fromApi(Object? value) {
    switch (value?.toString().toUpperCase()) {
      case 'SINGLE_SUBJECT':
        return PlanTier.singleSubject;
      case 'FULL':
        return PlanTier.full;
      default:
        return PlanTier.free;
    }
  }

  String get api => switch (this) {
        PlanTier.free => 'FREE',
        PlanTier.singleSubject => 'SINGLE_SUBJECT',
        PlanTier.full => 'FULL',
      };

  bool get isPaid => this != PlanTier.free;
}

class PaywallOffer {
  final String code;
  final double price;
  final String currency;
  final bool primary;

  const PaywallOffer({
    required this.code,
    required this.price,
    required this.currency,
    required this.primary,
  });

  factory PaywallOffer.fromJson(Map<String, dynamic> json) => PaywallOffer(
        code: jStr(json['code']) ?? '',
        price: jDouble(json['price']),
        currency: jStr(json['currency']) ?? 'AZN',
        primary: jBool(json['primary']),
      );
}

class LimitUsage {
  final String? trackId;
  final String limitType;
  final String? periodKey;
  final int used;
  final int allowance;
  final int remaining;

  const LimitUsage({
    this.trackId,
    required this.limitType,
    this.periodKey,
    required this.used,
    required this.allowance,
    required this.remaining,
  });

  factory LimitUsage.fromJson(Map<String, dynamic> json) {
    final used = jInt(json['used']);
    final allowance = jInt(json['allowance']);
    final remaining = jIntOrNull(json['remaining']) ??
        (jBool(json['exhausted']) ? 0 : (allowance - used).clamp(0, allowance));
    return LimitUsage(
      trackId: jStr(json['trackId']),
      limitType: jStr(json['limitType']) ?? jStr(json['type']) ?? '',
      periodKey: jStr(json['periodKey']),
      used: used,
      allowance: allowance,
      remaining: remaining,
    );
  }
}

/// `EntitlementDecisionResponse` / `EntitlementDecision`.
class PaywallDecision {
  final bool allowed;

  /// e.g. TOPIC_LOCKED, SUBJECT_NOT_IN_PLAN, MONTHLY_LIMIT_REACHED…
  final String? reason;
  final List<PaywallOffer> offers;
  final int? cap;
  final LimitUsage? usage;
  final String? credit;

  /// Cost of a single mock-exam attempt when it may be opened with coins.
  /// Null means this content is not eligible for a coin attempt.
  final int? coinCost;
  final bool denied;

  const PaywallDecision({
    required this.allowed,
    this.reason,
    this.offers = const [],
    this.cap,
    this.usage,
    this.credit,
    this.coinCost,
    this.denied = false,
  });

  static PaywallDecision? tryParse(Object? json) {
    final map = jMap(json);
    return map == null ? null : PaywallDecision.fromJson(map);
  }

  factory PaywallDecision.fromJson(Map<String, dynamic> json) =>
      PaywallDecision(
        allowed: jBool(json['allowed'], true),
        reason: jStr(json['reason']),
        offers: jList(json['offers'], PaywallOffer.fromJson),
        cap: jIntOrNull(json['cap']),
        usage: jMap(json['usage']) == null
            ? null
            : LimitUsage.fromJson(jMap(json['usage'])!),
        credit: jStr(json['credit']),
        coinCost: jIntOrNull(json['coinCost']),
        denied: jBool(json['denied']),
      );

  PaywallOffer? get primaryOffer {
    for (final offer in offers) {
      if (offer.primary) return offer;
    }
    return offers.isEmpty ? null : offers.first;
  }
}

/// `GET /entitlements/access`.
class EntitlementSummary {
  final String? trackId;
  final PlanTier tier;
  final String? planSubjectId;
  final DateTime? planExpiresAt;
  final bool ownsAllGeneralMocks;
  final int subjectMockCredits;
  final int generalMockCredits;
  final List<String> ownedTopicQuizSets;
  final List<LimitUsage> usages;

  const EntitlementSummary({
    this.trackId,
    this.tier = PlanTier.free,
    this.planSubjectId,
    this.planExpiresAt,
    this.ownsAllGeneralMocks = false,
    this.subjectMockCredits = 0,
    this.generalMockCredits = 0,
    this.ownedTopicQuizSets = const [],
    this.usages = const [],
  });

  factory EntitlementSummary.fromJson(Map<String, dynamic> json) =>
      EntitlementSummary(
        trackId: jStr(json['trackId']),
        tier: PlanTier.fromApi(json['tier']),
        planSubjectId: jStr(json['planSubjectId']),
        planExpiresAt: jDate(json['planExpiresAt']),
        ownsAllGeneralMocks: jBool(json['ownsAllGeneralMocks']),
        subjectMockCredits: jInt(json['subjectMockCredits']),
        generalMockCredits: jInt(json['generalMockCredits']),
        ownedTopicQuizSets: jStrings(json['ownedTopicQuizSets']),
        usages: jList(json['usages'], LimitUsage.fromJson),
      );

  LimitUsage? usage(String limitType) {
    for (final u in usages) {
      if (u.limitType == limitType) return u;
    }
    return null;
  }
}
