import 'dart:convert';

import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/data/models/study_preferences.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';

/// Granular notification categories aligned with `docs/bildiris-genislendirme-spec.md`.
enum NotificationCategory {
  reminders(
    prefKey: 'reminders',
    label: 'Gündəlik xatırlatmalar',
    description: 'Seçdiyin saatda məşq xatırlatması.',
  ),
  streak(
    prefKey: 'streak',
    label: 'Şəxsi seriya',
    description: 'Seriya riski, buzla qorunma, bərpa və mərhələlər.',
  ),
  friendStreaks(
    prefKey: 'friendStreaks',
    label: 'Dost seriyaları',
    description: 'Dəvət, xatırlatma (nudge), tərəfdaş bitirdi, ortaq risk və mərhələ.',
  ),
  social(
    prefKey: 'social',
    label: 'Sosial',
    description: 'Yeni izləyici, təbrik, şərh və günün sualı.',
  ),
  leagues(
    prefKey: 'leagues',
    label: 'Liqa və reytinq',
    description: 'Səni keçəndə, yüksəlmə/düşmə zonası, liqa sonu və nəticə.',
  ),
  studyProgress(
    prefKey: 'studyProgress',
    label: 'Tədris və sınaqlar',
    description: 'Esse rəyi, zəif mövzu, səhv suallar, yarımçıq sınaq və imtahan sayımı.',
  ),
  energyAndRewards(
    prefKey: 'energyAndRewards',
    label: 'Enerji və mükafatlar',
    description: 'Enerji dolanda, sandıq, XP boost və nailiyyətlər.',
  ),
  offers(
    prefKey: 'offers',
    label: 'Təkliflər',
    description: 'Endirimlər, promo kodlar, dəvət mükafatı və abunə planları.',
  ),
  system(
    prefKey: 'system',
    label: 'Sistem və təhlükəsizlik',
    description: 'Dəstək cavabı, ödəniş və hesab təhlükəsizliyi (söndürülmür).',
    isTransactional: true,
  );

  const NotificationCategory({
    required this.prefKey,
    required this.label,
    required this.description,
    this.isTransactional = false,
  });

  final String prefKey;
  final String label;
  final String description;
  final bool isTransactional;

  /// Categories displayed under the granular `KATEQORİYALAR` section in settings.
  static const granularOptions = [
    friendStreaks,
    social,
    leagues,
    studyProgress,
    energyAndRewards,
  ];

  static NotificationCategory? tryParse(Object? raw) {
    final norm = raw?.toString().trim().toUpperCase().replaceAll('-', '_');
    if (norm == null || norm.isEmpty) return null;
    return switch (norm) {
      'REMINDERS' || 'REMINDER' || 'DAILY_REMINDER' => reminders,
      'STREAK' || 'PERSONAL_STREAK' => streak,
      'FRIEND_STREAKS' || 'FRIEND_STREAK' || 'FRIEND_NUDGE' => friendStreaks,
      'SOCIAL' || 'FEED' || 'COMMUNITY' => social,
      'LEAGUES' || 'LEAGUE' || 'LEADERBOARD' => leagues,
      'STUDY_PROGRESS' || 'STUDY' || 'EXAMS' || 'EXAM' => studyProgress,
      'ENERGY_AND_REWARDS' || 'ENERGY' || 'REWARDS' => energyAndRewards,
      'OFFERS' || 'PROMO' || 'MARKETING' || 'BILLING' => offers,
      'SYSTEM' || 'SECURITY' || 'SUPPORT' || 'MODERATION' || 'TRANSACTIONAL' =>
        system,
      _ => null,
    };
  }
}

/// Platform notification channel / iOS category definition.
class NotificationChannelSpec {
  const NotificationChannelSpec({
    required this.androidId,
    required this.androidName,
    required this.androidDescription,
    required this.iosCategory,
    required this.subText,
    required this.ctaLabel,
    required this.category,
  });

  final String androidId;
  final String androidName;
  final String androidDescription;
  final String iosCategory;
  final String subText;
  final String ctaLabel;
  final NotificationCategory category;

