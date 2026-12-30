import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

ApiSocialRepository _api(Future<Object> Function(http.Request) reply) {
  final client = ApiClient(
    tokenProvider: () => 'test',
    httpClient: MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer test');
      return http.Response(jsonEncode(await reply(request)), 200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    }),
  );
  return ApiSocialRepository(client: client);
}

void main() {
  test('Question images and the selected label round trip through the API',
      () async {
    final question = {
      'questionId': 'q',
      'text': 'Hansıdır?',
      'imageUrl': '/q.png',
      'options': [
        {'label': 'A', 'text': '5'},
        {'label': 'B', 'imageUrl': '/b.png'},
      ],
    };
    final social = _api((request) async {
      if (request.method == 'GET') {
        expect(request.url.path, '/api/v1/social/feed');
        expect(request.url.queryParameters['cursor'], 'after+id');
        return {
          'items': [
            {'id': 'p', 'type': 'DAILY_QUESTION', 'dailyQuestion': question}
          ]
        };
      }
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/social/posts/p/answer');
      expect(jsonDecode(request.body), {'selectedLabel': 'B'});
      return {
        ...question,
        'answered': true,
        'selectedLabel': 'B',
        'correctLabel': 'A',
        'correct': false,
        'earnedXp': 0,
      };
    });
    final page = await social.getFeed(cursor: 'after+id');
    final daily = page.items.single.dailyQuestion!;
    expect(daily.valid, isTrue);
    expect(daily.imageUrl, '/q.png');
    expect(daily.options.last.imageUrl, '/b.png');
    final result = await social.answerDailyQuestion('p', 'B');
    expect(result.answered, isTrue);
    expect(result.correct, isFalse);
    expect(result.earnedXp, 0);
  });
  test('Invalid activity counts and mismatched public profiles fail closed',
      () async {
    final social = _api((_) async => {'userId': 'other', 'items': []});
    await expectLater(
        social.getPublicProfile('expected'), throwsFormatException);
    await expectLater(social.getActivity(), throwsFormatException);
  });
  test('Admin Post shape does not turn into a fake achievement', () async {
    final social = _api((_) async => {
          'items': [
            {
              'id': 'p',
              'authorId': 'a',
              'type': 'MEDAL_EARNED',
              'postedAt': '2026-12-28T05:00:00Z'
            }
          ]
        });
    await expectLater(social.getFeed(), throwsA(isA<ApiException>()));
  });
  test(
      'Opposite pending follow actions for one ID are serialized across screens',
      () async {
    final pending = Completer<Object>();
    final calls = <String>[];
    final social = _api((request) async {
      calls.add(request.method);
      if (request.method == 'POST') return pending.future;
      return {'userId': 'a', 'isFollowing': false};
    });
    final follow = social.follow('a');
    await expectLater(social.unfollow('a'), throwsA(isA<ApiException>()));
    pending.complete({'userId': 'a', 'isFollowing': true});
    expect((await follow).isFollowing, isTrue);
    expect((await social.unfollow('a')).isFollowing, isFalse);
    expect(calls, ['POST', 'DELETE']);
  });

  test('Public profile parses visibility, block flag, sharePath and weekly progress', () async {
    final social = _api((request) async {
      expect(request.url.path, '/api/v1/gamification/users/u1/public');
      return {
        'userId': 'u1',
        'displayName': 'Kamila',
        'username': 'kamila94',
        'isFollowing': false,
        'followsMe': true,
        'isBlocked': true,
        'profileVisibility': 'PRIVATE',
        'sharePath': null,
        'activeTracks': [
          {
            'trackId': 't1',
            'code': 'MAGISTRATURA',
            'name': 'Magistratura',
            'iconKey': 'graduation',
            'accentKey': 'general',
            'isActive': true,
            'readinessScore': 74,
          }
        ],
      };
    });
    final profile = await social.getPublicProfile('u1');
    expect(profile.followsMe, isTrue);
    expect(profile.isBlocked, isTrue);
    expect(profile.isPrivate, isTrue);
    expect(profile.sharePath, isNull);
    expect(profile.primaryTrack?.readinessScore, 74);
  });

  test('Server block and structured report hit the right endpoints', () async {
    final seen = <String>[];
    final social = _api((request) async {
      seen.add('${request.method} ${request.url.path}');
      if (request.method == 'GET' && request.url.path == '/api/v1/social/blocks') {
        return [
          {
            'userId': 'u2',
            'displayName': 'Emin',
            'username': 'emin',
            'blockedAt': '2026-12-29T12:00:00Z',
          }
        ];
      }
      if (request.url.path == '/api/v1/social/users/u2/report') {
        expect(jsonDecode(request.body), {
          'reasonCode': 'INAPPROPRIATE_PROFILE',
          'source': 'PUBLIC_PROFILE',
          'note': 'Uyğunsuz ad',
        });
      }
      return {};
    });
    await social.blockUser('u2');
    final blocked = await social.getBlockedUsers();
    expect(blocked.single.userId, 'u2');
    await social.unblockUser('u2');
    await social.reportUser(
      'u2',
      reasonCode: 'INAPPROPRIATE_PROFILE',
      source: 'PUBLIC_PROFILE',
      note: 'Uyğunsuz ad',
    );
    expect(seen, [
      'POST /api/v1/social/users/u2/block',
      'GET /api/v1/social/blocks',
      'DELETE /api/v1/social/users/u2/block',
      'POST /api/v1/social/users/u2/report',
    ]);
  });

  test('Feed audience preferences GET and PATCH match backend contract',
      () async {
    final seen = <String>[];
    final social = _api((request) async {
      seen.add('${request.method} ${request.url.path}');
      if (request.method == 'PATCH') {
        expect(jsonDecode(request.body), {'feedAudience': 'ONLY_ME'});
        return {'feedAudience': 'ONLY_ME'};
      }
      return {'feedAudience': 'FOLLOWERS'};
    });
    expect(await social.getFeedAudience(), 'FOLLOWERS');
    expect(await social.setFeedAudience('ONLY_ME'), 'ONLY_ME');
    expect(seen, [
      'GET /api/v1/social/preferences',
      'PATCH /api/v1/social/preferences',
    ]);
  });
}
