import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/json_read.dart';

class ReferralInfo {
  const ReferralInfo({
    required this.code,
    required this.link,
    this.rewardDiamonds = 0,
    this.rewardCoins = 0,
    this.requiredTests = 1,
    this.invited = 0,
    this.rewarded = 0,
    this.rewardsRemaining = 0,
  });

  final String code;
  final String link;
  final int rewardDiamonds;
  final int rewardCoins;
  final int requiredTests;
  final int invited;
  final int rewarded;
  final int rewardsRemaining;

  factory ReferralInfo.fromJson(Map<String, dynamic> json) => ReferralInfo(
        code: jStr(json['code']) ?? '',
        link: jStr(json['link']) ?? '',
        rewardDiamonds: jInt(json['rewardDiamonds']),
        rewardCoins: jInt(json['rewardCoins']),
        requiredTests: jInt(json['requiredTests'], 1),
        invited: jInt(json['invited']),
        rewarded: jInt(json['rewarded']),
        rewardsRemaining: jInt(json['rewardsRemaining']),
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

  Future<Map<String, dynamic>?> fetchSubscription() =>
      _client.get(ApiConstants.billingSubscription, auth: true);

  Future<Map<String, dynamic>?> fetchEntitlements() =>
      _client.get(ApiConstants.entitlementsAccess, auth: true);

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