  static const pushDefault = NotificationChannelSpec(
    androidId: 'hazirol_push_v2',
    androidName: 'HazırOl bildirişləri',
    androidDescription: 'HazırOl tədris və sınaq bildirişləri',
    iosCategory: 'izi_push',
    subText: 'HazırOl',
    ctaLabel: 'Məşqə başla',
    category: NotificationCategory.studyProgress,
  );

  static const dailyStudy = NotificationChannelSpec(
    androidId: 'daily_study_v2',
    androidName: 'Gündəlik məşq',
    androidDescription: 'İzi ilə gündəlik məşq xatırlatmaları',
    iosCategory: 'izi_reminder',
    subText: 'HazırOl • Gündəlik məşq',
    ctaLabel: 'Məşqə başla',
    category: NotificationCategory.reminders,
  );

  static const friendStreaks = NotificationChannelSpec(
    androidId: 'friend_streaks_v1',
    androidName: 'Dost seriyaları',
    androidDescription: 'Ortaq seriya dəvətləri, xatırlatmalar və mərhələlər',
    iosCategory: 'izi_friend_streak',
    subText: 'İzi • Dost seriyası',
    ctaLabel: 'Məşqə başla',
    category: NotificationCategory.friendStreaks,
  );

  static const social = NotificationChannelSpec(
    androidId: 'social_v1',
    androidName: 'Sosial və lent',
    androidDescription: 'Yeni izləyicilər, təbriklər və şərhlər',
    iosCategory: 'izi_social',
    subText: 'İzi • Sosial',
    ctaLabel: 'Paylaşıma bax',
    category: NotificationCategory.social,
  );

  static const leagues = NotificationChannelSpec(
    androidId: 'leagues_v1',
    androidName: 'Liqa və reytinq',
    androidDescription: 'Həftəlik liqa dəyişiklikləri və nəticələr',
    iosCategory: 'izi_league',
    subText: 'İzi • Liqa',
    ctaLabel: 'Reytinqə bax',
    category: NotificationCategory.leagues,
  );

  static const examsStudy = NotificationChannelSpec(
    androidId: 'exams_study_v1',
    androidName: 'Sınaqlar və tədris',
    androidDescription: 'Esse nəticəsi, zəif mövzular və imtahan sayımı',
    iosCategory: 'izi_study',
    subText: 'İzi • Tədris',
    ctaLabel: 'Davam et',
    category: NotificationCategory.studyProgress,
  );

  static const rewardsEnergy = NotificationChannelSpec(
    androidId: 'rewards_energy_v1',
    androidName: 'Enerji və mükafatlar',
    androidDescription: 'Enerji doldu, sandıqlar və nailiyyətlər',
    iosCategory: 'izi_rewards',
    subText: 'İzi • Mükafatlar',
    ctaLabel: 'Bax',
    category: NotificationCategory.energyAndRewards,
  );

  static const offers = NotificationChannelSpec(
    androidId: 'offers_v1',
    androidName: 'Təkliflər və promo',
    androidDescription: 'Endirimlər, promo kodlar və dəvət mükafatları',
    iosCategory: 'izi_offers',
    subText: 'İzi • Təkliflər',
    ctaLabel: 'Ətraflı',
    category: NotificationCategory.offers,
  );

  static const system = NotificationChannelSpec(
    androidId: 'system_v1',
    androidName: 'Sistem və təhlükəsizlik',
    androidDescription: 'Dəstək cavabları, ödəniş və hesab təhlükəsizliyi',
    iosCategory: 'izi_system',
    subText: 'İzi • Sistem',
    ctaLabel: 'Bax',
    category: NotificationCategory.system,
  );

  static const all = [
    pushDefault,
    dailyStudy,
    friendStreaks,
    social,
    leagues,
    examsStudy,
    rewardsEnergy,
    offers,
    system,
  ];

  static NotificationChannelSpec forCategory(NotificationCategory category) =>
      switch (category) {
        NotificationCategory.reminders ||
        NotificationCategory.streak =>
          dailyStudy,
        NotificationCategory.friendStreaks => friendStreaks,
        NotificationCategory.social => social,
        NotificationCategory.leagues => leagues,
        NotificationCategory.studyProgress => examsStudy,
        NotificationCategory.energyAndRewards => rewardsEnergy,
        NotificationCategory.offers => offers,
        NotificationCategory.system => system,
      };

