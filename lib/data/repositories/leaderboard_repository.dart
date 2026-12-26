import 'package:hazirol_mobile/features/profile/avatar/avatar_style.dart';

enum LeaderboardPeriod { daily, weekly, monthly, yearly, allTime }

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.id,
    required this.name,
    required this.xp,
    this.position = 0,
    this.streakDays,
    this.rankLabel,
    this.rankTier,
    this.rankDivision,
    this.isCurrentUser = false,
    this.avatar,
    this.photoFileId,
  });

  final String id;
  final String name;
  final int xp;
  final int position;
  final int? streakDays;
  final String? rankLabel;
  final String? rankTier;
  final int? rankDivision;
  final bool isCurrentUser;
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
    required this.period,
    required this.entries,
    this.since,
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
  });

  final LeaderboardPeriod period;
  final List<LeaderboardEntry> entries;
  final DateTime? since;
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
}

abstract class LeaderboardRepository {
  Future<LeaderboardBoardData> getBoard(LeaderboardPeriod period);
}
