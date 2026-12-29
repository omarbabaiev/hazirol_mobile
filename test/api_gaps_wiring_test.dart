import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/api/api_extras_repository.dart';
import 'package:hazirol_mobile/data/api/api_leaderboard_repository.dart';
import 'package:hazirol_mobile/data/api/api_progress_repository.dart';
import 'package:hazirol_mobile/data/api/api_quiz_repository.dart';
import 'package:hazirol_mobile/data/api/api_reward_repository.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/energy/pro_purchase_coordinator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json'},
    );

void main() {
  test('diamondProducts extracts platform storeProductIds', () {
    final catalog = {
      'diamonds': [
        {
          'code': 'PACK_100',
          'diamonds': 100,
          'storeProductIds': {
            'GOOGLE': 'az.hazirol.diamonds.100',
            'APPLE': 'az.hazirol.ios.diamonds.100',
          },
        },
        {
          'code': 'PACK_UNCONFIGURED',
          'diamonds': 500,
        },
      ],
    };
    expect(diamondProducts(catalog, 'GOOGLE'),
        {'az.hazirol.diamonds.100': 'PACK_100'});
    expect(diamondProducts(catalog, 'APPLE'),
        {'az.hazirol.ios.diamonds.100': 'PACK_100'});
  });

  test('ApiQuizRepository.abandonAttempt calls POST /abandon and skips empty id',
      () async {
    final calls = <String>[];
    final client = ApiClient(
      tokenProvider: () => 'tok',
      httpClient: MockClient((req) async {
        calls.add('${req.method} ${req.url.path}');
        return _json({'attemptId': 'a-1', 'status': 'ABANDONED'});
      }),
    );
    final repo = ApiQuizRepository(client: client);
    await repo.abandonAttempt('   ');
    await repo.abandonAttempt('a-1');
    expect(calls, ['POST ${ApiConstants.attemptAbandon('a-1')}']);
  });

  test('ApiLeaderboardRepository.fetchResultsHistory parses finalized results',
      () async {
    final store = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    final client = ApiClient(
      tokenProvider: () => 'tok',
      httpClient: MockClient((req) async {
        expect(req.method, 'GET');
        expect(req.url.path, ApiConstants.leagueResultsHistory);
        return _json([
          {
            'resultId': 'res-1',
            'weekId': '2026-W52',
            'fromTier': 'SILVER',
            'toTier': 'GOLD',
            'outcome': 'PROMOTED',
            'finalPosition': 3,
            'finalXp': 940,
            'rewardDiamonds': 25,
          },
        ]);
      }),
    );
    final repo = ApiLeaderboardRepository(client: client, auth: auth);
    final history = await repo.fetchResultsHistory();
    expect(history, hasLength(1));
    expect(history.single.resultId, 'res-1');
    expect(history.single.toTier, 'GOLD');
    expect(history.single.rewardDiamonds, 25);
  });

  test('ApiExtrasRepository wires billing, legal, xp history, and notifications',
      () async {
    final seen = <String>[];
    final client = ApiClient(
      tokenProvider: () => 'tok',
      httpClient: MockClient((req) async {
        seen.add('${req.method} ${req.url.path}?${req.url.query}');
        if (req.url.path == ApiConstants.billingPurchases) {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['store'], 'GOOGLE');
          expect(body['productId'], 'az.hazirol.diamonds.100');
          expect(body['token'], 'purchase-tok');
          return _json({
            'productCode': 'PACK_100',
            'diamonds': 100,
            'diamondBalance': 140,
          });
        }
        if (req.url.path == ApiConstants.billingSubscriptionCancel) {
          return _json({'canceled': false, 'requiresStoreAction': true});
        }
        if (req.url.path == ApiConstants.billingPayments) {
          return _json([
            {'paymentId': 'p1', 'amount': 4.99, 'currency': 'AZN'}
          ]);
        }
        if (req.url.path == ApiConstants.billingPromoMine) {
          return _json({'active': [], 'old': []});
        }
        if (req.url.path == ApiConstants.legal('PRIVACY')) {
          return _json({'type': 'PRIVACY', 'title': 'Məxfilik', 'content': 'OK'});
        }
        if (req.url.path == ApiConstants.gamificationXpHistory) {
          return _json([
            {'reason': 'QUIZ', 'amount': 20}
          ]);
        }
        if (req.url.path == ApiConstants.notifications) {
          return _json([
            {'id': 'n1', 'title': 'Salam', 'body': 'Test'}
          ]);
        }
        return _json({}, 404);
      }),
    );
    final extras = ApiExtrasRepository(client: client);
    final purchase = await extras.verifyStorePurchase(
      store: 'GOOGLE',
      productId: 'az.hazirol.diamonds.100',
      token: 'purchase-tok',
    );
    expect(purchase?['diamonds'], 100);
    expect((await extras.cancelSubscription())?['requiresStoreAction'], true);
    expect(await extras.fetchPayments(), hasLength(1));
    expect((await extras.fetchMyPromoCodes())?['active'], isEmpty);
    expect((await extras.fetchLegalPage('PRIVACY'))?['content'], 'OK');
    expect(await extras.fetchXpHistory(), hasLength(1));
    expect(await extras.fetchNotifications(), hasLength(1));
    expect(seen, contains('POST ${ApiConstants.billingPurchases}?'));
    expect(seen, contains('POST ${ApiConstants.billingSubscriptionCancel}?'));
    expect(seen, contains('GET ${ApiConstants.billingPayments}?page=0&size=20'));
    expect(seen, contains('GET ${ApiConstants.billingPromoMine}?'));
    expect(seen, contains('GET ${ApiConstants.legal('PRIVACY')}?'));
    expect(seen,
        contains('GET ${ApiConstants.gamificationXpHistory}?page=0&size=20'));
    expect(seen, contains('GET ${ApiConstants.notifications}?page=0&size=20'));
  });

  test(
      'ApiRewardRepository shopPurchase sends itemCode without extra item key '
      'and ApiAuthRepository.fetchDiagnosticQuestions queries trackId',
      () async {
    final store = MemoryKeyValueStore();
    const trackUuid = '11111111-1111-1111-1111-111111111111';
    final requests = <Uri>[];
    Map<String, dynamic>? shopBody;
    final mockHttp = MockClient((req) async {
      requests.add(req.url);
      if (req.url.path == ApiConstants.googleMobile) {
        return _json({
          'accessToken': 'tok',
          'refreshToken': 'ref',
          'expiresIn': 3600,
        });
      }
      if (req.url.path == ApiConstants.me) {
        return _json({
          'id': 'u-1',
          'name': 'Test',
          'surname': 'User',
          'username': 'test_user',
        });
      }
      if (req.url.path == ApiConstants.myTracks) {
        return _json([
          {'trackId': trackUuid, 'active': true, 'name': 'Magistratura'}
        ]);
      }
      if (req.url.path == ApiConstants.catalogTracks) {
        return _json([
          {'id': trackUuid, 'code': 'MAG', 'name': 'Magistratura'}
        ]);
      }
      if (req.url.path == ApiConstants.gamificationProfile) {
        return _json({'userId': 'u-1', 'totalXp': 0});
      }
      if (req.url.path == ApiConstants.meOnboardingDiagnostic) {
        return _json({
          'trackId': trackUuid,
          'questions': [
            {'id': 'q1', 'text': '2+2?'}
          ],
        });
      }
      if (req.url.path == ApiConstants.shopPurchase) {
        shopBody = jsonDecode(req.body) as Map<String, dynamic>;
        return _json({
          'item': 'HINT',
          'itemCode': 'HINT',
          'balance': 85,
          'hintCount': 2,
        });
      }
      return _json({});
    });
    final auth = ApiAuthRepository(
      store: store,
      httpClient: mockHttp,
      googleIdTokenFetcher: () async => 'google-id-token',
      syncPostLoginWithServer: true,
    );
    await auth.signInWithGoogle();

    final diagnostic = await auth.fetchDiagnosticQuestions(trackUuid);
    expect(diagnostic?['trackId'], trackUuid);
    expect(
      requests.any((u) =>
          u.path == ApiConstants.meOnboardingDiagnostic &&
          u.queryParameters['trackId'] == trackUuid),
      isTrue,
    );

    final progress = LocalProgressRepository(store: store, auth: auth);
    final rewards = ApiRewardRepository(
      client: auth.client,
      store: store,
      auth: auth,
      catalog: MockCatalogRepository(progressRepository: progress),
    );
    expect(await rewards.purchase(ShopItem.hint), isTrue);
    expect(shopBody, isNotNull);
    expect(shopBody!['itemCode'], 'HINT');
    expect(shopBody!.containsKey('item'), isFalse);
    expect(shopBody!['idempotencyKey'], isA<String>());
  });

  test('ApiAuthRepository wires appleMobile, devices GET and DELETE', () async {
    final store = MemoryKeyValueStore();
    final calls = <String>[];
    final mockHttp = MockClient((req) async {
      calls.add('${req.method} ${req.url.path}');
      if (req.url.path == ApiConstants.appleMobile) {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body['identityToken'], 'apple-id-tok');
        expect(body['fullName'], {'givenName': 'Aynur', 'familyName': 'M'});
        return _json({
          'accessToken': 'tok',
          'refreshToken': 'ref',
          'expiresIn': 3600,
        });
      }
      if (req.url.path == ApiConstants.me) {
        return _json({'id': 'u-2', 'name': 'Aynur', 'surname': 'M'});
      }
      if (req.url.path == ApiConstants.myTracks) return _json([]);
      if (req.url.path == ApiConstants.catalogTracks) return _json([]);
      if (req.url.path == ApiConstants.gamificationProfile) {
        return _json({'userId': 'u-2', 'totalXp': 0});
      }
      if (req.url.path == ApiConstants.devices && req.method == 'GET') {
        return _json({'limit': 3, 'removalsLeft': 1, 'devices': []});
      }
      if (req.url.path == ApiConstants.myDevice('dev-1') &&
          req.method == 'DELETE') {
        return _json({'limit': 3, 'removalsLeft': 0, 'devices': []});
      }
      return _json({});
    });
    final auth = ApiAuthRepository(
      store: store,
      httpClient: mockHttp,
      syncPostLoginWithServer: true,
    );
    await auth.signInWithAppleToken(
      identityToken: 'apple-id-tok',
      givenName: 'Aynur',
      familyName: 'M',
    );
    expect((await auth.fetchDevices())?['limit'], 3);
    expect((await auth.removeDevice('dev-1'))?['removalsLeft'], 0);
    expect(calls, contains('POST ${ApiConstants.appleMobile}'));
    expect(calls, contains('GET ${ApiConstants.devices}'));
    expect(calls, contains('DELETE ${ApiConstants.myDevice('dev-1')}'));
  });

  test('ApiExtrasRepository wires remaining billing, banners, contact, and fileUrl',
      () async {
    final calls = <String>[];
    final client = ApiClient(
      tokenProvider: () => 'tok',
      httpClient: MockClient((req) async {
        calls.add('${req.method} ${req.url.path}?${req.url.query}');
        if (req.url.path == ApiConstants.billingPurchases) {
          return _json({'owned': []});
        }
        if (req.url.path == ApiConstants.billingSubscriptionSubject) {
          expect(jsonDecode(req.body)['subjectId'], 'sub-1');
          return _json({'tier': 'SINGLE_SUBJECT', 'subjectId': 'sub-1'});
        }
        if (req.url.path == ApiConstants.billingExamPackTopic('t-1')) {
          return _json({'topicId': 't-1', 'unlocked': true});
        }
        if (req.url.path == ApiConstants.mobileBanners) {
          return _json([
            {'id': 'b-1', 'placement': 'HOME_TOP'}
          ]);
        }
        if (req.url.path == ApiConstants.publicContactUs) {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['email'], 'a@b.az');
          return _json({'id': 'msg-1'});
        }
        if (req.url.path == ApiConstants.fileUrl('f-1')) {
          return _json({'url': 'https://cdn.hazirol.az/f-1'});
        }
        return _json({}, 404);
      }),
    );
    final extras = ApiExtrasRepository(client: client);
    expect(await extras.fetchPurchases(), {'owned': []});
    expect((await extras.changeSubscriptionSubject('sub-1'))?['subjectId'],
        'sub-1');
    expect((await extras.fetchTopicExamPack('t-1'))?['unlocked'], true);
    expect((await extras.unlockTopicExamPack('t-1'))?['unlocked'], true);
    expect(await extras.fetchBanners('HOME_TOP'), hasLength(1));
    expect(
      (await extras.sendPublicContactMessage(
        name: 'Aynur',
        email: 'a@b.az',
        message: 'Salam',
      ))?['id'],
      'msg-1',
    );
    expect((await extras.fetchFileUrl('f-1'))?['url'],
        'https://cdn.hazirol.az/f-1');
    expect(calls, contains('GET ${ApiConstants.billingPurchases}?'));
    expect(calls, contains('PUT ${ApiConstants.billingSubscriptionSubject}?'));
    expect(calls, contains('GET ${ApiConstants.billingExamPackTopic('t-1')}?'));
    expect(
        calls, contains('POST ${ApiConstants.billingExamPackTopic('t-1')}?'));
    expect(calls,
        contains('GET ${ApiConstants.mobileBanners}?placement=HOME_TOP'));
    expect(calls, contains('POST ${ApiConstants.publicContactUs}?'));
    expect(calls, contains('GET ${ApiConstants.fileUrl('f-1')}?'));
  });

  test('ApiProgressRepository wires goal, plan, prediction, saved, and notes',
      () async {
    final store = MemoryKeyValueStore();
    final calls = <String>[];
    final mockHttp = MockClient((req) async {
      calls.add('${req.method} ${req.url.path}?${req.url.query}');
      if (req.url.path == ApiConstants.progressGoal && req.method == 'GET') {
        return _json({'targetScorePct': 85, 'examDate': '2027-02-20'});
      }
      if (req.url.path == ApiConstants.progressGoal && req.method == 'PUT') {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body.containsKey('examDate'), isTrue);
        return _json(body);
      }
      if (req.url.path == ApiConstants.progressAnalytics) {
        return _json({'accuracyPct': 74});
      }
      if (req.url.path == ApiConstants.progressDailyPlan) {
        return _json({'items': []});
      }
      if (req.url.path == ApiConstants.progressExamPrep) {
        return _json({'active': true, 'daysLeft': 10});
      }
      if (req.url.path == ApiConstants.progressPrediction) {
        return _json({'predictedPct': 78, 'confidence': 'MEDIUM'});
      }
      if (req.url.path == ApiConstants.contentSaved && req.method == 'GET') {
        return _json([
          {'type': 'QUESTION', 'targetId': 'q-1'}
        ]);
      }
      if (req.url.path == ApiConstants.contentSavedIds) {
        return _json(['q-1']);
      }
      if (req.url.path == ApiConstants.contentSaved && req.method == 'POST') {
        return _json({});
      }
      if (req.url.path == ApiConstants.contentSavedItem('QUESTION', 'q-1')) {
        return _json({});
      }
      if (req.url.path == ApiConstants.topicNote('t-1')) {
        return _json({'text': 'Qeyd'});
      }
      return _json({});
    });
    final auth = ApiAuthRepository(
      store: store,
      httpClient: mockHttp,
      syncPostLoginWithServer: false,
    );
    final progress = ApiProgressRepository(
      client: auth.client,
      store: store,
      auth: auth,
    );
    expect((await progress.fetchExamGoal())?['targetScorePct'], 85);
    expect(
      (await progress.updateExamGoal(targetScorePct: 90, examDate: null))?[
          'targetScorePct'],
      90,
    );
    expect((await progress.fetchAnalytics())?['accuracyPct'], 74);
    expect((await progress.fetchDailyPlan())?['items'], isEmpty);
    expect((await progress.fetchExamPrep())?['daysLeft'], 10);
    expect((await progress.fetchPrediction())?['predictedPct'], 78);
    expect(await progress.fetchSavedItems(type: 'QUESTION'), hasLength(1));
    expect(await progress.fetchSavedIds('QUESTION'), ['q-1']);
    await progress.saveItem(type: 'QUESTION', targetId: 'q-1');
    await progress.unsaveItem(type: 'QUESTION', targetId: 'q-1');
    expect((await progress.fetchTopicNote('t-1'))?['text'], 'Qeyd');
    await progress.saveTopicNote('t-1', 'Yeni qeyd');
    expect(calls, contains('GET ${ApiConstants.progressGoal}?'));
    expect(calls, contains('PUT ${ApiConstants.progressGoal}?'));
    expect(calls, contains('GET ${ApiConstants.progressAnalytics}?'));
    expect(calls, contains('GET ${ApiConstants.progressDailyPlan}?'));
    expect(calls, contains('GET ${ApiConstants.progressExamPrep}?'));
    expect(calls, contains('GET ${ApiConstants.progressPrediction}?'));
    expect(calls,
        contains('GET ${ApiConstants.contentSaved}?type=QUESTION&page=0&size=20'));
    expect(
        calls, contains('GET ${ApiConstants.contentSavedIds}?type=QUESTION'));
    expect(calls, contains('POST ${ApiConstants.contentSaved}?'));
    expect(calls,
        contains('DELETE ${ApiConstants.contentSavedItem('QUESTION', 'q-1')}?'));
    expect(calls, contains('GET ${ApiConstants.topicNote('t-1')}?'));
    expect(calls, contains('PUT ${ApiConstants.topicNote('t-1')}?'));
  });

  test('ApiSocialRepository wires post, kudos PUT/DELETE, read-batch, mute, hidden',
      () async {
    final calls = <String>[];
    final client = ApiClient(
      tokenProvider: () => 'tok',
      httpClient: MockClient((req) async {
        calls.add('${req.method} ${req.url.path}');
        if (req.url.path == ApiConstants.socialPost('p-1')) {
          return _json({
            'id': 'p-1',
            'type': 'STREAK_MILESTONE',
            'title': '7 gün',
            'kudosCount': 1,
            'kudosByMe': false,
            'createdAt': '2026-12-30T00:00:00Z',
          });
        }
        if (req.url.path == ApiConstants.socialPostKudos('p-1')) {
          final given = req.method == 'PUT';
          return _json({
            'postId': 'p-1',
            'kudosByMe': given,
            'kudosCount': given ? 2 : 1,
          });
        }
        if (req.url.path == ApiConstants.socialActivityReadBatch) {
          return _json({
            'readIds': ['ev-1'],
            'unreadCount': 0,
          });
        }
        if (req.url.path == ApiConstants.socialMutes) {
          return _json([
            {'userId': 'u-9', 'displayName': 'Murad', 'username': 'murad'}
          ]);
        }
        if (req.url.path == ApiConstants.socialSuggestionsHidden) {
          return _json(['u-5']);
        }
        return _json({}, 204);
      }),
    );
    final social = ApiSocialRepository(client: client);
    expect((await social.getPost('p-1'))?.id, 'p-1');
    expect((await social.setKudos('p-1', given: true)).kudosCount, 2);
    expect((await social.setKudos('p-1', given: false)).kudosCount, 1);
    final batch = await social.markActivityReadBatch(['ev-1']);
    expect(batch.readIds, ['ev-1']);
    expect(batch.unreadCount, 0);
    await social.muteUser('u-9');
    expect((await social.getMutedUsers()).single.userId, 'u-9');
    await social.unmuteUser('u-9');
    expect(await social.getHiddenSuggestions(), ['u-5']);
    await social.hideSuggestion('u-5');
    await social.restoreSuggestion('u-5');
    expect(calls, contains('GET ${ApiConstants.socialPost('p-1')}'));
    expect(calls, contains('PUT ${ApiConstants.socialPostKudos('p-1')}'));
    expect(calls, contains('DELETE ${ApiConstants.socialPostKudos('p-1')}'));
    expect(calls, contains('POST ${ApiConstants.socialActivityReadBatch}'));
    expect(calls, contains('PUT ${ApiConstants.socialUserMute('u-9')}'));
    expect(calls, contains('DELETE ${ApiConstants.socialUserMute('u-9')}'));
    expect(calls, contains('GET ${ApiConstants.socialMutes}'));
    expect(calls, contains('GET ${ApiConstants.socialSuggestionsHidden}'));
    expect(calls, contains('PUT ${ApiConstants.socialSuggestionHidden('u-5')}'));
    expect(
        calls, contains('DELETE ${ApiConstants.socialSuggestionHidden('u-5')}'));
  });
}
