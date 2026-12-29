import 'package:hazirol_mobile/features/profile/avatar/avatar_style.dart';

enum LeaderboardPeriod { daily, weekly, monthly, yearly, allTime }

enum LeagueBoardStatus {
  locked,
  notJoined,
  active,
  settling,
  optedOut;

  static LeagueBoardStatus fromApi(String? value) {
    return switch (value?.trim().toUpperCase()) {
      'LOCKED' => LeagueBoardStatus.locked,
      'NOT_JOINED' => LeagueBoardStatus.notJoined,
      'SETTLING' => LeagueBoardStatus.settling,
      'OPTED_OUT' => LeagueBoardStatus.optedOut,
      _ => LeagueBoardStatus.active,
    };
  }
}

enum LeagueZone {
  promotion,
  safe,
  demotion;

  static LeagueZone? fromApi(String? value) {
    return switch (value?.trim().toUpperCase()) {
      'PROMOTION' => LeagueZone.promotion,
      'SAFE' => LeagueZone.safe,
      'DEMOTION' => LeagueZone.demotion,
      _ => null,
    };
  }
}

enum LeagueOutcome {
  promoted,
  stayed,
  demoted;

  static LeagueOutcome fromApi(String? value) {
    return switch (value?.trim().toUpperCase()) {
      'PROMOTED' => LeagueOutcome.promoted,
      'DEMOTED' => LeagueOutcome.demoted,
      _ => LeagueOutcome.stayed,
    };
  }
}

class LeaguePodiumMember {
  const LeaguePodiumMember({
    required this.rank,
    required this.userId,
    required this.displayName,
    required this.xp,
    this.isMe = false,
    this.photoFileId,
    this.avatar,
  });

  final int rank;
  final String userId;
  final String displayName;
  final int xp;
  final bool isMe;
  final String? photoFileId;
  final AvatarStyle? avatar;

  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'H';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Map<String, dynamic> toSnapshotMap() => {
        'rank': rank,
        'id': userId,
        'name': displayName,
        'initials': initials,
        'xp': xp,
        'self': isMe,
        'photo': photoFileId,
        'avatar': avatar?.toJson(),
      };
}

class WeeklyLeagueResult {
  const WeeklyLeagueResult({
    required this.resultId,
    required this.weekId,
    required this.fromTier,
    required this.toTier,
    required this.outcome,
    required this.finalPosition,
    required this.finalXp,
    required this.cohortMemberCount,
    this.rewardDiamonds = 0,
    this.podium = const [],
  });

  final String resultId;
  final String weekId;
  final String fromTier;
  final String toTier;
  final LeagueOutcome outcome;
  final int finalPosition;
  final int finalXp;
  final int cohortMemberCount;
  final int rewardDiamonds;
  final List<LeaguePodiumMember> podium;
}

class PreviousWeekPodium {
  const PreviousWeekPodium({
    required this.weekId,
    required this.tier,
    required this.finalizedAt,
    required this.top,
    this.myPosition,
    this.myXp,
  });

  final String weekId;
  final String tier;
  final DateTime finalizedAt;
  final int? myPosition;
  final int? myXp;
  final List<LeaguePodiumMember> top;

  Map<String, dynamic>? toSnapshotMap() {
    if (top.isEmpty) return null;
    return {
      'time': finalizedAt.toIso8601String(),
      'mock': false,
      'top': [for (final m in top) m.toSnapshotMap()],
      'me': myPosition,
      'xp': myXp,
    };
  }
}

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.id,
    required this.name,
    this.username,
    required this.xp,
    this.position = 0,
    this.streakDays,
    this.rankLabel,
    this.rankTier,
    this.rankDivision,
    this.zone,
    this.isCurrentUser = false,
    this.isBot = false,
    this.publicProfileEnabled = true,
    this.avatar,
    this.photoFileId,
  });

  final String id;
  final String name;
  final String? username;
  final int xp;
  final int position;
  final int? streakDays;
  final String? rankLabel;
  final String? rankTier;
  final int? rankDivision;
  final LeagueZone? zone;
  final bool isCurrentUser;
  final bool isBot;
  final bool publicProfileEnabled;
  final AvatarStyle? avatar;
  final String? photoFileId;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'H';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

class LeaderboardBoardData {
  const LeaderboardBoardData({
    this.period = LeaderboardPeriod.weekly,
    required this.entries,
    this.status = LeagueBoardStatus.active,
    this.weekId,
    this.since,
    this.endsAt,
    this.cohortId,
    this.cohortSize = 30,
    this.promotionZoneSize = 10,
    this.demotionZoneSize = 0,
    this.myPosition,
    this.myXp = 0,
    this.myAvatar,
    this.myPhotoFileId,
    this.myRankLabel,
    this.myRankTier,
    this.myStreakDays,
    this.previousPosition,
    this.bestPositionThisWeek,
    this.promotedFromTier,
    this.completedDistinctQuizzes,
    this.requiredQuizzesForEligibility,
    this.eligible = true,
    this.isMock = false,
    this.pendingResult,
    this.previousPodium,
    this.pairChallengeEnergyCost = 0,
    this.pairChallengeLevelXp = const [],
    this.pairChallengeMaxXp = 0,
    this.pairChallengeEnabled = true,
    this.pairChallengeAnimationEnabled = true,
  });

