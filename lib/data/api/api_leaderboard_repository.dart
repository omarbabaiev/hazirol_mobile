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
    final viewer = _auth.currentUser;
    final json = await _client.get(ApiConstants.leaguesCurrent, auth: true);
    if (_auth.currentUser?.id != viewer?.id ||
        _auth.currentUser?.activeTrackId != viewer?.activeTrackId) {
      throw StateError('Leaderboard session changed');
    }
    if (json == null) {
      throw const FormatException('Invalid league response');
    }

    final status = LeagueBoardStatus.fromApi(jStr(json['status']));
    if (status == LeagueBoardStatus.active && json['entries'] is! List) {
      throw const FormatException('Invalid league entries response');
    }

    final currentUser = _auth.currentUser;
    final rawEntries = jList(json['entries'], _EntryDto.fromJson)
      ..sort((a, b) => a.position.compareTo(b.position));
    final meMap = jMap(json['me']);
    final challenge = jMap(json['pairChallenge']);
    final mePosition = jIntOrNull(meMap?['position']);
    final meXp =
        jIntOrNull(meMap?['weeklyXp']) ?? jIntOrNull(meMap?['xp']);
    final eligible = status != LeagueBoardStatus.locked &&
        jBool(meMap?['eligible'], true);
    final explicitId = jStr(meMap?['userId']);
    final currentUserId = explicitId ?? jStr(currentUser?.id);

    var listedSelf =
        rawEntries.where((entry) => entry.isMe).firstOrNull ??
            rawEntries
                .where((entry) =>
                    currentUserId != null && entry.userId == currentUserId)
                .firstOrNull;
    if (listedSelf == null &&
        explicitId == null &&
        currentUser != null &&
        eligible &&
        mePosition != null &&
        mePosition > 0 &&
        meXp != null) {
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

    final tier =
        jStr(json['tier']) ?? jStr(meMap?['tier']) ?? jStr(meMap?['rankTier']);
    final entries = <LeaderboardEntry>[
      for (final e in rawEntries)
        () {
          final isMe = e == listedSelf;
          return LeaderboardEntry(
            id: e.userId,
            username: e.username,
            name: _publicName(
              isMe: isMe,
              apiDisplayName: e.displayName,
              fallbackUser: currentUser,
            ),
            xp: e.xp,
            position: e.position,
            streakDays: e.streakDays,
            rankTier: tier,
            zone: e.zone,
            isCurrentUser: isMe,
            isBot: e.isBot,
            publicProfileEnabled: e.publicProfileEnabled,
            avatar: e.avatar,
            photoFileId: e.photoFileId,
          );
        }(),
    ];

    final meAvatar = AvatarStyle.tryParse(meMap?['avatar']);
    final mePhotoFileId =
        jStr(meMap?['photoFileId']) ?? jStr(meMap?['profilePhotoFileId']);

    final levels = challenge?['levelXp'];
    final cost = jIntOrNull(challenge?['energyCost']);
    final maxXp = jIntOrNull(challenge?['maxXp']);
    final validChallenge = levels is List &&
        levels.isNotEmpty &&
        levels.every((v) => v is int && v >= 0) &&
        cost != null &&
        cost >= 0 &&
        maxXp != null &&
        maxXp > 0;

    final pendingResult = _parsePendingResult(jMap(json['pendingResult']));
    final previousPodium = _parsePreviousPodium(jMap(json['previousPodium']));

    return LeaderboardBoardData(
      period: LeaderboardPeriod.weekly,
      status: status,
      weekId: jStr(json['weekId']),
      since: DateTime.tryParse(
              jStr(json['startsAt']) ?? jStr(json['since']) ?? '')
          ?.toUtc(),
      endsAt: DateTime.tryParse(jStr(json['endsAt']) ?? '')?.toUtc(),
      cohortId: jStr(json['cohortId']),
      cohortSize: jIntOrNull(json['cohortSize']) ?? 30,
      promotionZoneSize: jIntOrNull(json['promotionZoneSize']) ?? 0,
      demotionZoneSize: jIntOrNull(json['demotionZoneSize']) ?? 0,
      entries: entries,
      myPosition: mePosition ?? listedSelf?.position,
      myXp: meXp ?? listedSelf?.xp ?? 0,
      myAvatar: meAvatar,
      myPhotoFileId: mePhotoFileId,
      myRankTier: tier,
      myStreakDays: jIntOrNull(meMap?['streakDays']),
      previousPosition: jIntOrNull(meMap?['previousPosition']),
      bestPositionThisWeek: jIntOrNull(meMap?['bestPositionThisWeek']),
      promotedFromTier: pendingResult?.outcome == LeagueOutcome.promoted
          ? pendingResult?.fromTier
          : null,
      completedDistinctQuizzes: jIntOrNull(meMap?['completedDistinctQuizzes']),
      requiredQuizzesForEligibility:
          jIntOrNull(meMap?['requiredQuizzesForEligibility']),
      eligible: eligible,
      isMock: false,
      pendingResult: pendingResult,
      previousPodium: previousPodium,
      pairChallengeEnabled: validChallenge && challenge?['enabled'] == true,
      pairChallengeEnergyCost: cost ?? 0,
      pairChallengeMaxXp: maxXp ?? 0,
      pairChallengeLevelXp: validChallenge ? List<int>.from(levels) : const [],
      pairChallengeAnimationEnabled:
          jBool(challenge?['entranceAnimationEnabled'], true),
    );
  }

  @override
  Future<void> acknowledgeResult(String resultId) async {
    await _client.post(
      ApiConstants.leagueResultAcknowledge(resultId),
      auth: true,
    );
  }

  /// Fetches past finalized weekly league results for the signed-in user.
  Future<List<WeeklyLeagueResult>> fetchResultsHistory() async {
    final list = await _client.getList(
      ApiConstants.leagueResultsHistory,
      auth: true,
    );
    return list
        .map(jMap)
        .whereType<Map<String, dynamic>>()
        .map(_parsePendingResult)
        .whereType<WeeklyLeagueResult>()
        .toList();
  }

  WeeklyLeagueResult? _parsePendingResult(Map<String, dynamic>? map) {
    if (map == null) return null;
    final resultId = jStr(map['resultId']);
    final fromTier = jStr(map['fromTier']);
    final toTier = jStr(map['toTier']);
    if (resultId == null || fromTier == null || toTier == null) return null;
    return WeeklyLeagueResult(
      resultId: resultId,
      weekId: jStr(map['weekId']) ?? '',
      fromTier: fromTier,
      toTier: toTier,
      outcome: LeagueOutcome.fromApi(jStr(map['outcome'])),
      finalPosition: jInt(map['finalPosition']),
      finalXp: jInt(map['finalXp']),
      cohortMemberCount: jIntOrNull(map['cohortMemberCount']) ?? 30,
      rewardDiamonds: jInt(map['rewardDiamonds']),
      podium: jList(map['podium'], _parsePodiumMember),
    );
  }

  PreviousWeekPodium? _parsePreviousPodium(Map<String, dynamic>? map) {
    if (map == null) return null;
    final top = jList(map['top'], _parsePodiumMember);
    if (top.isEmpty) return null;
    final finalizedAt =
        DateTime.tryParse(jStr(map['finalizedAt']) ?? '')?.toUtc() ??
            DateTime.now().toUtc();
    return PreviousWeekPodium(
      weekId: jStr(map['weekId']) ?? '',
      tier: jStr(map['tier']) ?? 'BRONZE',
      finalizedAt: finalizedAt,
      myPosition: jIntOrNull(map['myPosition']),
      myXp: jIntOrNull(map['myXp']),
      top: top,
    );
  }

  static LeaguePodiumMember _parsePodiumMember(Map<String, dynamic> json) {
    return LeaguePodiumMember(
      rank: jInt(json['rank']),
      userId: jStr(json['userId']) ?? '',
      displayName: jStr(json['displayName']) ?? 'İstifadəçi',
      xp: jIntOrNull(json['xp']) ?? jInt(json['weeklyXp']),
      isMe: jBool(json['isMe'], false),
      photoFileId:
          jStr(json['photoFileId']) ?? jStr(json['profilePhotoFileId']),
      avatar: AvatarStyle.tryParse(json['avatar']),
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
    this.zone,
    this.isMe = false,
    this.isBot = false,
    this.publicProfileEnabled = true,
    this.photoFileId,
    this.avatar,
  });

  final int position;
  final String userId;
  final String displayName;
  final int xp;
  final String? username;
  final int? streakDays;
  final LeagueZone? zone;
  final bool isMe;
  final bool isBot;
  final bool publicProfileEnabled;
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
      xp: jIntOrNull(json['weeklyXp']) ?? jInt(json['xp']),
      username: username,
      streakDays: jIntOrNull(json['streakDays']),
      zone: LeagueZone.fromApi(jStr(json['zone'])),
      isMe: jBool(json['isMe'], false),
      isBot: jBool(json['isBot'], false),
      publicProfileEnabled: jBool(json['publicProfileEnabled'], true),
      photoFileId:
          jStr(json['photoFileId']) ?? jStr(json['profilePhotoFileId']),
      avatar: AvatarStyle.tryParse(json['avatar']),
    );
  }
}
