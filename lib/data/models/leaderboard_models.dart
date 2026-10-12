class LeaderboardEntry {
  final int rank;
  final String name;
  final int points;

  /// Ümumi XP — level badge üçün.
  final int xp;
  final bool isCurrentUser;
  final String? photoFileId;

  /// Server rank title, when the board includes one. e.g. "Gold I".
  final String? rankLabel;

  /// Public name from the leaderboard payload.
  final String? displayName;

  const LeaderboardEntry({
    required this.rank,
    required this.name,
    required this.points,
    this.xp = 0,
    this.isCurrentUser = false,
    this.photoFileId,
    this.rankLabel,
    this.displayName,
  });

  int get displayXp => xp > 0 ? xp : points;

  /// Name shown on the board: API displayName, then the account name.
  String get label {
    final public = displayName?.trim() ?? '';
    if (public.isNotEmpty) return public;
    return name;
  }
}

/// Thin-space grouped XP, matching the home stats panel.
String formatLeaderboardXp(int xp) {
  final raw = xp.clamp(0, 999999).toString();
  final buffer = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    if (i > 0 && (raw.length - i) % 3 == 0) buffer.write('\u2009');
    buffer.write(raw[i]);
  }
  return buffer.toString();
}

/// Period XP still needed to pass the person one place above.
///
/// Null when [rank] is first, or that person is outside [entries].
/// Zero when points are already equal or higher.
int? leaderboardGapXp({
  required int rank,
  required int points,
  required List<LeaderboardEntry> entries,
}) {
  if (rank <= 1) return null;
  for (final entry in entries) {
    if (entry.rank != rank - 1) continue;
    final diff = entry.points - points;
    return diff < 0 ? 0 : diff;
  }
  return null;
}

class LeaderboardData {
  final List<LeaderboardEntry> entries;
  final LeaderboardEntry currentUser;

  const LeaderboardData({
    required this.entries,
    required this.currentUser,
  });
}
