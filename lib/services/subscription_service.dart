import 'package:get/get.dart';
import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/services/storage_service.dart';

class SubscriptionService extends GetxService {
  final StorageService _storage;
  final state = SubscriptionState.initial().obs;

  SubscriptionService(this._storage);

  SubscriptionState get current => state.value;

  SubscriptionPlan get plan => current.effectivePlan;

  @override
  void onInit() {
    super.onInit();
    _load();
  }

  void _load() {
    final raw =
        _storage.read<Map<String, dynamic>>(StorageKeys.subscription);
    if (raw != null) {
      state.value = SubscriptionState.fromJson(raw)._syncedMonth();
    } else {
      state.value = const SubscriptionState()._syncedMonth();
    }
  }

  Future<void> _persist(SubscriptionState next) async {
    state.value = next;
    await _storage.write(StorageKeys.subscription, next.toJson());
  }

  String get planBadgeLabelKey => plan.shortLabelKey;

  bool canAccessTopic({
    required SubjectId subject,
    required int topicIndexZeroBased,
    required String topicId,
  }) {
    final s = current._syncedMonth();
    if (s.purchasedTopicIds.contains(topicId)) return true;

    switch (s.effectivePlan) {
      case SubscriptionPlan.full:
        return true;
      case SubscriptionPlan.singleSubject:
        if (s.singleSubjectId == subject) return true;
        return topicIndexZeroBased < FreeLimits.openTopicsPerSubject;
      case SubscriptionPlan.free:
        return topicIndexZeroBased < FreeLimits.openTopicsPerSubject;
    }
  }

  bool canStartSubjectExam({required SubjectId subject}) {
    final s = current._syncedMonth();
    switch (s.effectivePlan) {
      case SubscriptionPlan.full:
        return true;
      case SubscriptionPlan.singleSubject:
        return s.singleSubjectId == subject;
      case SubscriptionPlan.free:
        return s.subjectExamsUsedThisMonth < FreeLimits.subjectExamsPerMonth;
    }
  }

  bool canStartFullExam() {
    final s = current._syncedMonth();
    if (s.effectivePlan == SubscriptionPlan.full) return true;
    if (s.purchasedExamIds.contains('full_demo')) return true;
    return s.fullExamDemosUsed < FreeLimits.fullExamDemoPerAccount;
  }

  /// Free: first [FreeLimits.explanationsPerTest] only.
  bool canSeeExplanation(int questionIndexZeroBased) {
    final s = current;
    if (s.effectivePlan != SubscriptionPlan.free) return true;
    return questionIndexZeroBased < FreeLimits.explanationsPerTest;
  }

  Future<void> recordSubjectExamUse() async {
    final s = current._syncedMonth();
    if (s.effectivePlan != SubscriptionPlan.free) return;
    await _persist(
      s.copyWith(
        subjectExamsUsedThisMonth: s.subjectExamsUsedThisMonth + 1,
      ),
    );
  }

  Future<void> recordFullExamDemoUse() async {
    final s = current._syncedMonth();
    if (s.effectivePlan == SubscriptionPlan.full) return;
    await _persist(
      s.copyWith(fullExamDemosUsed: s.fullExamDemosUsed + 1),
    );
  }

  /// Mock checkout — no real IAP yet.
  Future<void> activatePlan({
    required SubscriptionPlan plan,
    required BillingPeriod period,
    SubjectId? singleSubjectId,
  }) async {
    assert(plan != SubscriptionPlan.free);
    assert(
      plan != SubscriptionPlan.singleSubject || singleSubjectId != null,
    );

    final now = DateTime.now();
    final expires = period == BillingPeriod.yearly
        ? now.add(const Duration(days: 365))
        : now.add(const Duration(days: 30));

    await _persist(
      current.copyWith(
        plan: plan,
        billingPeriod: period,
        singleSubjectId: singleSubjectId,
        clearSingleSubject: plan == SubscriptionPlan.full,
        expiresAt: expires,
        clearPromo: true,
      ),
    );
  }

  Future<void> cancelAtPeriodEnd() async {
    // Access continues until expiresAt — PDF §3.3.
    await _persist(current);
  }

  Future<void> applyDiscountPromo({
    required String code,
    required double percent,
  }) async {
    await _persist(
      current.copyWith(
        activePromoCode: code,
        activeDiscountPercent: percent,
        trialDaysRemaining: null,
      ),
    );
  }

  Future<void> applyTrialPromo({
    required String code,
    required int days,
  }) async {
    final now = DateTime.now();
    await _persist(
      current.copyWith(
        plan: SubscriptionPlan.full,
        billingPeriod: BillingPeriod.monthly,
        expiresAt: now.add(Duration(days: days)),
        clearSingleSubject: true,
        activePromoCode: code,
        trialDaysRemaining: days,
        activeDiscountPercent: null,
      ),
    );
  }

  Future<void> purchaseTopic(String topicId) async {
    final ids = {...current.purchasedTopicIds, topicId}.toList();
    await _persist(current.copyWith(purchasedTopicIds: ids));
  }

  Future<void> purchaseFullExam(String examId) async {
    final ids = {...current.purchasedExamIds, examId}.toList();
    await _persist(current.copyWith(purchasedExamIds: ids));
  }

  Future<void> reset() async {
    state.value = SubscriptionState.initial();
    await _storage.remove(StorageKeys.subscription);
  }

  double discountedPrice(double baseAzn) {
    final percent = current.activeDiscountPercent;
    if (percent == null || percent <= 0) return baseAzn;
    return baseAzn * (1 - percent / 100);
  }
}

extension on SubscriptionState {
  SubscriptionState _syncedMonth() {
    final key = _monthKey(DateTime.now());
    if (usageMonthKey == key) return this;
    return copyWith(
      subjectExamsUsedThisMonth: 0,
      usageMonthKey: key,
    );
  }

  static String _monthKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}';
}
