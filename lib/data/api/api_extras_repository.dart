import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/json_read.dart';

class ReferralInfo {
  const ReferralInfo({
    required this.code,
    required this.link,
    this.rewardDiamonds = 0,
    this.rewardCoins = 0,
    this.requiredTests,
    this.invited,
    this.rewarded,
    this.rewardsRemaining,
  });

  final String code;
  final String link;
  final int rewardDiamonds;
  final int rewardCoins;
  final int? requiredTests;
  final int? invited;
  final int? rewarded;
  final int? rewardsRemaining;

  factory ReferralInfo.fromJson(Map<String, dynamic> json) => ReferralInfo(
        code: jStr(json['code']) ?? '',
        link: jStr(json['link']) ?? '',
        rewardDiamonds: jInt(json['rewardDiamonds']),
        rewardCoins: jInt(json['rewardCoins']),
        requiredTests: jIntOrNull(json['requiredTests']),
        invited: jIntOrNull(json['invited']),
        rewarded: jIntOrNull(json['rewarded']),
        rewardsRemaining: jIntOrNull(json['rewardsRemaining']),
      );
}

class WidgetSnapshot {
  const WidgetSnapshot({
    required this.dayOrdinal,
    required this.streak,
    required this.weekMask,
    required this.frozenMask,
    required this.freezeCount,
    required this.solvedToday,
    required this.goalToday,
    required this.nextGoal,
  });

  final int dayOrdinal;
  final int streak;
  final int weekMask;
  final int frozenMask;
  final int freezeCount;
  final int solvedToday;
  final int goalToday;
  final int nextGoal;

  factory WidgetSnapshot.fromJson(Map<String, dynamic> json) => WidgetSnapshot(
        dayOrdinal: jInt(json['dayOrdinal']),
        streak: jInt(json['streak']),
        weekMask: jInt(json['weekMask']),
        frozenMask: jInt(json['frozenMask']),
        freezeCount: jInt(json['freezeCount']),
        solvedToday: jInt(json['solvedToday']),
        goalToday: jInt(json['goalToday'], 10),
        nextGoal: jInt(json['nextGoal'], 10),
      );
}

/// Thin accessor for secondary live API endpoints (medals, achievements,
/// widget snapshot, referrals, support messages, FAQs, storefront).
class ApiExtrasRepository {
  ApiExtrasRepository({required ApiClient client}) : _client = client;

  final ApiClient _client;

  Future<Set<String>> fetchEarnedMedals() async {
    final json = await _client.get(ApiConstants.gamificationMedals, auth: true);
    if (json == null) return const {};
    return jStrings(json['earned']).toSet();
  }

  Future<Map<String, dynamic>?> fetchAchievements() =>
      _client.get(ApiConstants.gamificationAchievements, auth: true);

  Future<WidgetSnapshot?> fetchWidgetSnapshot() async {
    final json =
        await _client.get(ApiConstants.mobileWidgetSnapshot, auth: true);
    return json == null ? null : WidgetSnapshot.fromJson(json);
  }

  Future<ReferralInfo?> fetchReferral() async {
    final json = await _client.get(ApiConstants.billingReferral, auth: true);
    return json == null ? null : ReferralInfo.fromJson(json);
  }

  Future<Map<String, dynamic>?> applyReferralCode(String code) =>
      _client.post(
        ApiConstants.billingReferralApply,
        auth: true,
        body: {'code': code.trim()},
      );

  Future<Map<String, dynamic>?> fetchStorefront() =>
      _client.get(ApiConstants.billingStore, auth: true);

  Future<Map<String, dynamic>?> verifyStorePurchase({
    required String store,
    required String productId,
    required String token,
    String? subjectId,
    String? topicId,
    String? promoCode,
  }) =>
      _client.post(
        ApiConstants.billingPurchases,
        auth: true,
        body: {
          'store': store,
          'productId': productId,
          'token': token,
          if (subjectId != null && subjectId.isNotEmpty) 'subjectId': subjectId,
          if (topicId != null && topicId.isNotEmpty) 'topicId': topicId,
          if (promoCode != null && promoCode.trim().isNotEmpty)
            'promoCode': promoCode.trim(),
        },
      );

  Future<bool> verifyProPurchase({
    required String store,
    required String productId,
    required String token,
  }) async {
    final result = await verifyStorePurchase(
        store: store, productId: productId, token: token);
    return const {'FULL_MONTHLY', 'FULL_YEARLY'}
        .contains(result?['productCode']);
  }

  Future<Map<String, dynamic>?> fetchSubscription() =>
      _client.get(ApiConstants.billingSubscription, auth: true);