  static NotificationChannelSpec fromChannelId(String? channelId) {
    final normalized = channelId?.trim();
    for (final spec in all) {
      if (spec.androidId == normalized) return spec;
    }
    return pushDefault;
  }
}

/// Supported in-app notification deep-link destinations.
enum NotificationTarget {
  home,
  dailyStudy,
  weeklyReport,
  streak,
  streakFriends,
  streakRepair,
  friendStreakInvite,
  feed,
  post,
  profile,
  findFriends,
  leaderboard,
  leagueResult,
  exams,
  essayResult,
  resumeAttempt,
  weakTopics,
  mistakes,
  energy,
  rewards,
  store,
  promo,
  referral,
  subscription,
  achievements,
  support,
  devices,
  notificationsInbox,
}

/// Normalized deep-link payload decoded from FCM, Inbox, Activity, or local alerts.
class NotificationRoute {
  const NotificationRoute({
    required this.target,
    this.rawScreen,
    this.campaign,
    this.postId,
    this.userId,
    this.streakId,
    this.attemptId,
    this.subjectId,
    this.topicId,
    this.promoCode,
    this.openComments = false,
  });

  final NotificationTarget target;
  final String? rawScreen;
  final String? campaign;
  final String? postId;
  final String? userId;
  final String? streakId;
  final String? attemptId;
  final String? subjectId;
  final String? topicId;
  final String? promoCode;
  final bool openComments;

  NotificationCategory get category => inferCategory(
        campaign: campaign,
        target: target,
      );

  NotificationChannelSpec get channel =>
      NotificationChannelSpec.forCategory(category);

  bool get isDailyReminder =>
      rawScreen == 'daily_study' ||
      rawScreen == 'daily_study_snooze' ||
      campaign == 'PRACTICE_REMINDER' ||
      campaign == 'DAILY_REMINDER' ||
      campaign == 'MORNING_GENTLE_NUDGE';

  static String? _clean(Object? value) {
    final s = value?.toString().trim();
    if (s == null || s.isEmpty) return null;
    return s;
  }

  static String _norm(Object? value) =>
      value?.toString().trim().toUpperCase().replaceAll('-', '_') ?? '';

  static bool _asBool(Object? value) {
    if (value is bool) return value;
    final s = value?.toString().trim().toLowerCase();
    return s == 'true' || s == '1' || s == 'yes';
  }

