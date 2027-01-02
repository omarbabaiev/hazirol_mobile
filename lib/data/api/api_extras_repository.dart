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

enum BackendSheetTemplate {
  streakFreeze,
  streakFlame,
  diamond,
  energy,
  gift,
  mascot,
  image,
}

enum BackendSheetAccent { info, primary, warning, success, error, premium }

enum BackendSheetActionType {
  purchaseShopItem,
  openScreen,
  openDiamondSheet,
  externalUrl,
  dismiss,
}

class BackendSheetAction {
  const BackendSheetAction({
    required this.label,
    required this.type,
    this.target,
    this.priceDiamonds,
  });

  final String label;
  final BackendSheetActionType type;
  final String? target;
  final int? priceDiamonds;

  static BackendSheetAction? fromJson(Map<String, dynamic>? json) {
    if (json == null) return null;
    final label = jStr(json['label'])?.trim() ?? '';
    if (label.isEmpty) return null;
    final rawType = (jStr(json['type']) ?? '').toUpperCase();
    final type = switch (rawType) {
      'PURCHASE_SHOP_ITEM' => BackendSheetActionType.purchaseShopItem,
      'OPEN_SCREEN' => BackendSheetActionType.openScreen,
      'OPEN_DIAMOND_SHEET' => BackendSheetActionType.openDiamondSheet,
      'EXTERNAL_URL' => BackendSheetActionType.externalUrl,
      'DISMISS' => BackendSheetActionType.dismiss,
      _ => null,
    };
    if (type == null) return null;
    final price = jIntOrNull(json['priceDiamonds']);
    return BackendSheetAction(
      label: label,
      type: type,
      target: jStr(json['target'])?.trim(),
      priceDiamonds: price != null && price >= 0 ? price : null,
    );
  }
}

class BackendSheet {
  const BackendSheet({
    required this.key,
    required this.source,
    required this.template,
    required this.accent,
    required this.title,
    required this.primaryAction,
    this.highlightText,
    this.body,
    this.imageUrl,
    this.showBalance = false,
    this.balance = 0,
    this.secondaryLabel,
    this.streakDays,
    this.freezeUsedCount,
    this.freezeRemainingCount,
    this.priority = 0,
  });

  final String key;
  final String source;
  final BackendSheetTemplate template;
  final BackendSheetAccent accent;
  final String title;
  final String? highlightText;
  final String? body;
  final String? imageUrl;
  final bool showBalance;
  final int balance;
  final BackendSheetAction primaryAction;
  final String? secondaryLabel;
  final int? streakDays;
  final int? freezeUsedCount;
  final int? freezeRemainingCount;
  final int priority;

  static BackendSheet? fromJson(Map<String, dynamic>? json) {
    if (json == null) return null;
    final key = jStr(json['key'])?.trim() ?? '';
    final title = jStr(json['title'])?.trim() ?? '';
    final action = BackendSheetAction.fromJson(jMap(json['primaryAction']));
    if (key.isEmpty || title.isEmpty || action == null) return null;

    final rawTemplate = (jStr(json['template']) ?? '').toUpperCase();
    final template = switch (rawTemplate) {
      'STREAK_FREEZE' => BackendSheetTemplate.streakFreeze,
      'STREAK_FLAME' => BackendSheetTemplate.streakFlame,
      'DIAMOND' => BackendSheetTemplate.diamond,
      'ENERGY' => BackendSheetTemplate.energy,
      'GIFT' => BackendSheetTemplate.gift,
      'MASCOT' => BackendSheetTemplate.mascot,
      'IMAGE' => BackendSheetTemplate.image,
      _ => BackendSheetTemplate.mascot,
    };

    final rawAccent = (jStr(json['accent']) ?? '').toUpperCase();
    final accent = switch (rawAccent) {
      'PRIMARY' => BackendSheetAccent.primary,
      'WARNING' => BackendSheetAccent.warning,
      'SUCCESS' => BackendSheetAccent.success,
      'ERROR' => BackendSheetAccent.error,
      'PREMIUM' => BackendSheetAccent.premium,
      _ => BackendSheetAccent.info,
    };

    return BackendSheet(
      key: key,
      source: jStr(json['source']) ?? 'CAMPAIGN',
      template: template,
      accent: accent,
      title: title,
      highlightText: jStr(json['highlightText'])?.trim(),
      body: jStr(json['body'])?.trim(),
      imageUrl: jStr(json['imageUrl'])?.trim(),
      showBalance: jBool(json['showBalance']),
      balance: jInt(json['balance']),
      primaryAction: action,
      secondaryLabel: jStr(json['secondaryLabel'])?.trim(),
      streakDays: jIntOrNull(json['streakDays']),
      freezeUsedCount: jIntOrNull(json['freezeUsedCount']),
      freezeRemainingCount: jIntOrNull(json['freezeRemainingCount']),
      priority: jInt(json['priority']),
    );
  }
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

  Future<List<BackendSheet>> fetchSheets() async {
    final list = await _client.getList(ApiConstants.mobileSheets, auth: true);
    return [
      for (final item in list)
        if (BackendSheet.fromJson(jMap(item)) case final sheet?) sheet,
    ];
  }

  Future<void> recordSheetEvent({
    required String sheetKey,
    required String event,
  }) async {
    await _client.post(
      ApiConstants.mobileSheetEvents,
      auth: true,
      body: {
        'sheetKey': sheetKey,
        'event': event,
      },
    );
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
