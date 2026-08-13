/// MVP subscription plans — PDF §2.
enum SubscriptionPlan { free, singleSubject, full }

enum BillingPeriod { monthly, yearly }

enum SubjectId { logic, english, informatics }

enum PaywallReason {
  lockedTopic,
  subjectExamLimit,
  fullExamLimit,
  explanationLocked,
  upgradeToFull,
  yearlyPromo,
}

extension SubscriptionPlanX on SubscriptionPlan {
  String get labelKey => switch (this) {
        SubscriptionPlan.free => 'plan_free',
        SubscriptionPlan.singleSubject => 'plan_single',
        SubscriptionPlan.full => 'plan_full',
      };

  String get shortLabelKey => switch (this) {
        SubscriptionPlan.free => 'plan_free_short',
        SubscriptionPlan.singleSubject => 'plan_single_short',
        SubscriptionPlan.full => 'plan_full_short',
      };
}

extension SubjectIdX on SubjectId {
  String get storageValue => name;

  String get labelKey => switch (this) {
        SubjectId.logic => 'test_category_logic',
        SubjectId.english => 'home_subject_english',
        SubjectId.informatics => 'test_category_informatics',
      };

  static SubjectId? tryParse(String? raw) {
    if (raw == null) return null;
    for (final id in SubjectId.values) {
      if (id.name == raw) return id;
    }
    return null;
  }
}

class PlanPricing {
  final double monthlyAzn;
  final double yearlyAzn;

  const PlanPricing({required this.monthlyAzn, required this.yearlyAzn});

  double price(BillingPeriod period) =>
      period == BillingPeriod.yearly ? yearlyAzn : monthlyAzn;

  String formatted(BillingPeriod period) {
    final value = price(period);
    final text = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
    return '$text AZN';
  }

  static const single = PlanPricing(monthlyAzn: 5.99, yearlyAzn: 49.99);
  static const full = PlanPricing(monthlyAzn: 12.99, yearlyAzn: 109.99);
}

class OneTimePricing {
  static const subjectExam = 1.99;
  static const fullExam = 3.99;
  static const topicPack = 1.49;
  static const allFullExams = 34.99;
}

/// Free-plan limits from PDF §2.2.
abstract class FreeLimits {
  static const openTopicsPerSubject = 2;
  static const subjectExamsPerMonth = 2;
  static const fullExamDemoPerAccount = 1;
  static const explanationsPerTest = 5;
  static const mistakesArchiveCap = 50;
  static const mistakeReplayPerMonth = 1;
}

class SubscriptionState {
  final SubscriptionPlan plan;
  final BillingPeriod? billingPeriod;
  final SubjectId? singleSubjectId;
  final DateTime? expiresAt;
  final int subjectExamsUsedThisMonth;
  final String? usageMonthKey;
  final int fullExamDemosUsed;
  final List<String> purchasedTopicIds;
  final List<String> purchasedExamIds;
  final double? activeDiscountPercent;
  final String? activePromoCode;
  final int? trialDaysRemaining;

  const SubscriptionState({
    this.plan = SubscriptionPlan.free,
    this.billingPeriod,
    this.singleSubjectId,
    this.expiresAt,
    this.subjectExamsUsedThisMonth = 0,
    this.usageMonthKey,
    this.fullExamDemosUsed = 0,
    this.purchasedTopicIds = const [],
    this.purchasedExamIds = const [],
    this.activeDiscountPercent,
    this.activePromoCode,
    this.trialDaysRemaining,
  });

  factory SubscriptionState.initial() => const SubscriptionState();

  bool get isPaid =>
      plan == SubscriptionPlan.singleSubject || plan == SubscriptionPlan.full;

  bool get isFull => plan == SubscriptionPlan.full;

  bool get isExpired {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }

  SubscriptionPlan get effectivePlan => isExpired ? SubscriptionPlan.free : plan;

