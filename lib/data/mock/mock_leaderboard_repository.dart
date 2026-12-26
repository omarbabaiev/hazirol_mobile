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
    LeaderboardEntry(id: 'l9', name: 'Əli', xp: 545, streakDays: 3),
    LeaderboardEntry(id: 'l10', name: 'Ömər', xp: 890, streakDays: 5),
    LeaderboardEntry(
        id: 'l1', name: 'Aysel Məmmədova', xp: 940, streakDays: 14),
    LeaderboardEntry(id: 'l2', name: 'Tural Əliyev', xp: 810, streakDays: 9),
    LeaderboardEntry(id: 'l3', name: 'Nigar Həsənova', xp: 695, streakDays: 11),
    LeaderboardEntry(id: 'l4', name: 'Murad Quliyev', xp: 540, streakDays: 6),
    LeaderboardEntry(id: 'l5', name: 'Fidan Rzayeva', xp: 430, streakDays: 5),
    LeaderboardEntry(id: 'l6', name: 'Rəşad Kərimov', xp: 320, streakDays: 4),
    LeaderboardEntry(id: 'l7', name: 'Səbinə Vəliyeva', xp: 215, streakDays: 3),
    LeaderboardEntry(id: 'l8', name: 'Elmir Nəsirov', xp: 140, streakDays: 2),
  ];

  @override
  Future<LeaderboardBoardData> getBoard(LeaderboardPeriod period) async {
    final user = _auth.currentUser;
    final multiplier = switch (period) {
      LeaderboardPeriod.daily => 1,
      LeaderboardPeriod.weekly => 1,
      LeaderboardPeriod.monthly => 3,
      LeaderboardPeriod.yearly => 5,
      LeaderboardPeriod.allTime => 6,
    };

    final list = <LeaderboardEntry>[
      for (final item in sampleCompetitors)
        LeaderboardEntry(
          id: item.id,
          name: item.name,
          xp: item.xp * multiplier,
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
          xp: period == LeaderboardPeriod.weekly
              ? weeklyXp?.call() ?? 0
              : user.xpPoints,
          streakDays: _rewards.state.streak,
          isCurrentUser: true,
        ),
      );
    }

    list.sort((a, b) => b.xp.compareTo(a.xp));

    final ranked = <LeaderboardEntry>[
      for (var i = 0; i < list.length; i++)
        LeaderboardEntry(
          id: list[i].id,
          name: list[i].name,
          xp: list[i].xp,
          position: i + 1,
          streakDays: list[i].streakDays,
          isCurrentUser: list[i].isCurrentUser,
        ),
    ];

    final meIndex = ranked.indexWhere((e) => e.isCurrentUser);
    return LeaderboardBoardData(
      period: period,
      entries: ranked,
      myPosition: meIndex >= 0 ? meIndex + 1 : null,
      myXp: meIndex >= 0 ? ranked[meIndex].xp : 0,
      eligible: true,
      isMock: true,
    );
  }
}
