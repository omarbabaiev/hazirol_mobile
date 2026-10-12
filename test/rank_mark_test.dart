import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/modules/leaderboard/rank_mark.dart';

void main() {
  group('RankMark.parse', () {
    test('reads an English tier and roman division', () {
      final mark = RankMark.parse('Gold I');
      expect(mark?.tier, 'GOLD');
      expect(mark?.roman, 'I');
    });

    test('reads platinum and a numeric division', () {
      final mark = RankMark.parse('Platinum 2');
      expect(mark?.tier, 'PLATINUM');
      expect(mark?.roman, 'II');
    });

    test('reads Azerbaijani metal names', () {
      expect(RankMark.parse('Bürünc')?.tier, 'BRONZE');
      expect(RankMark.parse('Bürünc')?.roman, isEmpty);
      expect(RankMark.parse('Gümüş III')?.tier, 'SILVER');
      expect(RankMark.parse('Gümüş III')?.roman, 'III');
      expect(RankMark.parse('Qızıl')?.tier, 'GOLD');
      expect(RankMark.parse('Platin IV')?.tier, 'PLATINUM');
      expect(RankMark.parse('Platin IV')?.roman, 'IV');
      expect(RankMark.parse('Almaz')?.tier, 'DIAMOND');
    });

    test('returns null for an unknown label', () {
      expect(RankMark.parse(''), isNull);
      expect(RankMark.parse('Başlanğıc'), isNull);
    });
  });
}
