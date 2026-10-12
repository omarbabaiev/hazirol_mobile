import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/data/models/leaderboard_models.dart';

void main() {
  group('leaderboardGapXp', () {
    test('is null on first place', () {
      expect(
        leaderboardGapXp(rank: 1, points: 80, entries: const []),
        isNull,
      );
    });

    test('is the XP difference to the place above', () {
      final entries = [
        const LeaderboardEntry(rank: 3, name: 'A', points: 140),
        const LeaderboardEntry(rank: 4, name: 'B', points: 100),
      ];

      expect(
        leaderboardGapXp(rank: 4, points: 100, entries: entries),
        40,
      );
    });

    test('is null when the place above is not loaded', () {
      expect(
        leaderboardGapXp(
          rank: 20,
          points: 10,
          entries: const [
            LeaderboardEntry(rank: 1, name: 'A', points: 100),
          ],
        ),
        isNull,
      );
    });

    test('is zero when points are tied or already higher', () {
      expect(
        leaderboardGapXp(
          rank: 2,
          points: 50,
          entries: const [
            LeaderboardEntry(rank: 1, name: 'A', points: 50),
          ],
        ),
        0,
      );
      expect(
        leaderboardGapXp(
          rank: 2,
          points: 60,
          entries: const [
            LeaderboardEntry(rank: 1, name: 'A', points: 50),
          ],
        ),
        0,
      );
    });
  });

  test('formatLeaderboardXp groups thousands', () {
    expect(formatLeaderboardXp(1200), '1\u2009200');
    expect(formatLeaderboardXp(80), '80');
  });
}
