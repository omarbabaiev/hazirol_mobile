import 'package:flutter/material.dart';

/// Single source of truth for metal-rank colors (avatar ring, names, map).
class RankTierPalette {
  const RankTierPalette({
    required this.light,
    required this.accent,
    required this.deep,
    required this.ink,
  });

  /// Ring / badge highlight.
  final Color light;

  /// Name chips, soft fills, progress start.
  final Color accent;

  /// Emphasized text, progress end, ring shadow.
  final Color deep;

  /// Text on metal badges (roman numeral pill).
  final Color ink;

  Color get mid => Color.lerp(accent, deep, 0.35)!;
}

/// BRONZE → DIAMOND. Unknown / empty falls back to bronze.
RankTierPalette rankTierPalette(String tier) {
  switch (tier.toUpperCase()) {
    case 'SILVER':
      return const RankTierPalette(
        light: Color(0xFFF4F7FA),
        accent: Color(0xFF9AABBC),
        deep: Color(0xFF5E7082),
        ink: Color(0xFF1C2833),
      );
    case 'GOLD':
      return const RankTierPalette(
        light: Color(0xFFFFE7A3),
        accent: Color(0xFFF0AD4E),
        deep: Color(0xFFB8860B),
        ink: Color(0xFF3A2408),
      );
    case 'PLATINUM':
      return const RankTierPalette(
        light: Color(0xFFF3F6FF),
        accent: Color(0xFF8EBEFF),
        deep: Color(0xFF5C739E),
        ink: Color(0xFF142033),
      );
    case 'DIAMOND':
      return const RankTierPalette(
        light: Color(0xFFD7F6FF),
        accent: Color(0xFF3BADE0),
        deep: Color(0xFF008ACE),
        ink: Colors.white,
      );
    case 'BRONZE':
    default:
      return const RankTierPalette(
        light: Color(0xFFF3C49A),
        accent: Color(0xFFE8A15A),
        deep: Color(0xFFC47A32),
        ink: Color(0xFF2C1608),
      );
  }
}

/// Convenience for call sites that only need accent/deep.
({Color accent, Color deep}) rankTierColors(String tier) {
  final p = rankTierPalette(tier);
  return (accent: p.accent, deep: p.deep);
}