  SubscriptionState copyWith({
    SubscriptionPlan? plan,
    BillingPeriod? billingPeriod,
    SubjectId? singleSubjectId,
    DateTime? expiresAt,
    int? subjectExamsUsedThisMonth,
    String? usageMonthKey,
    int? fullExamDemosUsed,
    List<String>? purchasedTopicIds,
    List<String>? purchasedExamIds,
    double? activeDiscountPercent,
    String? activePromoCode,
    int? trialDaysRemaining,
    bool clearSingleSubject = false,
    bool clearExpiresAt = false,
    bool clearBilling = false,
    bool clearPromo = false,
  }) {
    return SubscriptionState(
      plan: plan ?? this.plan,
      billingPeriod: clearBilling ? null : (billingPeriod ?? this.billingPeriod),
      singleSubjectId: clearSingleSubject
          ? null
          : (singleSubjectId ?? this.singleSubjectId),
      expiresAt: clearExpiresAt ? null : (expiresAt ?? this.expiresAt),
      subjectExamsUsedThisMonth:
          subjectExamsUsedThisMonth ?? this.subjectExamsUsedThisMonth,
      usageMonthKey: usageMonthKey ?? this.usageMonthKey,
      fullExamDemosUsed: fullExamDemosUsed ?? this.fullExamDemosUsed,
      purchasedTopicIds: purchasedTopicIds ?? this.purchasedTopicIds,
      purchasedExamIds: purchasedExamIds ?? this.purchasedExamIds,
      activeDiscountPercent: clearPromo
          ? null
          : (activeDiscountPercent ?? this.activeDiscountPercent),
      activePromoCode:
          clearPromo ? null : (activePromoCode ?? this.activePromoCode),
      trialDaysRemaining:
          clearPromo ? null : (trialDaysRemaining ?? this.trialDaysRemaining),
    );
  }

  Map<String, dynamic> toJson() => {
        'plan': plan.name,
        'billingPeriod': billingPeriod?.name,
        'singleSubjectId': singleSubjectId?.name,
        'expiresAt': expiresAt?.toIso8601String(),
        'subjectExamsUsedThisMonth': subjectExamsUsedThisMonth,
        'usageMonthKey': usageMonthKey,
        'fullExamDemosUsed': fullExamDemosUsed,
        'purchasedTopicIds': purchasedTopicIds,
        'purchasedExamIds': purchasedExamIds,
        'activeDiscountPercent': activeDiscountPercent,
        'activePromoCode': activePromoCode,
        'trialDaysRemaining': trialDaysRemaining,
      };

  factory SubscriptionState.fromJson(Map<String, dynamic> json) {
    return SubscriptionState(
      plan: SubscriptionPlan.values.firstWhere(
        (p) => p.name == json['plan'],
        orElse: () => SubscriptionPlan.free,
      ),
      billingPeriod: () {
        final raw = json['billingPeriod'] as String?;
        if (raw == null) return null;
        return BillingPeriod.values.firstWhere(
          (p) => p.name == raw,
          orElse: () => BillingPeriod.monthly,
        );
      }(),
      singleSubjectId: SubjectIdX.tryParse(json['singleSubjectId'] as String?),
      expiresAt: json['expiresAt'] != null
          ? DateTime.tryParse(json['expiresAt'] as String)
          : null,
      subjectExamsUsedThisMonth:
          json['subjectExamsUsedThisMonth'] as int? ?? 0,
      usageMonthKey: json['usageMonthKey'] as String?,
      fullExamDemosUsed: json['fullExamDemosUsed'] as int? ?? 0,
      purchasedTopicIds: (json['purchasedTopicIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      purchasedExamIds: (json['purchasedExamIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      activeDiscountPercent:
          (json['activeDiscountPercent'] as num?)?.toDouble(),
      activePromoCode: json['activePromoCode'] as String?,
      trialDaysRemaining: json['trialDaysRemaining'] as int?,
    );
  }
}

class StorePlanCard {
  final SubscriptionPlan plan;
  final PlanPricing pricing;
  final List<String> featureKeys;
  final bool isBestValue;

  const StorePlanCard({
    required this.plan,
    required this.pricing,
    required this.featureKeys,
    this.isBestValue = false,
  });
}
