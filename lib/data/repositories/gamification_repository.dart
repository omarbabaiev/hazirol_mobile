import 'package:hazirol_mobile/core/constants/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/data/models/gamification_models.dart';
import 'package:hazirol_mobile/data/models/json_read.dart';

class GamificationRepository {
  GamificationRepository(this._client);

  final ApiClient _client;

  Future<GamificationProfile> getProfile({String? trackId}) async {
    final json = await _client.get(
      ApiConstants.gamificationProfile,
      auth: true,
      headers: _trackHeader(trackId),
    );
    return json == null
        ? const GamificationProfile()
        : GamificationProfile.fromJson(json);
  }

  Map<String, String>? _trackHeader(String? trackId) {
    if (trackId == null || trackId.isEmpty) return null;
    return {'X-Track-Id': trackId};
  }

  Future<CheckInResult> checkIn() async {
    final json = await _client.post(ApiConstants.checkIn, auth: true);
    return json == null
        ? const CheckInResult(firstToday: false, xpGained: 0)
        : CheckInResult.fromJson(json);
  }

  Future<LeaderboardBoard> getDailyLeaderboard() => _board(
        ApiConstants.leaderboardDaily,
      );

  Future<LeaderboardBoard> getWeeklyLeaderboard() => _board(
        ApiConstants.leaderboardWeekly,
      );

  Future<LeaderboardBoard> getMonthlyLeaderboard() => _board(
        ApiConstants.leaderboardMonthly,
      );

  Future<LeaderboardBoard> getYearlyLeaderboard() => _board(
        ApiConstants.leaderboardYearly,
      );

  Future<LeaderboardBoard> getAllTimeLeaderboard() => _board(
        ApiConstants.leaderboardAllTime,
      );

  Future<List<XpEntry>> getXpHistory({int page = 0, int size = 50}) async {
    final list = await _client.getList(
      ApiConstants.xpHistory,
      auth: true,
      query: {'page': '$page', 'size': '$size'},
    );
    return jList(list, XpEntry.fromJson);
  }

  Future<LeaderboardBoard> _board(String path) async {
    final json = await _client.get(path, auth: true);
    return json == null
        ? const LeaderboardBoard()
        : LeaderboardBoard.fromJson(json);
  }
}
