import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/data/api/api_pair_challenge.dart';
import 'package:hazirol_mobile/data/api/api_leaderboard_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'settings_flow_test.dart' show settingsDeps;

void main() {
  test(
      'Duolingo league contract parses zones, status, pendingResult, previousPodium, pairChallenge and acknowledge',
      () async {
    final deps = await settingsDeps();
    final acknowledgedIds = <String>[];
    final payload = <String, dynamic>{
      'weekId': '2026-W53',
      'startsAt': '2026-12-28T20:00:00Z',
      'endsAt': '2027-01-04T20:00:00Z',
      'status': 'ACTIVE',
      'tier': 'GOLD',
      'cohortId': 'cohort-gold-1',
      'cohortSize': 30,
      'promotionZoneSize': 10,
      'demotionZoneSize': 5,
      'entries': [
        {
          'userId': 'other',
          'displayName': 'Same',
          'position': 1,
          'weeklyXp': 42,
          'zone': 'PROMOTION',
          'isMe': false,
        },
        {
          'userId': 'self',
          'displayName': 'Same',
          'position': 1,
          'weeklyXp': 42,
          'zone': 'PROMOTION',
          'isMe': true,
        },
      ],
      'me': {
        'userId': 'self',
        'eligible': true,
        'completedDistinctQuizzes': 4,
        'requiredQuizzesForEligibility': 3,
        'tier': 'GOLD',
        'position': 1,
        'weeklyXp': 42,
      },
      'pendingResult': {
        'resultId': 'res-w52',
        'weekId': '2026-W52',
        'fromTier': 'SILVER',
        'toTier': 'GOLD',
        'outcome': 'PROMOTED',
        'finalPosition': 2,
        'finalXp': 890,
        'cohortMemberCount': 30,
        'rewardDiamonds': 20,
        'podium': [
          {'rank': 1, 'userId': 'u1', 'displayName': 'Aysel', 'xp': 1020},
        ],
      },
      'previousPodium': {
        'weekId': '2026-W52',
        'tier': 'SILVER',
        'finalizedAt': '2026-12-28T20:00:00Z',
        'myPosition': 2,
        'myXp': 890,
        'top': [
          {'rank': 1, 'userId': 'u1', 'displayName': 'Aysel', 'xp': 1020},
        ],
      },
      'pairChallenge': {
        'enabled': true,
        'energyCost': 7,
        'maxXp': 50,
        'levelXp': [20, 30],
      }
    };
    final repo = ApiLeaderboardRepository(
      auth: deps.authRepository,
      client: ApiClient(
        tokenProvider: () => 'token',
        httpClient: MockClient((req) async {
          if (req.url.path == ApiConstants.leaguesCurrent &&
              req.method == 'GET') {
            return http.Response(jsonEncode(payload), 200);
          }
          if (req.url.path == ApiConstants.leagueResultAcknowledge('res-w52') &&
              req.method == 'POST') {
            acknowledgedIds.add('res-w52');
            return http.Response(
                jsonEncode({'resultId': 'res-w52', 'acknowledged': true}), 200);
          }
          return http.Response('{}', 404);
        }),
      ),
    );
    final board = await repo.getBoard(LeaderboardPeriod.weekly);
    expect(board.status, LeagueBoardStatus.active);
    expect(board.myRankTier, 'GOLD');
    expect(board.promotionZoneSize, 10);
    expect(board.demotionZoneSize, 5);
    expect(board.pairChallengeEnergyCost, 7);
    expect(board.pairChallengeLevelXp, [20, 30]);
    expect(board.pairChallengeEnabled, isTrue);
    expect(board.requiredQuizzesForEligibility, 3);
    expect(board.myXp, 42);
    expect(board.visibleRows({'other'}).entries.single.isCurrentUser, isTrue);
    expect(board.entries.first.zone, LeagueZone.promotion);
    expect(board.pendingResult?.resultId, 'res-w52');
    expect(board.pendingResult?.outcome, LeagueOutcome.promoted);
    expect(board.pendingResult?.rewardDiamonds, 20);
    expect(board.previousPodium?.top.single.displayName, 'Aysel');

    await repo.acknowledgeResult('res-w52');
    expect(acknowledgedIds, ['res-w52']);

    payload.remove('pairChallenge');
    expect((await repo.getBoard(LeaderboardPeriod.weekly)).pairChallengeEnabled,
        isFalse);
  });

  test('NOT_JOINED status parses cleanly with empty entries', () async {
    final deps = await settingsDeps();
    final repo = ApiLeaderboardRepository(
      auth: deps.authRepository,
      client: ApiClient(
        tokenProvider: () => 'token',
        httpClient: MockClient((req) async => http.Response(
              jsonEncode({
                'weekId': '2026-W53',
                'status': 'NOT_JOINED',
                'tier': 'SILVER',
                'promotionZoneSize': 12,
                'demotionZoneSize': 5,
                'entries': const [],
                'me': {'eligible': true, 'tier': 'SILVER', 'weeklyXp': 0},
              }),
              200,
            )),
      ),
    );
    final board = await repo.getBoard(LeaderboardPeriod.weekly);
    expect(board.status, LeagueBoardStatus.notJoined);
    expect(board.myRankTier, 'SILVER');
    expect(board.entries, isEmpty);
  });

  test(
      'Pair start retries preserve request ID and only confirmed XP advances the level',
      () async {
    final keys = <String>[];
    var active = true;
    final cards = [
      for (int i = 0; i < 10; i++) {'id': 'card$i', 'face': i ~/ 2}
    ];
    final client = ApiClient(
        tokenProvider: () => 'token',
        httpClient: MockClient((r) async {
          final body = jsonDecode(r.body);
          if (r.url.path == ApiConstants.pairAttempts) {
            keys.add(r.headers['Idempotency-Key']!);
            expect(body['expectedEnergyCost'], 7);
            if (keys.length == 1) return http.Response('{}', 200);
            return http.Response(
                jsonEncode({'attemptId': 'game', 'level': 1, 'cards': cards}),
                200);
          }
          expect(r.url.path, ApiConstants.pairComplete('game', 1));
          expect(body['pairs'], hasLength(5));
          return http.Response(
              jsonEncode({
                'awardedXp': 20,
                'attemptXp': 20,
                'nextLevel': 2,
                'cards': cards
              }),
              200);
        }));
    final game = ApiPairChallenge(
        client, MemoryKeyValueStore(), 'user|track', 2, () => active);
    await expectLater(game.start(7), throwsFormatException);
    final round = await game.start(7);
    expect(keys, hasLength(2));
    expect(keys.first, keys.last);
    await expectLater(game.complete(round, []), throwsFormatException);
    final next = await game.complete(round, [
      for (int i = 0; i < 10; i += 2)
        (firstId: 'card$i', secondId: 'card${i + 1}')
    ]);
    expect(next.level, 2);
    expect(next.earned, 20);
    active = false;
    await expectLater(game.start(7), throwsStateError);
  });
}
