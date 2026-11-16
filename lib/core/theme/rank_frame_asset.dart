import 'package:hazirol_mobile/modules/leaderboard/rank_mark.dart';

/// Painted rank frame: metal I–III, or a single crystal diamond.
class RankFrameStyle {
  const RankFrameStyle({
    required this.tier,
    required this.division,
    required this.roman,
    required this.crystal,
  });

  /// BRONZE | SILVER | GOLD | PLATINUM | DIAMOND
  final String tier;

  /// 1–3. Diamond is 0.
  final int division;
  final String roman;
  final bool crystal;
}

/// Photo diameter relative to the frame box. Slightly larger than the hole
/// so the picture tucks under the metal and fills the opening.
const rankFrameAvatarFrac = 0.76;

RankFrameStyle? rankFrameStyle({
  String? rankLabel,
  String? rankTier,
  int? rankDivision,
}) {
  final mark = RankMark.parse(rankLabel);
  final tier = (mark?.tier ?? rankTier ?? '').trim().toUpperCase();
  if (tier.isEmpty) return null;

  if (tier == 'DIAMOND') {
    return const RankFrameStyle(
      tier: 'DIAMOND',
      division: 0,
      roman: '',
      crystal: true,
    );
  }

  const known = {'BRONZE', 'SILVER', 'GOLD', 'PLATINUM'};
  if (!known.contains(tier)) return null;

  final division = _division(
    markRoman: mark?.roman ?? '',
    rankDivision: rankDivision,
  );
  return RankFrameStyle(
    tier: tier,
    division: division,
    roman: switch (division) {
      2 => 'II',
      3 => 'III',
      _ => 'I',
    },
    crystal: false,
  );
}

int _division({required String markRoman, int? rankDivision}) {
  switch (markRoman.trim().toUpperCase()) {
    case 'II':
      return 2;
    case 'III':
      return 3;
    case 'I':
      return 1;
  }
  return switch (rankDivision ?? 0) {
    2 => 2,
    3 => 3,
    _ => 1,
  };
}