  Future<Map<String, dynamic>?> cancelSubscription() =>
      _client.post(ApiConstants.billingSubscriptionCancel, auth: true);

  Future<List<Map<String, dynamic>>> fetchPayments({
    int page = 0,
    int size = 20,
  }) async {
    final list = await _client.getList(
      ApiConstants.billingPayments,
      auth: true,
      query: {'page': '$page', 'size': '$size'},
    );
    return [for (final item in list) if (jMap(item) != null) jMap(item)!];
  }

  Future<Map<String, dynamic>?> fetchMyPromoCodes() =>
      _client.get(ApiConstants.billingPromoMine, auth: true);

  Future<Map<String, dynamic>?> fetchLegalPage(String type) =>
      _client.get(ApiConstants.legal(type));

  Future<List<Map<String, dynamic>>> fetchXpHistory({
    int page = 0,
    int size = 20,
  }) async {
    final list = await _client.getList(
      ApiConstants.gamificationXpHistory,
      auth: true,
      query: {'page': '$page', 'size': '$size'},
    );
    return [for (final item in list) if (jMap(item) != null) jMap(item)!];
  }

  Future<List<Map<String, dynamic>>> fetchNotifications({
    int page = 0,
    int size = 20,
  }) async {
    final list = await _client.getList(
      ApiConstants.notifications,
      auth: true,
      query: {'page': '$page', 'size': '$size'},
    );
    return [for (final item in list) if (jMap(item) != null) jMap(item)!];
  }

  Future<Map<String, dynamic>?> fetchEntitlements() =>
      _client.get(ApiConstants.entitlementsAccess, auth: true);

  Future<Map<String, dynamic>?> fetchPurchases() =>
      _client.get(ApiConstants.billingPurchases, auth: true);

  Future<Map<String, dynamic>?> changeSubscriptionSubject(String subjectId) =>
      _client.put(
        ApiConstants.billingSubscriptionSubject,
        auth: true,
        body: {'subjectId': subjectId},
      );

  Future<Map<String, dynamic>?> fetchTopicExamPack(String topicId) =>
      _client.get(ApiConstants.billingExamPackTopic(topicId), auth: true);

  Future<Map<String, dynamic>?> unlockTopicExamPack(
    String topicId, {
    String? idempotencyKey,
  }) {
    final key = idempotencyKey ?? newIdempotencyKey();
    return _client.post(
      ApiConstants.billingExamPackTopic(topicId),
      auth: true,
      headers: {'Idempotency-Key': key},
    );
  }

  Future<List<Map<String, dynamic>>> fetchBanners(String placement) async {
    final list = await _client.getList(
      ApiConstants.mobileBanners,
      auth: true,
      query: {'placement': placement},
    );
    return [for (final item in list) if (jMap(item) != null) jMap(item)!];
  }

  Future<Map<String, dynamic>?> sendPublicContactMessage({
    required String name,
    required String email,
    required String message,
    String? subject,
  }) =>
      _client.post(
        ApiConstants.publicContactUs,
        body: {
          'name': name.trim(),
          'email': email.trim(),
          if (subject != null && subject.trim().isNotEmpty)
            'subject': subject.trim(),
          'message': message.trim(),
        },
      );

  Future<Map<String, dynamic>?> fetchFileUrl(String fileId) =>
      _client.get(ApiConstants.fileUrl(fileId), auth: true);

  Future<Map<String, dynamic>?> quotePromoCode(String code, String productCode) =>
      _client.get(ApiConstants.billingPromoQuote, auth: true,
          query: {'code': code.trim(), 'productCode': productCode});

  Future<Map<String, dynamic>?> redeemPromoCode(String code) => _client.post(
        ApiConstants.billingPromoRedeem,
        auth: true,
        body: {'code': code.trim()},
      );

  Future<List<Map<String, dynamic>>> fetchFaqs({String? category}) async {
    final list = await _client.getList(
      ApiConstants.publicFaqs,
      query: {if (category != null && category.isNotEmpty) 'category': category},
    );
    return [for (final item in list) if (jMap(item) != null) jMap(item)!];
  }

  Future<List<Map<String, dynamic>>> fetchSupportMessages() async {
    final list = await _client.getList(ApiConstants.supportMessages, auth: true);
    return [for (final item in list) if (jMap(item) != null) jMap(item)!];
  }

  Future<void> sendSupportMessage({
    required String message,
    String? subject,
  }) async {
    await _client.post(
      ApiConstants.supportMessages,
      auth: true,
      body: {
        if (subject != null && subject.trim().isNotEmpty)
          'subject': subject.trim(),
        'message': message.trim(),
      },
    );
  }
}