  /// Resolves the best notification category from message metadata.
  static NotificationCategory inferCategory({
    String? campaign,
    NotificationTarget? target,
  }) {
    final c = _norm(campaign);
    if (c.isNotEmpty) {
      if (c.startsWith('FRIEND_STREAK') || c == 'FRIEND_NUDGE') {
        return NotificationCategory.friendStreaks;
      }
      if (const {
        'PRACTICE_REMINDER',
        'DAILY_REMINDER',
        'MORNING_GENTLE_NUDGE',
        'ONBOARDING_FIRST_LESSON',
        'DIAGNOSTIC_READY',
        'REACTIVATION',
      }.contains(c)) {
        return NotificationCategory.reminders;
      }
      if (c.startsWith('STREAK_')) return NotificationCategory.streak;
      if (const {
        'FOLLOW',
        'KUDOS',
        'COMMENT',
        'DAILY_QUESTION',
        'SHARED_QUESTION',
        'FRIEND_MILESTONE',
        'CONTACT_JOINED',
      }.contains(c)) {
        return NotificationCategory.social;
      }
      if (c.startsWith('LEAGUE_') ||
          c == 'LEADERBOARD_OVERTAKEN' ||
          c == 'RANK_UP' ||
          c == 'GAME_IN_PROGRESS') {
        return NotificationCategory.leagues;
      }
      if (const {
        'WEEKLY_SUMMARY',
        'WEAK_TOPIC',
        'ESSAY_REVIEWED',
        'MISTAKES_DUE',
        'ATTEMPT_IN_PROGRESS',
        'NEW_CONTENT',
      }.contains(c) ||
          c.startsWith('EXAM_')) {
        return NotificationCategory.studyProgress;
      }
      if (const {
        'ENERGY_FULL',
        'DAILY_FREE_ENERGY',
        'CHEST_UNCLAIMED',
        'XP_BOOST_EXPIRING',
        'ACHIEVEMENT_UNLOCKED',
        'ACHIEVEMENT_NEAR',
        'MEDAL_EARNED',
        'PERSONAL_RECORD',
      }.contains(c)) {
        return NotificationCategory.energyAndRewards;
      }
      if (const {
        'REFERRAL_REWARD',
        'REFERRAL_PENDING',
        'ENTITLEMENT_GRANTED',
        'MONTHLY_TO_YEARLY',
        'PERSONAL_OFFER',
        'PROMO_RECEIVED',
        'PROMO_EXPIRING',
        'SUBSCRIPTION_EXPIRING',
        'SUBSCRIPTION_RENEWED',
        'WALLET_ADJUSTED',
      }.contains(c)) {
        return NotificationCategory.offers;
      }
      if (const {
        'SUPPORT_REPLIED',
        'QUESTION_REPORT_RESOLVED',
        'PAYMENT_SUCCEEDED',
        'PAYMENT_FAILED',
        'NEW_DEVICE_LOGIN',
        'PASSWORD_CHANGED',
        'MODERATION_ACTION',
        'IDENTITY_RESET',
        'APP_UPDATE_REQUIRED',
      }.contains(c)) {
        return NotificationCategory.system;
      }
    }
    return switch (target) {
      NotificationTarget.dailyStudy => NotificationCategory.reminders,
      NotificationTarget.streak ||
      NotificationTarget.streakRepair =>
        NotificationCategory.streak,
      NotificationTarget.streakFriends ||
      NotificationTarget.friendStreakInvite ||
      NotificationTarget.findFriends =>
        NotificationCategory.friendStreaks,
      NotificationTarget.feed ||
      NotificationTarget.post ||
      NotificationTarget.profile =>
        NotificationCategory.social,
      NotificationTarget.leaderboard ||
      NotificationTarget.leagueResult =>
        NotificationCategory.leagues,
      NotificationTarget.energy ||
      NotificationTarget.rewards ||
      NotificationTarget.achievements =>
        NotificationCategory.energyAndRewards,
      NotificationTarget.store ||
      NotificationTarget.promo ||
      NotificationTarget.referral ||
      NotificationTarget.subscription =>
        NotificationCategory.offers,
      NotificationTarget.support ||
      NotificationTarget.devices ||
      NotificationTarget.notificationsInbox =>
        NotificationCategory.system,
      _ => NotificationCategory.studyProgress,
    };
  }

  /// Parses an FCM / Inbox / local notification data map into a [NotificationRoute].
  static NotificationRoute? fromMessageData(Map<String, dynamic> data) {
    final screenRaw = _clean(data['screen']);
    final campaignRaw = _clean(data['campaign']) ??
        _clean(data['kind']) ??
        _clean(data['type']);
    final screen = _norm(screenRaw);
    final campaign = _norm(campaignRaw);

    final postId = _clean(data['postId']) ?? _clean(data['post_id']);
    final userId = _clean(data['userId']) ??
        _clean(data['user_id']) ??
        _clean(data['actorId']);
    final streakId = _clean(data['streakId']) ?? _clean(data['streak_id']);
    final attemptId = _clean(data['attemptId']) ?? _clean(data['attempt_id']);
    final subjectId = _clean(data['subjectId']) ?? _clean(data['subject_id']);
    final topicId = _clean(data['topicId']) ?? _clean(data['topic_id']);
    final promoCode = _clean(data['promoCode']) ?? _clean(data['promo_code']);
    final openComments = _asBool(data['openComments'] ?? data['open_comments']);

    final target = _resolveTarget(
      screen: screen,
      campaign: campaign,
      postId: postId,
      userId: userId,
      streakId: streakId,
    );
    if (target == null) return null;

    return NotificationRoute(
      target: target,
      rawScreen: screenRaw?.toLowerCase(),
      campaign: campaign.isEmpty ? null : campaign,
      postId: postId,
      userId: userId,
      streakId: streakId,
      attemptId: attemptId,
      subjectId: subjectId,
      topicId: topicId,
      promoCode: promoCode,
      openComments: openComments || campaign == 'COMMENT',
    );
  }

