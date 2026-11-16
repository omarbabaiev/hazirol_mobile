import 'package:hazirol_mobile/core/theme/rank_tier_palette.dart';

/// One metal rank band on the XP ladder (Bronze I … Diamond).
class RankBand {
  const RankBand({
    required this.tier,
    required this.division,
    required this.minXp,
    required this.nextMinXp,
  });

  /// BRONZE | SILVER | GOLD | PLATINUM | DIAMOND
  final String tier;

  /// 1–3, or 0 for Diamond.
  final int division;

  /// Inclusive lower bound.
  final int minXp;

  /// Start of the next band. Null for Diamond (max rank).
  final int? nextMinXp;

  bool get isMax => nextMinXp == null;

  String get roman => switch (division) {
        2 => 'II',
        3 => 'III',
        1 => 'I',
        _ => '',
      };

  /// Inclusive max XP still in this band.
  int? get maxXp => nextMinXp == null ? null : nextMinXp! - 1;
}

/// XP → rank ladder used by avatar ring, profile bar, and rank map.
class XpLevel {
  XpLevel._();

  /// Ordered lowest → highest.
  static const bands = <RankBand>[
    RankBand(tier: 'BRONZE', division: 1, minXp: 0, nextMinXp: 334),
    RankBand(tier: 'BRONZE', division: 2, minXp: 334, nextMinXp: 667),
    RankBand(tier: 'BRONZE', division: 3, minXp: 667, nextMinXp: 1000),
    RankBand(tier: 'SILVER', division: 1, minXp: 1000, nextMinXp: 1667),
    RankBand(tier: 'SILVER', division: 2, minXp: 1667, nextMinXp: 2334),
    RankBand(tier: 'SILVER', division: 3, minXp: 2334, nextMinXp: 3000),
    RankBand(tier: 'GOLD', division: 1, minXp: 3000, nextMinXp: 4334),
    RankBand(tier: 'GOLD', division: 2, minXp: 4334, nextMinXp: 5667),
    RankBand(tier: 'GOLD', division: 3, minXp: 5667, nextMinXp: 7000),
    RankBand(tier: 'PLATINUM', division: 1, minXp: 7000, nextMinXp: 9667),
    RankBand(tier: 'PLATINUM', division: 2, minXp: 9667, nextMinXp: 12334),
    RankBand(tier: 'PLATINUM', division: 3, minXp: 12334, nextMinXp: 15000),
    RankBand(tier: 'DIAMOND', division: 0, minXp: 15000, nextMinXp: null),
  ];

  static int _clampXp(int xp) => xp.clamp(0, 999999);

  static RankBand bandFor(int xp) {
    final v = _clampXp(xp);
    for (var i = bands.length - 1; i >= 0; i--) {
      if (v >= bands[i].minXp) return bands[i];
    }
    return bands.first;
  }

  /// Progress inside the current band toward the next rank (0…1).
  static double progress(int xp) {
    final band = bandFor(xp);
    final next = band.nextMinXp;
    if (next == null) return 1;
    final span = next - band.minXp;
    if (span <= 0) return 1;
    return ((_clampXp(xp) - band.minXp) / span).clamp(0.0, 1.0);
  }

  static int xpIntoBand(int xp) {
    final band = bandFor(xp);
    return (_clampXp(xp) - band.minXp).clamp(0, 999999);
  }

  static int xpToNextRank(int xp) {
    final next = bandFor(xp).nextMinXp;
    if (next == null) return 0;
    final left = next - _clampXp(xp);
    return left < 0 ? 0 : left;
  }

  /// XP needed to enter the next band (same as nextMinXp), or null at Diamond.
  static int? nextThreshold(int xp) => bandFor(xp).nextMinXp;

  static String tierForXp(int xp) => bandFor(xp).tier;

  static int divisionForXp(int xp) => bandFor(xp).division;

  static RankTierPalette paletteForXp(int xp) =>
      rankTierPalette(tierForXp(xp));

  /// Localized short label key for the metal (without roman).
  static String metalLabelKey(String tier) => switch (tier.toUpperCase()) {
        'SILVER' => 'home_rank_silver',
        'GOLD' => 'home_rank_gold',
        'PLATINUM' => 'home_rank_platinum',
        'DIAMOND' => 'home_rank_diamond',
        _ => 'home_rank_bronze',
      };
}
