import 'package:get/get.dart';

/// Metal tier plus division parsed from labels like "Gold I" or "Bürünc II".
class RankMark {
  const RankMark({required this.tier, required this.roman});

  /// BRONZE | SILVER | GOLD | PLATINUM | DIAMOND
  final String tier;

  /// Empty when the label has no division.
  final String roman;

  static const _numerals = <int, String>{
    1: 'I',
    2: 'II',
    3: 'III',
    4: 'IV',
    5: 'V',
    6: 'VI',
    7: 'VII',
    8: 'VIII',
    9: 'IX',
    10: 'X',
  };

  static RankMark? parse(String? raw) {
    if (raw == null) return null;
    final text = raw.trim();
    if (text.isEmpty) return null;

    final parts = text.split(RegExp(r'\s+'));
    final tier = _tierOf(parts.first);
    if (tier == null) return null;

    var roman = '';
    if (parts.length > 1) {
      final tail = parts.sublist(1).join(' ').toUpperCase();
      final asNumber = int.tryParse(tail);
      if (asNumber != null) {
        roman = _numerals[asNumber] ?? '';
      } else if (RegExp(r'^[IVXLCDM]+$').hasMatch(tail)) {
        roman = tail;
      }
    }
    return RankMark(tier: tier, roman: roman);
  }

  static String? _tierOf(String word) {
    final folded = word.toLowerCase().replaceAllMapped(
          RegExp('[üıöəşğç]'),
          (match) => switch (match.group(0)) {
            'ü' => 'u',
            'ı' => 'i',
            'ö' => 'o',
            'ə' => 'e',
            'ş' => 's',
            'ğ' => 'g',
            'ç' => 'c',
            _ => match.group(0)!,
          },
        );
    if (folded.startsWith('bron') || folded.startsWith('burun')) {
      return 'BRONZE';
    }
    if (folded.startsWith('sil') || folded.startsWith('gum')) return 'SILVER';
    if (folded.startsWith('gold') || folded.startsWith('qiz')) return 'GOLD';
    if (folded.startsWith('plat')) return 'PLATINUM';
    if (folded.startsWith('dia') || folded.startsWith('almaz')) {
      return 'DIAMOND';
    }
    return null;
  }
}

/// Localized rank title, for example "Qızıl II". Unknown labels stay as written.
String? leaderboardRankTitle(String? raw) {
  final trimmed = raw?.trim() ?? '';
  if (trimmed.isEmpty) return null;
  final mark = RankMark.parse(trimmed);
  if (mark == null) return trimmed;
  final name = switch (mark.tier) {
    'SILVER' => 'home_rank_silver'.tr,
    'GOLD' => 'home_rank_gold'.tr,
    'PLATINUM' => 'home_rank_platinum'.tr,
    'DIAMOND' => 'home_rank_diamond'.tr,
    _ => 'home_rank_bronze'.tr,
  };
  return mark.roman.isEmpty ? name : '$name ${mark.roman}';
}