  static NotificationTarget? _resolveTarget({
    required String screen,
    required String campaign,
    String? postId,
    String? userId,
    String? streakId,
  }) {
    // 1. Explicit `screen` takes priority when recognized.
    final fromScreen = switch (screen) {
      'DAILY_STUDY' || 'DAILY_STUDY_SNOOZE' || 'PRACTICE' || 'QUIZ' =>
        NotificationTarget.dailyStudy,
      'WEEKLY_REPORT' || 'WEEKLY_SUMMARY' || 'STATS' =>
        NotificationTarget.weeklyReport,
      'STREAK' => NotificationTarget.streak,
      'STREAK_FRIENDS' || 'FRIEND_STREAKS' || 'FRIEND_STREAK' =>
        NotificationTarget.streakFriends,
      'STREAK_REPAIR' => NotificationTarget.streakRepair,
      'FRIEND_STREAK_INVITE' => NotificationTarget.friendStreakInvite,
      'FEED' || 'SOCIAL' => NotificationTarget.feed,
      'POST' => NotificationTarget.post,
      'PROFILE' || 'PUBLIC_PROFILE' => NotificationTarget.profile,
      'FIND_FRIENDS' || 'FRIENDS' => NotificationTarget.findFriends,
      'LEADERBOARD' || 'LEAGUE' || 'LEAGUES' => NotificationTarget.leaderboard,
      'LEAGUE_RESULT' || 'PODIUM' => NotificationTarget.leagueResult,
      'EXAMS' || 'EXAM' || 'MOCK_EXAM' || 'MOCKS' => NotificationTarget.exams,
      'ESSAY_RESULT' || 'ESSAY' => NotificationTarget.essayResult,
      'RESUME_ATTEMPT' || 'ATTEMPT' => NotificationTarget.resumeAttempt,
      'WEAK_TOPICS' || 'WEAK_TOPIC' => NotificationTarget.weakTopics,
      'MISTAKES' || 'MISTAKE_REVIEW' => NotificationTarget.mistakes,
      'ENERGY' => NotificationTarget.energy,
      'REWARDS' || 'QUESTS' || 'CHESTS' => NotificationTarget.rewards,
      'STORE' || 'SHOP' => NotificationTarget.store,
      'PROMO' => NotificationTarget.promo,
      'REFERRAL' || 'INVITE' => NotificationTarget.referral,
      'SUBSCRIPTION' || 'PLAN' => NotificationTarget.subscription,
      'ACHIEVEMENTS' || 'MEDALS' => NotificationTarget.achievements,
      'SUPPORT' || 'FAQ' => NotificationTarget.support,
      'DEVICES' || 'SECURITY' => NotificationTarget.devices,
      'NOTIFICATIONS_INBOX' || 'NOTIFICATIONS' || 'INBOX' =>
        NotificationTarget.notificationsInbox,
      'HOME' || 'SUBJECTS' => NotificationTarget.home,
      _ => null,
    };
    if (fromScreen != null) return fromScreen;

    // 2. Fallback to campaign / kind / type.
    return switch (campaign) {
      'WEEKLY_SUMMARY' => NotificationTarget.weeklyReport,
      'DAILY_REMINDER' ||
      'PRACTICE_REMINDER' ||
      'MORNING_GENTLE_NUDGE' ||
      'ONBOARDING_FIRST_LESSON' ||
      'DIAGNOSTIC_READY' ||
      'REACTIVATION' ||
      'XP_BOOST_EXPIRING' =>
        NotificationTarget.dailyStudy,
      'STREAK_RISK' || 'STREAK_FROZEN' || 'STREAK_MILESTONE' =>
        NotificationTarget.streak,
      'STREAK_REPAIR_WINDOW' => NotificationTarget.streakRepair,
      'STREAK_FREEZE_LOW' => NotificationTarget.store,
      'FRIEND_STREAK_INVITE' => streakId != null
          ? NotificationTarget.friendStreakInvite
          : NotificationTarget.streakFriends,
      'FRIEND_NUDGE' ||
      'FRIEND_STREAK_ACCEPTED' ||
      'FRIEND_STREAK_PARTNER_DONE' ||
      'FRIEND_STREAK_DAY_SAVED' ||
      'FRIEND_STREAK_RISK' ||
      'FRIEND_STREAK_MILESTONE' ||
      'FRIEND_STREAK_ENDED' =>
        NotificationTarget.streakFriends,
      'FRIEND_STREAK_DECLINED' ||
      'FRIEND_STREAK_EXPIRED' ||
      'FRIEND_STREAK_SUGGESTION' =>
        NotificationTarget.findFriends,
      'FOLLOW' || 'CONTACT_JOINED' =>
        userId != null ? NotificationTarget.profile : NotificationTarget.feed,
      'KUDOS' || 'COMMENT' =>
        postId != null ? NotificationTarget.post : NotificationTarget.feed,
      'DAILY_QUESTION' || 'SHARED_QUESTION' || 'FRIEND_MILESTONE' =>
        NotificationTarget.feed,
      'LEAGUE_ENDING' ||
      'LEADERBOARD_OVERTAKEN' ||
      'LEAGUE_CLOSE_TO_PROMOTION' ||
      'LEAGUE_DEMOTION_RISK' ||
      'LEAGUE_STARTED' ||
      'RANK_UP' ||
      'GAME_IN_PROGRESS' =>
        NotificationTarget.leaderboard,
      'LEAGUE_RESULT' => NotificationTarget.leagueResult,
      'ESSAY_REVIEWED' => NotificationTarget.essayResult,
      'ATTEMPT_IN_PROGRESS' => NotificationTarget.resumeAttempt,
      'WEAK_TOPIC' => NotificationTarget.weakTopics,
      'MISTAKES_DUE' => NotificationTarget.mistakes,
      'NEW_CONTENT' ||
      'EXAM_90_DAYS' ||
      'EXAM_60_DAYS' ||
      'EXAM_30_DAYS' ||
      'EXAM_14_DAYS' ||
      'EXAM_7_DAYS' ||
      'EXAM_3_DAYS' ||
      'EXAM_1_DAY' ||
      'EXAM_DAY' ||
      'EXAM_COUNTDOWN' =>
        NotificationTarget.exams,
      'ENERGY_FULL' || 'DAILY_FREE_ENERGY' => NotificationTarget.energy,
      'CHEST_UNCLAIMED' => NotificationTarget.rewards,
      'ACHIEVEMENT_UNLOCKED' ||
      'ACHIEVEMENT_NEAR' ||
      'MEDAL_EARNED' ||
      'PERSONAL_RECORD' =>
        NotificationTarget.achievements,
      'REFERRAL_REWARD' || 'REFERRAL_PENDING' => NotificationTarget.referral,
      'PROMO_RECEIVED' || 'PROMO_EXPIRING' => NotificationTarget.promo,
      'ENTITLEMENT_GRANTED' ||
      'PERSONAL_OFFER' ||
      'WALLET_ADJUSTED' =>
        NotificationTarget.store,
      'MONTHLY_TO_YEARLY' ||
      'SUBSCRIPTION_EXPIRING' ||
      'SUBSCRIPTION_RENEWED' ||
      'PAYMENT_SUCCEEDED' ||
      'PAYMENT_FAILED' =>
        NotificationTarget.subscription,
      'SUPPORT_REPLIED' => NotificationTarget.support,
      'NEW_DEVICE_LOGIN' || 'PASSWORD_CHANGED' => NotificationTarget.devices,
      'QUESTION_REPORT_RESOLVED' => NotificationTarget.notificationsInbox,
      'MODERATION_ACTION' || 'IDENTITY_RESET' => NotificationTarget.profile,
      _ => null,
    };
  }

