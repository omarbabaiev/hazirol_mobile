import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/json_read.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';

class ApiLeaderboardRepository implements LeaderboardRepository {
  ApiLeaderboardRepository({
    required ApiClient client,
    required AuthRepository auth,
  })  : _client = client,
        _auth = auth;

  final ApiClient _client;
  final AuthRepository _auth;

  @override
  Future<LeaderboardBoardData> getBoard(LeaderboardPeriod period) async {
    final path = switch (period) {
      LeaderboardPeriod.weekly => ApiConstants.leaderboardWeekly,
      LeaderboardPeriod.monthly => ApiConstants.leaderboardMonthly,
      LeaderboardPeriod.allTime => ApiConstants.leaderboardAllTime,
    };

    final json = await _client.get(path, auth: true);
    if (json == null) {
      return LeaderboardBoardData(
        period: period,
        entries: const [],
        isMock: false,
      );
    }

    final currentUser = _auth.currentUser;
    final rawEntries = jList(json['entries'], _EntryDto.fromJson)
      ..sort((a, b) => a.position.compareTo(b.position));

    final entries = <LeaderboardEntry>[
      for (final e in rawEntries)
        () {
          final isMe =
              currentUser != null && e.userId == currentUser.id;
          return LeaderboardEntry(
            id: e.userId,
            name: _publicName(
              isMe: isMe,
              apiDisplayName: e.displayName,
              fallbackUser: currentUser,
            ),
            xp: e.xp,
            position: e.position,
            rankLabel: e.rankLabel,
            isCurrentUser: isMe,
          );
        }(),
    ];

    final meMap = jMap(json['me']);
    final mePos = jIntOrNull(meMap?['position']) ??
        () {
          final idx = entries.indexWhere((e) => e.isCurrentUser);
          return idx >= 0 ? entries[idx].position : null;
        }();
    final meXp = jInt(meMap?['xp']);
    final eligible = jBool(meMap?['eligible'], true);

    return LeaderboardBoardData(
      period: period,
      since: DateTime.tryParse(jStr(json['since']) ?? '')?.toUtc(),
      entries: entries,
      myPosition: mePos,
      myXp: meXp,
      eligible: eligible,
      isMock: false,
    );
  }

  String _publicName({
    required bool isMe,
    required String apiDisplayName,
    required dynamic fallbackUser,
  }) {
    if (isMe && fallbackUser != null) {
      final full = fallbackUser.fullName as String;
      final username = fallbackUser.username as String;
      if (full.isNotEmpty &&
          (username.isEmpty ||
              apiDisplayName.isEmpty ||
              apiDisplayName.toLowerCase() == username.toLowerCase() ||
              apiDisplayName.contains('@'))) {
        return full;
      }
    }
    return apiDisplayName.isNotEmpty ? apiDisplayName : 'İstifadəçi';
  }
}

class _EntryDto {
  const _EntryDto({
    required this.position,
    required this.userId,
    required this.displayName,
    required this.xp,
    this.rankLabel,
  });

  final int position;
  final String userId;
  final String displayName;
  final int xp;
  final String? rankLabel;

  factory _EntryDto.fromJson(Map<String, dynamic> json) => _EntryDto(
        position: jInt(json['position']),
        userId: jStr(json['userId']) ?? '',
        displayName: jStr(json['displayName']) ?? '',
        xp: jInt(json['xp']),
        rankLabel: jStr(json['rankLabel']),
      );
}
