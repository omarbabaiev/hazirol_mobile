import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/json_read.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_style.dart';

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
      LeaderboardPeriod.daily => ApiConstants.leaderboardDaily,
      LeaderboardPeriod.weekly => ApiConstants.leaderboardWeekly,
      LeaderboardPeriod.monthly => ApiConstants.leaderboardMonthly,
      LeaderboardPeriod.yearly => ApiConstants.leaderboardYearly,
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
    final meMap = jMap(json['me']);
    final mePosition = jIntOrNull(meMap?['position']);
    final meXp = jIntOrNull(meMap?['xp']);
    final eligible = jBool(meMap?['eligible'], true);
    final currentUserId = jStr(currentUser?.id);
    var listedSelf =
        rawEntries.where((entry) => entry.userId == currentUserId).firstOrNull;
    if (listedSelf == null &&
        currentUser != null &&
        eligible &&
        mePosition != null &&
        mePosition > 0 &&
        meXp != null) {
      // The session ID can differ from the leaderboard ID. Use the signed-in
      // player's snapshot only when it identifies a single row.
      final meUsername = jStr(meMap?['username']) ?? jStr(currentUser.username);
      final meName = jStr(meMap?['displayName']) ?? currentUser.fullName;
      final matches = rawEntries
          .where((entry) {
            if (entry.position != mePosition || entry.xp != meXp) return false;
            if (meUsername != null && entry.username != null) {
              return entry.username == meUsername;
            }
            return entry.displayName.trim() == meName.trim();
          })
          .take(2)
          .toList();
      if (matches.length == 1) listedSelf = matches.single;
    }

    final entries = <LeaderboardEntry>[
      for (final e in rawEntries)
        () {
          final isMe = e == listedSelf;
          return LeaderboardEntry(
            id: e.userId,
            name: _publicName(
              isMe: isMe,
              apiDisplayName: e.displayName,
              fallbackUser: currentUser,
            ),
            xp: e.xp,
            position: e.position,
            streakDays: e.streakDays,
            rankLabel: e.rankLabel,
            rankTier: e.rankTier,
            rankDivision: e.rankDivision,
            isCurrentUser: isMe,
            avatar: e.avatar,
            photoFileId: e.photoFileId,
          );
        }(),
    ];

    final meAvatar = AvatarStyle.tryParse(meMap?['avatar']);
    final mePhotoFileId =
        jStr(meMap?['photoFileId']) ?? jStr(meMap?['profilePhotoFileId']);

    return LeaderboardBoardData(
      period: period,
      since: DateTime.tryParse(jStr(json['since']) ?? '')?.toUtc(),
      entries: entries,
      myPosition: mePosition ?? listedSelf?.position,
      myXp: jInt(meMap?['xp']),
      myAvatar: meAvatar,
      myPhotoFileId: mePhotoFileId,
      myRankLabel: jStr(meMap?['rankLabel']),
      myRankTier: jStr(meMap?['rankTier']),
      myStreakDays: jIntOrNull(meMap?['streakDays']),
      previousPosition: jIntOrNull(meMap?['previousPosition']),
      bestPositionThisWeek: jIntOrNull(meMap?['bestPositionThisWeek']),
      promotedFromTier: jStr(meMap?['promotedFromTier']),
      completedDistinctQuizzes: jIntOrNull(meMap?['completedDistinctQuizzes']),
      requiredQuizzesForEligibility:
          jIntOrNull(meMap?['requiredQuizzesForEligibility']),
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
    this.username,
    this.streakDays,
    this.rankLabel,
    this.rankTier,
    this.rankDivision,
    this.photoFileId,
    this.avatar,
  });

  final int position;
  final String userId;
  final String displayName;
  final int xp;
  final String? username;
  final int? streakDays;
  final String? rankLabel;
  final String? rankTier;
  final int? rankDivision;
  final String? photoFileId;
  final AvatarStyle? avatar;

  factory _EntryDto.fromJson(Map<String, dynamic> json) {
    final full =
        '${jStr(json['name']) ?? ''} ${jStr(json['surname']) ?? ''}'.trim();
    final username = jStr(json['username']);
    final display =
        jStr(json['displayName']) ?? (full.isNotEmpty ? full : username ?? '');
    return _EntryDto(
      position: jInt(json['position']),
      userId: jStr(json['userId']) ?? '',
      displayName: display,
      xp: jInt(json['xp']),
      username: username,
      streakDays: jIntOrNull(json['streakDays']),
      rankLabel: jStr(json['rankLabel']),
      rankTier: jStr(json['rankTier']),
      rankDivision: jIntOrNull(json['rankDivision']),
      photoFileId:
          jStr(json['photoFileId']) ?? jStr(json['profilePhotoFileId']),
      avatar: AvatarStyle.tryParse(json['avatar']),
    );
  }
}