  /// Serializes this route into a string payload for local/native notifications.
  String encodePayload() {
    if (target == NotificationTarget.weeklyReport &&
        postId == null &&
        userId == null &&
        streakId == null &&
        attemptId == null) {
      return 'weekly_report';
    }
    if (target == NotificationTarget.dailyStudy &&
        rawScreen == 'daily_study_snooze') {
      return 'daily_study_snooze';
    }
    if (target == NotificationTarget.dailyStudy &&
        postId == null &&
        userId == null &&
        streakId == null &&
        attemptId == null &&
        campaign == null) {
      return 'daily_study';
    }
    return jsonEncode({
      if (rawScreen != null) 'screen': rawScreen,
      'target': target.name,
      if (campaign != null) 'campaign': campaign,
      if (postId != null) 'postId': postId,
      if (userId != null) 'userId': userId,
      if (streakId != null) 'streakId': streakId,
      if (attemptId != null) 'attemptId': attemptId,
      if (subjectId != null) 'subjectId': subjectId,
      if (topicId != null) 'topicId': topicId,
      if (promoCode != null) 'promoCode': promoCode,
      if (openComments) 'openComments': true,
    });
  }

  /// Decodes either a plain legacy payload string or a JSON-encoded route payload.
  static NotificationRoute? decodePayload(Object? raw) {
    final text = raw?.toString().trim();
    if (text == null || text.isEmpty || text == 'debug_preview') return null;
    if (text == 'weekly_report') {
      return const NotificationRoute(
        target: NotificationTarget.weeklyReport,
        rawScreen: 'weekly_report',
        campaign: 'WEEKLY_SUMMARY',
      );
    }
    if (text == 'daily_study' || text == 'daily_study_snooze') {
      return NotificationRoute(
        target: NotificationTarget.dailyStudy,
        rawScreen: text,
        campaign: 'DAILY_REMINDER',
      );
    }
    if (text.startsWith('{')) {
      try {
        final decoded = jsonDecode(text);
        if (decoded is Map) {
          final map = Map<String, dynamic>.from(decoded);
          final targetName = map['target']?.toString();
          if (targetName != null) {
            final match = NotificationTarget.values
                .where((e) => e.name == targetName)
                .firstOrNull;
            if (match != null) {
              return NotificationRoute(
                target: match,
                rawScreen: _clean(map['screen']),
                campaign: _clean(map['campaign']),
                postId: _clean(map['postId']),
                userId: _clean(map['userId']),
                streakId: _clean(map['streakId']),
                attemptId: _clean(map['attemptId']),
                subjectId: _clean(map['subjectId']),
                topicId: _clean(map['topicId']),
                promoCode: _clean(map['promoCode']),
                openComments: _asBool(map['openComments']),
              );
            }
          }
          return fromMessageData(map);
        }
      } catch (_) {
        return null;
      }
    }
    return fromMessageData({'screen': text});
  }

