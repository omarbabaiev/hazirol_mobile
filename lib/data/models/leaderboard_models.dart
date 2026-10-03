class LeaderboardEntry {
  final int rank;
  final String name;
  final int points;

  /// Ümumi XP — level badge üçün.
  final int xp;
  final bool isCurrentUser;
  final String? photoFileId;

  const LeaderboardEntry({
    required this.rank,
    required this.name,
    required this.points,
    this.xp = 0,
    this.isCurrentUser = false,
    this.photoFileId,
  });

  int get displayXp => xp > 0 ? xp : points;
}

class LeaderboardData {
  final List<LeaderboardEntry> entries;
  final LeaderboardEntry currentUser;

  const LeaderboardData({
    required this.entries,
    required this.currentUser,
  });
}
