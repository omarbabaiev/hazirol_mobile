enum LeaderboardPeriod { weekly, monthly, allTime }

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.id,
    required this.name,
    required this.xp,
    this.position = 0,
    this.streakDays,
    this.rankLabel,
    this.isCurrentUser = false,
  });

  final String id;
  final String name;
  final int xp;
  final int position;
  final int? streakDays;
  final String? rankLabel;
  final bool isCurrentUser;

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
    this.eligible = true,
    this.isMock = false,
  });

  final LeaderboardPeriod period;
  final List<LeaderboardEntry> entries;
  final DateTime? since;
  final int? myPosition;
  final int myXp;
  final bool eligible;
  final bool isMock;
}

abstract class LeaderboardRepository {
  Future<LeaderboardBoardData> getBoard(LeaderboardPeriod period);
}