  @override
  String toString() => encodePayload();
}

/// Local per-account storage for granular notification categories & quiet hours.
///
/// Backwards-compatible with the legacy 3 server flags (`streak`, `study`, `offers`).
class NotificationPreferencesStore {
  const NotificationPreferencesStore._();

  static const defaultQuietStart = '23:00';
  static const defaultQuietEnd = '08:30';

  static String _key(String userId) => 'notification.extended.$userId';
  static String inboxSeenKey(String userId) => 'notification.inboxSeen.$userId';

  static Map<String, dynamic> readAll(KeyValueStore? store, String? userId) {
    if (store == null || userId == null || userId.isEmpty) return const {};
    final raw = store.read<Map>(_key(userId));
    return raw == null ? const {} : Map<String, dynamic>.from(raw);
  }

  static bool isCategoryEnabled(
    KeyValueStore? store,
    String? userId,
    NotificationCategory category,
  ) {
    if (category.isTransactional) return true;
    final data = readAll(store, userId);
    final value = data[category.prefKey];
    if (value is bool) return value;
    return true;
  }

  static Future<void> setCategoryEnabled(
    KeyValueStore? store,
    String? userId,
    NotificationCategory category,
    bool enabled,
  ) async {
    if (store == null || userId == null || userId.isEmpty) return;
    if (category.isTransactional) return;
    final next = Map<String, dynamic>.from(readAll(store, userId));
    next[category.prefKey] = enabled;
    await store.write(_key(userId), next);
  }

  static Future<void> setAllGranular(
    KeyValueStore? store,
    String? userId,
    bool enabled,
  ) async {
    if (store == null || userId == null || userId.isEmpty) return;
    final next = Map<String, dynamic>.from(readAll(store, userId));
    for (final cat in NotificationCategory.granularOptions) {
      next[cat.prefKey] = enabled;
    }
    await store.write(_key(userId), next);
  }

  static bool anyGranularEnabled(KeyValueStore? store, String? userId) {
    for (final cat in NotificationCategory.granularOptions) {
      if (isCategoryEnabled(store, userId, cat)) return true;
    }
    return false;
  }

  static bool quietHoursEnabled(KeyValueStore? store, String? userId) =>
      readAll(store, userId)['quietHoursEnabled'] == true;

