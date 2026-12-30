import 'package:flutter/material.dart';

/// Duolingo-style feed reactions synced with backend `ReactionType`.
enum FeedReaction {
  love(
    apiCode: 'LOVE',
    emoji: '❤️',
    label: 'Bəyəndim',
    topColor: Color(0xFFFF6B8A),
    faceColor: Color(0xFFFF3E66),
    edgeColor: Color(0xFFC81E49),
    lightInk: Color(0xFFC62828),
  ),
  celebrate(
    apiCode: 'CELEBRATE',
    emoji: '🎉',
    label: 'Təbrik!',
    topColor: Color(0xFFFFCC4D),
    faceColor: Color(0xFFFF9600),
    edgeColor: Color(0xFFCC7800),
    lightInk: Color(0xFFB35E00),
  ),
  highFive(
    apiCode: 'HIGH_FIVE',
    emoji: '👏',
    label: 'Afərin!',
    topColor: Color(0xFF66DBFF),
    faceColor: Color(0xFF1CB0F6),
    edgeColor: Color(0xFF1388C2),
    lightInk: Color(0xFF0A6FA3),
  ),
  support(
    apiCode: 'SUPPORT',
    emoji: '💪',
    label: 'Davam et!',
    topColor: Color(0xFF93E838),
    faceColor: Color(0xFF58CC02),
    edgeColor: Color(0xFF429C00),
    lightInk: Color(0xFF2F7A00),
  ),
  cheer(
    apiCode: 'HUNDRED',
    emoji: '💯',
    label: 'Möhtəşəm!',
    topColor: Color(0xFFD5A6FF),
    faceColor: Color(0xFFCE82FF),
    edgeColor: Color(0xFF9B4FD1),
    lightInk: Color(0xFF7B2FB3),
  );

  const FeedReaction({
    required this.apiCode,
    required this.emoji,
    required this.label,
    required this.topColor,
    required this.faceColor,
    required this.edgeColor,
    required this.lightInk,
  });

  final String apiCode;
  final String emoji;
  final String label;
  final Color topColor;
  final Color faceColor;
  final Color edgeColor;
  final Color lightInk;

  Color inkFor(Brightness brightness) =>
      brightness == Brightness.dark ? topColor : lightInk;

  static FeedReaction? tryParse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final upper = raw.trim().toUpperCase();
    if (upper == 'CHEER' || upper == 'HUNDRED') return FeedReaction.cheer;
    for (final value in FeedReaction.values) {
      if (value.apiCode == upper) return value;
    }
    return null;
  }

  /// Normalizes reaction counts by canonical [apiCode] (merging legacy aliases
  /// such as `CHEER` into `HUNDRED`).
  static Map<String, int> normalizeCounts(Map<String, int> counts) {
    final normalized = <String, int>{};
    for (final entry in counts.entries) {
      if (entry.value <= 0) continue;
      final parsed = tryParse(entry.key);
      final key = parsed?.apiCode ?? entry.key.trim().toUpperCase();
      normalized[key] = (normalized[key] ?? 0) + entry.value;
    }
    return normalized;
  }

  /// Apply an optimistic local reaction update to a counts map.
  static Map<String, int> applyOptimistic(
    Map<String, int> current, {
    required String? previous,
    required String? next,
  }) {
    final copy = normalizeCounts(current);
    final prevKey = tryParse(previous)?.apiCode ?? previous?.trim().toUpperCase();
    final nextKey = tryParse(next)?.apiCode ?? next?.trim().toUpperCase();
    if (prevKey != null && prevKey.isNotEmpty) {
      final count = (copy[prevKey] ?? 1) - 1;
      if (count <= 0) {
        copy.remove(prevKey);
      } else {
        copy[prevKey] = count;
      }
    }
    if (nextKey != null && nextKey.isNotEmpty) {
      copy[nextKey] = (copy[nextKey] ?? 0) + 1;
    }
    return copy;
  }

  /// Top unique reactions sorted by count descending for compact summary badges.
  static List<FeedReaction> topReactions(
    Map<String, int> counts, {
    String? fallback,
    int maxCount = 3,
  }) {
    final merged = <FeedReaction, int>{};
    for (final entry in counts.entries) {
      if (entry.value <= 0) continue;
      final parsed = tryParse(entry.key);
      if (parsed == null) continue;
      merged[parsed] = (merged[parsed] ?? 0) + entry.value;
    }
    final entries = merged.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (entries.isNotEmpty) {
      return entries.take(maxCount).map((e) => e.key).toList();
    }
    final parsed = tryParse(fallback);
    return parsed == null ? const [] : [parsed];
  }
}