  LeaderboardBoardData visibleRows(Set<String> blocked,
      {Set<String>? following}) {
    final rows = entries
        .where((e) =>
            e.isCurrentUser ||
            (!blocked.contains(e.id) &&
                (following == null || following.contains(e.id))))
        .toList();
    return LeaderboardBoardData(
      period: period,
      entries: rows,
      status: status,
      weekId: weekId,
      since: since,
      endsAt: endsAt,
      cohortId: cohortId,
      cohortSize: cohortSize,
      promotionZoneSize: promotionZoneSize,
      demotionZoneSize: demotionZoneSize,
      myPosition: myPosition,
      myXp: myXp,
      myAvatar: myAvatar,
      myPhotoFileId: myPhotoFileId,
      myRankLabel: myRankLabel,
      myRankTier: myRankTier,
      myStreakDays: myStreakDays,
      previousPosition: previousPosition,
      bestPositionThisWeek: bestPositionThisWeek,
      promotedFromTier: promotedFromTier,
      completedDistinctQuizzes: completedDistinctQuizzes,
      requiredQuizzesForEligibility: requiredQuizzesForEligibility,
      eligible: eligible,
      isMock: isMock,
      pendingResult: pendingResult,
      previousPodium: previousPodium,
      pairChallengeEnergyCost: pairChallengeEnergyCost,
      pairChallengeLevelXp: pairChallengeLevelXp,
      pairChallengeMaxXp: pairChallengeMaxXp,
      pairChallengeEnabled: pairChallengeEnabled,
      pairChallengeAnimationEnabled: pairChallengeAnimationEnabled,
    );
  }

  LeaderboardBoardData withoutPendingResult() => LeaderboardBoardData(
        period: period,
        entries: entries,
        status: status,
        weekId: weekId,
        since: since,
        endsAt: endsAt,
        cohortId: cohortId,
        cohortSize: cohortSize,
        promotionZoneSize: promotionZoneSize,
        demotionZoneSize: demotionZoneSize,
        myPosition: myPosition,
        myXp: myXp,
        myAvatar: myAvatar,
        myPhotoFileId: myPhotoFileId,
        myRankLabel: myRankLabel,
        myRankTier: myRankTier,
        myStreakDays: myStreakDays,
        previousPosition: previousPosition,
        bestPositionThisWeek: bestPositionThisWeek,
        promotedFromTier: promotedFromTier,
        completedDistinctQuizzes: completedDistinctQuizzes,
        requiredQuizzesForEligibility: requiredQuizzesForEligibility,
        eligible: eligible,
        isMock: isMock,
        pendingResult: null,
        previousPodium: previousPodium,
        pairChallengeEnergyCost: pairChallengeEnergyCost,
        pairChallengeLevelXp: pairChallengeLevelXp,
        pairChallengeMaxXp: pairChallengeMaxXp,
        pairChallengeEnabled: pairChallengeEnabled,
        pairChallengeAnimationEnabled: pairChallengeAnimationEnabled,
      );

  final LeaderboardPeriod period;
  final List<LeaderboardEntry> entries;
  final LeagueBoardStatus status;
  final String? weekId;
  final DateTime? since;
  final DateTime? endsAt;
  final String? cohortId;
  final int cohortSize;
  final int promotionZoneSize;
  final int demotionZoneSize;
  final int? myPosition;
  final int myXp;
  final AvatarStyle? myAvatar;
  final String? myPhotoFileId;
  final String? myRankLabel;
  final String? myRankTier;
  final int? myStreakDays;
  final int? previousPosition;
  final int? bestPositionThisWeek;
  final String? promotedFromTier;
  final int? completedDistinctQuizzes;
  final int? requiredQuizzesForEligibility;
  final bool eligible;
  final bool isMock;
  final WeeklyLeagueResult? pendingResult;
  final PreviousWeekPodium? previousPodium;
  final int pairChallengeEnergyCost;
  final List<int> pairChallengeLevelXp;
  final int pairChallengeMaxXp;
  final bool pairChallengeEnabled;
  final bool pairChallengeAnimationEnabled;
}

abstract class LeaderboardRepository {
  Future<LeaderboardBoardData> getBoard(LeaderboardPeriod period);

  Future<void> acknowledgeResult(String resultId) async {}
}