  static String quietHoursStart(KeyValueStore? store, String? userId) {
    final value = readAll(store, userId)['quietHoursStart'];
    return StudyPreferences.validTime(value) ? value as String : defaultQuietStart;
  }

  static String quietHoursEnd(KeyValueStore? store, String? userId) {
    final value = readAll(store, userId)['quietHoursEnd'];
    return StudyPreferences.validTime(value) ? value as String : defaultQuietEnd;
  }

  static Future<void> setQuietHours(
    KeyValueStore? store,
    String? userId, {
    bool? enabled,
    String? start,
    String? end,
  }) async {
    if (store == null || userId == null || userId.isEmpty) return;
    final next = Map<String, dynamic>.from(readAll(store, userId));
    if (enabled != null) next['quietHoursEnabled'] = enabled;
    if (start != null && StudyPreferences.validTime(start)) {
      next['quietHoursStart'] = start;
    }
    if (end != null && StudyPreferences.validTime(end)) {
      next['quietHoursEnd'] = end;
    }
    await store.write(_key(userId), next);
  }

  static int _minutes(String hhmm) {
    final h = int.parse(hhmm.substring(0, 2));
    final m = int.parse(hhmm.substring(3, 5));
    return h * 60 + m;
  }

  /// Returns `true` when [bakuInstant] falls within the configured quiet window.
  /// Handles overnight windows like `23:00` → `08:30`.
  static bool isQuietAt(
    KeyValueStore? store,
    String? userId,
    DateTime instant,
  ) {
    if (!quietHoursEnabled(store, userId)) return false;
    final baku = BakuClock.calendar(instant);
    final current = baku.hour * 60 + baku.minute;
    final start = _minutes(quietHoursStart(store, userId));
    final end = _minutes(quietHoursEnd(store, userId));
    if (start == end) return false;
    if (start < end) {
      return current >= start && current < end;
    }
    return current >= start || current < end;
  }

  /// Shifts [instant] forward to `quietHoursEnd` (Baku time) when it falls inside
  /// quiet hours; otherwise returns [instant] unchanged.
  static DateTime nextAllowedInstant(
    KeyValueStore? store,
    String? userId,
    DateTime instant,
  ) {
    if (!isQuietAt(store, userId, instant)) return instant;
    final baku = BakuClock.calendar(instant);
    final endText = quietHoursEnd(store, userId);
    final endH = int.parse(endText.substring(0, 2));
    final endM = int.parse(endText.substring(3, 5));
    final startMin = _minutes(quietHoursStart(store, userId));
    final endMin = endH * 60 + endM;
    final curMin = baku.hour * 60 + baku.minute;
    final nextDay = startMin > endMin && curMin >= startMin;
    final targetBaku = DateTime.utc(
      baku.year,
      baku.month,
      baku.day + (nextDay ? 1 : 0),
      endH,
      endM,
    );
    return targetBaku.subtract(const Duration(hours: 4));
  }

  /// Merges extended server fields when the backend begins returning them.
  static Future<void> mergeRemote(
    KeyValueStore? store,
    String? userId,
    Map<String, dynamic> remote,
  ) async {
    if (store == null || userId == null || userId.isEmpty) return;
    final next = Map<String, dynamic>.from(readAll(store, userId));
    var changed = false;
    for (final cat in NotificationCategory.granularOptions) {
      final v = remote[cat.prefKey];
      if (v is bool && next[cat.prefKey] != v) {
        next[cat.prefKey] = v;
        changed = true;
      }
    }
    final qEnabled = remote['quietHoursEnabled'];
    if (qEnabled is bool && next['quietHoursEnabled'] != qEnabled) {
      next['quietHoursEnabled'] = qEnabled;
      changed = true;
    }
    final qStart = remote['quietHoursStart'];
    if (StudyPreferences.validTime(qStart) && next['quietHoursStart'] != qStart) {
      next['quietHoursStart'] = qStart;
      changed = true;
    }
    final qEnd = remote['quietHoursEnd'];
    if (StudyPreferences.validTime(qEnd) && next['quietHoursEnd'] != qEnd) {
      next['quietHoursEnd'] = qEnd;
      changed = true;
    }
    if (changed) {
      await store.write(_key(userId), next);
    }
  }
}
