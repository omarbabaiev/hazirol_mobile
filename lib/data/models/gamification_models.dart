import 'package:hazirol_mobile/data/models/json_read.dart';

/// `ProfileView` from `/gamification/profile`.
class GamificationProfile {
  final String? userId;
  final int totalXp;

  /// BRONZE | SILVER | GOLD | PLATINUM | DIAMOND
  final String rankTier;
  final int rankDivision;
  final String rankLabel;
  final int? nextThreshold;
  final int currentStreak;
  final int longestStreak;
  final bool activeToday;
  final DateTime? lastActiveDay;
  final int? nextMilestone;
  final int? lastXpGain;
  final DateTime? lastXpGainAt;

  const GamificationProfile({
    this.userId,
    this.totalXp = 0,
    this.rankTier = 'BRONZE',
    this.rankDivision = 0,
    this.rankLabel = '',
    this.nextThreshold,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.activeToday = false,
    this.lastActiveDay,
    this.nextMilestone,
    this.lastXpGain,
    this.lastXpGainAt,
  });

  factory GamificationProfile.fromJson(Map<String, dynamic> json) =>
      GamificationProfile(
        userId: jStr(json['userId']),
        totalXp: jInt(json['totalXp']),
        rankTier: jStr(json['rankTier']) ?? 'BRONZE',
        rankDivision: jInt(json['rankDivision']),
        rankLabel: jStr(json['rankLabel']) ?? '',
        nextThreshold: jIntOrNull(json['nextThreshold']),
        currentStreak: jInt(json['currentStreak']),
        longestStreak: jInt(json['longestStreak']),
        activeToday: jBool(json['activeToday']),
        lastActiveDay: jDate(json['lastActiveDay']),
        nextMilestone: jIntOrNull(json['nextMilestone']),
        lastXpGain: jIntOrNull(json['lastXpGain']),
        lastXpGainAt: jDate(json['lastXpGainAt']),
      );
}

/// `CheckInView`.
class CheckInResult {
  final bool firstToday;
  final int xpGained;
  final GamificationProfile? profile;

  const CheckInResult({
    required this.firstToday,
    required this.xpGained,
    this.profile,
  });

  factory CheckInResult.fromJson(Map<String, dynamic> json) => CheckInResult(
        firstToday: jBool(json['firstToday']),
        xpGained: jInt(json['xpGained']),
        profile: jMap(json['profile']) == null
            ? null
            : GamificationProfile.fromJson(jMap(json['profile'])!),
      );
}

class LeaderboardApiEntry {
  final int position;
  final String userId;
  final String displayName;
  final String? photoFileId;
  final int xp;
  final String? rankLabel;

  const LeaderboardApiEntry({
    required this.position,
    required this.userId,
    required this.displayName,
    this.photoFileId,
    required this.xp,
    this.rankLabel,
  });

  factory LeaderboardApiEntry.fromJson(Map<String, dynamic> json) =>
      LeaderboardApiEntry(
        position: jInt(json['position']),
        userId: jStr(json['userId']) ?? '',
        displayName: jStr(json['displayName']) ?? '',
        photoFileId: jStr(json['photoFileId']),
        xp: jInt(json['xp']),
        rankLabel: jStr(json['rankLabel']),
      );
}

class LeaderboardMe {
  final bool eligible;
  final int? position;
  final int xp;

  const LeaderboardMe({required this.eligible, this.position, this.xp = 0});

  factory LeaderboardMe.fromJson(Map<String, dynamic> json) => LeaderboardMe(
        eligible: jBool(json['eligible']),
        position: jIntOrNull(json['position']),
        xp: jInt(json['xp']),
      );
}

/// `LeaderboardView` (weekly / yearly).
class LeaderboardBoard {
  final DateTime? since;
  final String? minTier;
  final List<LeaderboardApiEntry> entries;
  final LeaderboardMe? me;

  const LeaderboardBoard({
    this.since,
    this.minTier,
    this.entries = const [],
    this.me,
  });

  factory LeaderboardBoard.fromJson(Map<String, dynamic> json) =>
      LeaderboardBoard(
        since: jDate(json['since']),
        minTier: jStr(json['minTier']),
        entries: jList(json['entries'], LeaderboardApiEntry.fromJson)
          ..sort((a, b) => a.position.compareTo(b.position)),
        me: jMap(json['me']) == null
            ? null
            : LeaderboardMe.fromJson(jMap(json['me'])!),
      );
}

/// `XpEntryView`.
class XpEntry {
  final String reason;
  final int amount;
  final DateTime? occurredAt;

  const XpEntry({required this.reason, required this.amount, this.occurredAt});

  factory XpEntry.fromJson(Map<String, dynamic> json) => XpEntry(
        reason: jStr(json['reason']) ?? '',
        amount: jInt(json['amount']),
        occurredAt: jDate(json['occurredAt']),
      );
}
