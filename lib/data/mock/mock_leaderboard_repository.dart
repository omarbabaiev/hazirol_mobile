import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';

class MockLeaderboardRepository implements LeaderboardRepository {
  MockLeaderboardRepository({
    required AuthRepository auth,
    required RewardRepository rewards,
    this.weeklyXp,
  })  : _auth = auth,
        _rewards = rewards;

  final AuthRepository _auth;
  final RewardRepository _rewards;
  final int Function()? weeklyXp;

  static const sampleCompetitors = [
    LeaderboardEntry(
        id: 'l1', name: 'Aysel Məmmədova', xp: 940, streakDays: 14),
    LeaderboardEntry(id: 'l10', name: 'Ömər', xp: 890, streakDays: 5),
    LeaderboardEntry(id: 'l2', name: 'Tural Əliyev', xp: 810, streakDays: 9),
    LeaderboardEntry(id: 'l3', name: 'Nigar Həsənova', xp: 695, streakDays: 11),
    LeaderboardEntry(id: 'l9', name: 'Əli', xp: 545, streakDays: 3),
    LeaderboardEntry(id: 'l4', name: 'Murad Quliyev', xp: 540, streakDays: 6),
    LeaderboardEntry(id: 'l5', name: 'Fidan Rzayeva', xp: 430, streakDays: 5),
    LeaderboardEntry(id: 'l6', name: 'Rəşad Kərimov', xp: 320, streakDays: 4),
    LeaderboardEntry(id: 'l7', name: 'Səbinə Vəliyeva', xp: 215, streakDays: 3),
    LeaderboardEntry(id: 'l8', name: 'Elmir Nəsirov', xp: 140, streakDays: 2),
    LeaderboardEntry(id: 'l11', name: 'Günel Əliyeva', xp: 110, streakDays: 2),
    LeaderboardEntry(id: 'l12', name: 'Kamran Həsənov', xp: 95, streakDays: 1),
    LeaderboardEntry(id: 'l13', name: 'Ləman Qasımova', xp: 80, streakDays: 1),
    LeaderboardEntry(id: 'l14', name: 'Nicat Məmmədov', xp: 65, streakDays: 1),
    LeaderboardEntry(id: 'l15', name: 'Zəhra İsmayılova', xp: 45, streakDays: 1),
    LeaderboardEntry(id: 'l16', name: 'Orxan Babayev', xp: 20, streakDays: 1),
  ];

  static const _promotionZoneSize = 10;
  static const _demotionZoneSize = 5;

  @override
  Future<LeaderboardBoardData> getBoard(LeaderboardPeriod period) async {
    final user = _auth.currentUser;
    final list = <LeaderboardEntry>[
      for (final item in sampleCompetitors)
        LeaderboardEntry(
          id: item.id,
          name: item.name,
          xp: item.xp,
          streakDays: item.streakDays,
        ),
    ];

    if (user != null) {
      final fullName =
          [user.name, user.surname].where((s) => s.trim().isNotEmpty).join(' ');
      list.add(
        LeaderboardEntry(
          id: user.id,
          name: fullName.isEmpty ? 'Sən' : fullName,
          xp: weeklyXp?.call() ?? 0,
          streakDays: _rewards.state.streak,
          isCurrentUser: true,
        ),
      );
    }

    list.sort((a, b) => b.xp.compareTo(a.xp));

    final total = list.length;
    final ranked = <LeaderboardEntry>[
      for (var i = 0; i < total; i++)
        () {
          final rank = i + 1;
          final zone = rank <= _promotionZoneSize
              ? LeagueZone.promotion
              : rank > total - _demotionZoneSize
                  ? LeagueZone.demotion
                  : LeagueZone.safe;
          return LeaderboardEntry(
            id: list[i].id,
            name: list[i].name,
            xp: list[i].xp,
            position: rank,
            streakDays: list[i].streakDays,
            rankTier: 'GOLD',
            zone: zone,
            isCurrentUser: list[i].isCurrentUser,
          );
        }(),
    ];

    final meIndex = ranked.indexWhere((e) => e.isCurrentUser);
    final now = BakuClock.now();
    final monday = BakuClock.monday(now);
    final nextMonday = monday.add(const Duration(days: 7));

    return LeaderboardBoardData(
      period: LeaderboardPeriod.weekly,
      status: LeagueBoardStatus.active,
      since: monday.subtract(const Duration(hours: 4)),
      endsAt: nextMonday.subtract(const Duration(hours: 4)),
      cohortId: 'mock-gold-cohort',
      cohortSize: 30,
      promotionZoneSize: _promotionZoneSize,
      demotionZoneSize: _demotionZoneSize,
      entries: ranked,
      myPosition: meIndex >= 0 ? meIndex + 1 : null,
      myXp: meIndex >= 0 ? ranked[meIndex].xp : 0,
      myRankTier: 'GOLD',
      eligible: true,
      isMock: true,
    );
  }

  @override
  Future<void> acknowledgeResult(String resultId) async {}
}
