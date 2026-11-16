import 'package:get/get.dart';
import 'package:hazirol_mobile/core/utils/xp_level.dart';
import 'package:hazirol_mobile/data/models/leaderboard_models.dart';
import 'package:hazirol_mobile/modules/leaderboard/rank_mark.dart';

/// Public profile extras not returned by the leaderboard API yet.
class LeaderboardPublicMock {
  const LeaderboardPublicMock({
    required this.nextXp,
    required this.rankProgress,
    required this.rankTitle,
    required this.tier,
    required this.division,
    required this.username,
  });

  final int? nextXp;
  final double rankProgress;
  final String rankTitle;
  final String tier;
  final int division;
  final String username;

  factory LeaderboardPublicMock.fromEntry(LeaderboardEntry entry) {
    final xp = entry.displayXp;
    final band = XpLevel.bandFor(xp);
    final mark = RankMark.parse(entry.rankLabel);
    final tier = (mark?.tier ?? band.tier).toUpperCase();
    final division = mark != null && mark.roman.isNotEmpty
        ? switch (mark.roman) {
            'II' => 2,
            'III' => 3,
            _ => 1,
          }
        : band.division;

    final metal = XpLevel.metalLabelKey(band.tier).tr;
    final fallback = band.roman.isEmpty ? metal : '$metal ${band.roman}';

    final slug = entry.label
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9əöğüşçıİ\s]+'), '')
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll('ə', 'e')
        .replaceAll('ö', 'o')
        .replaceAll('ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('ğ', 'g')
        .replaceAll('ç', 'c')
        .replaceAll('ı', 'i')
        .replaceAll('İ', 'i');
    final handle = slug.isEmpty ? 'user${entry.rank}' : slug;

    return LeaderboardPublicMock(
      nextXp: band.nextMinXp,
      rankProgress: XpLevel.progress(xp),
      rankTitle: leaderboardRankTitle(entry.rankLabel) ?? fallback,
      tier: tier,
      division: division,
      username: handle,
    );
  }
}
