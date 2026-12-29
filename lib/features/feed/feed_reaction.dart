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
    apiCode: 'CHEER',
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
    for (final value in FeedReaction.values) {
      if (value.apiCode == upper) return value;
    }
    return null;
  }

  /// Apply an optimistic local reaction update to a counts map.
  static Map<String, int> applyOptimistic(
    Map<String, int> current, {
    required String? previous,
    required String? next,
  }) {
    final copy = Map<String, int>.from(current);
    if (previous != null) {
      final count = (copy[previous] ?? 1) - 1;
      if (count <= 0) {
        copy.remove(previous);
      } else {
        copy[previous] = count;
      }
    }
    if (next != null) {
      copy[next] = (copy[next] ?? 0) + 1;
    }
    return copy;
  }

  /// Top reaction codes sorted by count descending for compact summary badges.
  static List<FeedReaction> topReactions(
    Map<String, int> counts, {
    String? fallback,
    int maxCount = 3,
  }) {
    final entries = counts.entries
        .where((e) => e.value > 0)
        .map((e) => (reaction: tryParse(e.key), count: e.value))
        .where((e) => e.reaction != null)
        .toList()
      ..sort((a, b) => b.count.compareTo(a.count));
    if (entries.isNotEmpty) {
      return entries.take(maxCount).map((e) => e.reaction!).toList();
    }
    final parsed = tryParse(fallback);
    return parsed == null ? const [] : [parsed];
  }
}
