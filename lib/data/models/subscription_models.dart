import 'package:hazirol_mobile/data/models/entitlement_models.dart';

/// App-facing plan (mirrors backend `Tier`).
enum SubscriptionPlan { free, singleSubject, full }

enum BillingPeriod { monthly, yearly }

/// Known subjects (matched by backend subject `code`) for labels / icons.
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

  static SubscriptionPlan fromTier(PlanTier tier) => switch (tier) {
        PlanTier.free => SubscriptionPlan.free,
        PlanTier.singleSubject => SubscriptionPlan.singleSubject,
        PlanTier.full => SubscriptionPlan.full,
      };

  PlanTier get tier => switch (this) {
        SubscriptionPlan.free => PlanTier.free,
        SubscriptionPlan.singleSubject => PlanTier.singleSubject,
        SubscriptionPlan.full => PlanTier.full,
      };
}

extension BillingPeriodX on BillingPeriod {
  String get api => this == BillingPeriod.yearly ? 'YEARLY' : 'MONTHLY';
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

  /// Maps backend subject `code` (e.g. `logic`, `INFORMATICS`, `english`).
  static SubjectId? fromCode(String? code) {
    final c = code?.toLowerCase() ?? '';
    if (c.isEmpty) return null;
    if (c.contains('logic') || c.contains('mentiq')) return SubjectId.logic;
    if (c.contains('inform')) return SubjectId.informatics;
    if (c.contains('eng') || c.contains('ingilis')) return SubjectId.english;
    return null;
  }
}

extension PaywallReasonApi on PaywallReason {
  /// Maps backend `EntitlementDecision.reason` to the paywall copy.
  static PaywallReason fromApi(String? reason) {
    switch (reason) {
      case 'TOPIC_LOCKED':
      case 'QUIZ_VARIANT_LOCKED':
      case 'SUBJECT_NOT_IN_PLAN':
        return PaywallReason.lockedTopic;
      case 'MONTHLY_LIMIT_REACHED':
      case 'NO_CREDITS_LEFT':
        return PaywallReason.subjectExamLimit;
      case 'GENERAL_MOCK_NOT_IN_PLAN':
      case 'DEMO_ALREADY_USED':
        return PaywallReason.fullExamLimit;
      case 'EXPLANATION_LIMIT_REACHED':
        return PaywallReason.explanationLocked;
      case 'FULL_PLAN_ONLY':
      case 'PAID_PLAN_ONLY':
      case 'NOT_A_SINGLE_SUBJECT_PLAN':
        return PaywallReason.upgradeToFull;
      default:
        return PaywallReason.lockedTopic;
    }
  }
}

String formatAzn(double value, {String currency = 'AZN'}) {
  final text = value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);
  return '$text $currency';
}
