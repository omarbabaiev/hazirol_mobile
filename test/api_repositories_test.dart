import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/app/hazirol_app.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/design_system/widgets/network_image_view.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/api/api_catalog_repository.dart';
import 'package:hazirol_mobile/data/api/api_leaderboard_repository.dart';
import 'package:hazirol_mobile/data/api/api_progress_repository.dart';
import 'package:hazirol_mobile/data/api/api_quiz_repository.dart';
import 'package:hazirol_mobile/data/api/api_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_leaderboard_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/models/topic.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:hazirol_mobile/features/quiz/quiz_controller.dart';
import 'package:hazirol_mobile/features/subjects/subjects_controller.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

String _makeJwt({
  String sub = '11111111-1111-1111-1111-111111111111',
  String email = 'aysel@hazirol.az',
  String givenName = 'Aysel',
  String familyName = 'Məmmədova',
  String username = 'aysel_m',
  int? expEpochSeconds,
}) {
  final header = base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'));
  final exp = expEpochSeconds ??
      (DateTime.now().add(const Duration(minutes: 10)).millisecondsSinceEpoch ~/
          1000);
  final payload = base64Url.encode(
    utf8.encode(
      jsonEncode({
        'sub': sub,
        'email': email,
        'given_name': givenName,
        'family_name': familyName,
        'preferred_username': username,
        'exp': exp,
      }),
    ),
  );
  return '$header.$payload.sig';
}

void main() {
  group('Swagger contract verification (api-docs.json)', () {
    final spec = jsonDecode(File('api-docs.json').readAsStringSync())
        as Map<String, dynamic>;
    final paths = spec['paths'] as Map<String, dynamic>;

    String normalize(String path) =>
        path.replaceAll(RegExp(r'\{[^}]+\}'), '{}').replaceAll('/X', '/{}');

    final specPaths = <String, Set<String>>{
      for (final e in paths.entries)
        normalize(e.key): (e.value as Map<String, dynamic>)
            .keys
            .map((m) => m.toUpperCase())
            .toSet(),
    };

    const x = 'X';
    final constants = <String, String>{
      'register': ApiConstants.register,
      'verifyOtp': ApiConstants.verifyOtp,
      'checkOtp': ApiConstants.checkOtp,
      'resendOtp': ApiConstants.resendOtp,
      'login': ApiConstants.login,
      'refresh': ApiConstants.refresh,
      'logout': ApiConstants.logout,
      'forgotPassword': ApiConstants.forgotPassword,
      'changePassword': ApiConstants.changePassword,
      'setPassword': ApiConstants.setPassword,
      'googleMobile': ApiConstants.googleMobile,
      'updateUser': ApiConstants.updateUser,
      'myTracks': ApiConstants.myTracks,
      'myTrack': ApiConstants.myTrack(x),
      'myTrackActive': ApiConstants.myTrackActive(x),
      'devices': ApiConstants.devices,
      'catalogTracks': ApiConstants.catalogTracks,
      'subjects': ApiConstants.subjects,
      'subjectTopics': ApiConstants.subjectTopics(x),
      'subjectMocks': ApiConstants.subjectMocks(x),
      'topicQuizzes': ApiConstants.topicQuizzes(x),
      'generalMocks': ApiConstants.generalMocks,
      'attempts': ApiConstants.attempts,
      'attemptsHistory': ApiConstants.attemptsHistory,
      'attemptsInProgress': ApiConstants.attemptsInProgress,
      'attempt': ApiConstants.attempt(x),
      'attemptFinish': ApiConstants.attemptFinish(x),
      'attemptResult': ApiConstants.attemptResult(x),
      'attemptProgress': ApiConstants.attemptProgress(x),
      'attemptAnswer': ApiConstants.attemptAnswer(x, x),
      'attemptFlag': ApiConstants.attemptFlag(x, x),
      'progressOverview': ApiConstants.progressOverview,
      'progressStatistics': ApiConstants.progressStatistics,
      'progressGoal': ApiConstants.progressGoal,
      'progressSubjectTopics': ApiConstants.progressSubjectTopics(x),
      'gamificationProfile': ApiConstants.gamificationProfile,
      'checkIn': ApiConstants.checkIn,
      'leaderboardWeekly': ApiConstants.leaderboardWeekly,
      'leaderboardMonthly': ApiConstants.leaderboardMonthly,
      'leaderboardAllTime': ApiConstants.leaderboardAllTime,
      'billingReferral': ApiConstants.billingReferral,
      'billingCoins': ApiConstants.billingCoins,
      'billingCoinsTransactions': ApiConstants.billingCoinsTransactions,
      'mobileHome': ApiConstants.mobileHome,
      'notificationPreferences': ApiConstants.notificationPreferences,
      'pushTokens': ApiConstants.pushTokens,
    };

    for (final entry in constants.entries) {
      test('${entry.key} exists in api-docs.json and is non-admin', () {
        expect(entry.value.contains('/admin'), isFalse);
        expect(specPaths.containsKey(normalize(entry.value)), isTrue,
            reason: '${entry.value} missing from api-docs.json');
      });
    }

    test('API repositories only call documented method+path pairs', () {
      final callPattern = RegExp(
        r'_client\s*\.\s*(get|getList|post|postRawString|put|patch|delete)\s*\(\s*ApiConstants\.(\w+)',
        multiLine: true,
      );
      final files = Directory('lib/data/api')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));

      for (final file in files) {
        final source = file.readAsStringSync();
        for (final m in callPattern.allMatches(source)) {
          final method = switch (m.group(1)!) {
            'getList' => 'GET',
            'postRawString' => 'POST',
            final other => other.toUpperCase(),
          };
          final constant = m.group(2)!;
          final path = constants[constant];
          expect(path, isNotNull,
              reason: 'ApiConstants.$constant in ${file.path} not mapped');
          final methods = specPaths[normalize(path!)];
          expect(methods?.contains(method), isTrue,
              reason: '$method $path not documented in api-docs.json');
        }
      }
    });
  });

  group('ApiRepositories end-to-end with MockClient', () {
    const trackMagId = '22222222-2222-2222-2222-222222222222';
    const subjectId = '33333333-3333-3333-3333-333333333333';
    const topic1Id = '44444444-4444-4444-4444-444444444441';
    const topic2Id = '44444444-4444-4444-4444-444444444442';
    const quiz1Id = '55555555-5555-5555-5555-555555555551';
    const attemptId = '66666666-6666-6666-6666-666666666661';
    const q1Id = '77777777-7777-7777-7777-777777777771';
    const q2Id = '77777777-7777-7777-7777-777777777772';

    http.Response jsonRes(Object body, [int status = 200]) =>
        http.Response.bytes(
          utf8.encode(jsonEncode(body)),
          status,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );

    test('profile uses the personal invite link and wallet balance', () async {
      final auth = ApiAuthRepository(
        store: MemoryKeyValueStore(),
        httpClient: MockClient((request) async {
          if (request.url.path == '/billing/referral') {
            return jsonRes({'link': 'https://hazirol.az/i/Test123'});
          }
          expect(request.url.path, '/wallet');
          return jsonRes({'balance': 42});
        }),
      );
      final invite = await auth.getProfileInvite();
      expect(invite.link, 'https://hazirol.az/i/Test123');
      expect(invite.diamonds, 42);
    });

    test('profile accepts a versioned referral code without a wallet', () async {
      final auth = ApiAuthRepository(
        store: MemoryKeyValueStore(),
        httpClient: MockClient((request) async {
          if (request.url.path == ApiConstants.billingReferral) {
            return jsonRes({'code': 'AbC123'});
          }
          return jsonRes({'status': 404}, 404);
        }),
      );
      final invite = await auth.getProfileInvite();
      expect(invite.link, 'https://hazirol.az/i/AbC123');
      expect(invite.diamonds, isNull);
    });

    test('invalid referrals never produce a shareable link', () async {
      final auth = ApiAuthRepository(
        store: MemoryKeyValueStore(),
        httpClient: MockClient((_) async =>
            jsonRes({'link': 'https://example.org/i/123', 'code': '../bad'})),
      );
      await expectLater(auth.getProfileInvite(), throwsA(isA<ApiException>()));
    });

    MockClient buildBackend({
      bool simulateExpiredFirstAuth = false,
      bool Function()? simulateSessionReplaced,
    }) {
      var authCalls = 0;
      var finished = false;
      final answered = <String, String?>{};
      final jwt = _makeJwt();
      final refreshedJwt = _makeJwt(username: 'aysel_refreshed');

      return MockClient((request) async {
        final path = request.url.path;
        final method = request.method;

        if (path == ApiConstants.register && method == 'POST') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['username'], isNotEmpty);
          expect(body['rePassword'], body['password']);
          return jsonRes({
            'id': '11111111-1111-1111-1111-111111111111',
            'email': body['email'],
            'name': body['name'],
            'verified': false,
          });
        }

        if (path == ApiConstants.checkOtp && method == 'POST') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          return jsonRes(body['otp'] == '123456' ? 'VERIFIED' : 'INVALID');
        }

        if (path == ApiConstants.login && method == 'POST') {
          return jsonRes({
            'accessToken': jwt,
            'refreshToken': 'rt_1',
            'expiresIn': 300,
            'tokenType': 'Bearer',
            'status': 'ACTIVE',
            'isVerified': true,
          });
        }

        if (path == ApiConstants.googleMobile && method == 'POST') {
          return jsonRes({
            'accessToken': jwt,
            'refreshToken': 'rt_google',
            'expiresIn': 300,
            'tokenType': 'Bearer',
            'status': 'ACTIVE',
            'isVerified': true,
          });
        }

        if (path == ApiConstants.refresh && method == 'POST') {
          return jsonRes({
            'accessToken': refreshedJwt,
            'refreshToken': 'rt_2',
            'expiresIn': 300,
            'tokenType': 'Bearer',
          });
        }

        if (path == ApiConstants.logout && method == 'POST') {
          return http.Response('', 200);
        }

        if ((simulateSessionReplaced?.call() ?? false) &&
            path != ApiConstants.login &&
            path != ApiConstants.refresh) {
          return jsonRes({
            'status': 401,
            'message': 'Signed in on another device',
            'code': 'SESSION_REPLACED',
          }, 401);
        }

        if (simulateExpiredFirstAuth &&
            path == ApiConstants.subjects &&
            authCalls++ == 0) {
          return http.Response('', 401);
        }

        if (path == ApiConstants.catalogTracks && method == 'GET') {
          return jsonRes([
            {
              'id': trackMagId,
              'code': 'MAGISTRATURA',
              'name': 'Magistratura',
              'ordinal': 1,
            }
          ]);
        }

        if (path == ApiConstants.myTracks && method == 'GET') {
          return jsonRes([
            {
              'trackId': trackMagId,
              'code': 'MAGISTRATURA',
              'name': 'Magistratura',
              'active': true,
            }
          ]);
        }

        if (path == ApiConstants.myTrack(trackMagId) ||
            path == ApiConstants.myTrackActive(trackMagId) ||
            path == ApiConstants.notificationPreferences ||
            path == ApiConstants.devices) {
          return jsonRes({});
        }

        if (path == ApiConstants.gamificationProfile && method == 'GET') {
          return jsonRes({
            'userId': '11111111-1111-1111-1111-111111111111',
            'totalXp': finished ? 85 : 45,
            'rankTier': 'BRONZE',
            'rankDivision': 1,
            'rankLabel': 'Bronze I',
            'currentStreak': 4,
          });
        }

        if (path == ApiConstants.checkIn && method == 'POST') {
          return jsonRes({
            'firstToday': true,
            'xpGained': 5,
            'profile': {
              'userId': '11111111-1111-1111-1111-111111111111',
              'totalXp': 50,
              'currentStreak': 4,
            },
          });
        }

        if (path == ApiConstants.billingCoins && method == 'GET') {
          return jsonRes({'balance': 18});
        }

        if (path == ApiConstants.subjects && method == 'GET') {
          expect(request.headers['X-Track-Id'], trackMagId);
          return jsonRes([
            {
              'id': subjectId,
              'code': 'LOGIC',
              'name': 'Məntiq',
              'ordinal': 1,
            }
          ]);
        }

        if (path == ApiConstants.progressOverview && method == 'GET') {
          return jsonRes({
            'totalTopics': 2,
            'completedTopics': finished ? 1 : 0,
            'answeredCount': finished ? 2 : 0,
            'accuracyPct': finished ? 50.0 : 0.0,
            'subjects': [
              {
                'subjectId': subjectId,
                'code': 'LOGIC',
                'name': 'Məntiq',
                'totalTopics': 2,
                'completedTopics': finished ? 1 : 0,
                'answeredCount': finished ? 2 : 0,
                'accuracyPct': finished ? 50.0 : 0.0,
              }
            ],
          });
        }

        if (path == ApiConstants.progressStatistics && method == 'GET') {
          final now = DateTime.now();
          final m = now.month.toString().padLeft(2, '0');
          final d = now.day.toString().padLeft(2, '0');
          final today = '${now.year}-$m-$d';
          return jsonRes({
            'days': [
              {
                'day': today,
                'answeredCount': finished ? 2 : 0,
                'correctCount': finished ? 1 : 0,
                'timeSpentMs': 35000,
              }
            ],
          });
        }

        if (path == ApiConstants.attemptsHistory && method == 'GET') {
          return jsonRes(
            finished
                ? [
                    {
                      'attemptId': attemptId,
                      'quizId': quiz1Id,
                      'format': 'TOPIC_QUIZ',
                      'subjectId': subjectId,
                      'topicId': topic1Id,
                      'correctCount': 1,
                      'wrongCount': 1,
                      'blankCount': 0,
                      'scorePct': 50.0,
                      'durationMs': 35000,
                      'finishedAt': DateTime.now().toIso8601String(),
                    }
                  ]
                : [],
          );
        }

        if (path == ApiConstants.mobileHome && method == 'GET') {
          return jsonRes({
            'continueCard': {
              'kind': 'NEXT_TOPIC',
              'quizId': quiz1Id,
              'subjectId': subjectId,
              'topicId': topic1Id,
              'title': 'Variant 1',
              'questionCount': 2,
              'answeredCount': 0,
            },
          });
        }

        if (path == ApiConstants.subjectTopics(subjectId) && method == 'GET') {
          return jsonRes([
            {
              'id': topic1Id,
              'subjectId': subjectId,
              'name': 'Ədədi ardıcıllıqlar',
              'ordinal': 1,
              'accessible': true,
            },
            {
              'id': topic2Id,
              'subjectId': subjectId,
              'name': 'Mürəkkəb cədvəllər',
              'ordinal': 2,
              'accessible': false,
              'paywall': {'allowed': false, 'reason': 'TOPIC_LOCKED'},
            },
          ]);
        }

        if (path == ApiConstants.progressSubjectTopics(subjectId) &&
            method == 'GET') {
          return jsonRes([
            {
              'topicId': topic1Id,
              'subjectId': subjectId,
              'name': 'Ədədi ardıcıllıqlar',
              'ordinal': 1,
              'bestQuizScorePct': finished ? 50.0 : null,
              'quizAttempts': finished ? 1 : 0,
              'completed': finished,
            },
          ]);
        }

        if (path == ApiConstants.topicQuizzes(topic1Id) && method == 'GET') {
          return jsonRes([
            {
              'id': quiz1Id,
              'format': 'TOPIC_QUIZ',
              'title': 'Variant 1',
              'variantOrdinal': 1,
              'ordinal': 1,
              'questionCount': 2,
              'durationMinutes': 5,
              'accessible': true,
            }
          ]);
        }

        if (path == ApiConstants.attempts && method == 'POST') {
          return jsonRes({
            'attemptId': attemptId,
            'quizId': quiz1Id,
            'format': 'TOPIC_QUIZ',
            'subjectId': subjectId,
            'topicId': topic1Id,
            'questions': [
              {
                'position': 1,
                'questionId': q1Id,
                'text': '2, 4, 8, ?',
                'options': [
                  {'label': 'A', 'text': '12'},
                  {'label': 'B', 'text': '16'},
                ],
              },
              {
                'position': 2,
                'questionId': q2Id,
                'text': '5 * 5 = ?',
                'options': [
                  {'label': 'A', 'text': '20'},
                  {'label': 'B', 'text': '25'},
                ],
              },
            ],
          });
        }

        if (path == ApiConstants.attemptAnswer(attemptId, q1Id) &&
            method == 'PUT') {
          answered[q1Id] =
              (jsonDecode(request.body) as Map<String, dynamic>)['label']
                  as String?;
          return http.Response('', 200);
        }

        if (path == ApiConstants.attemptAnswer(attemptId, q2Id) &&
            method == 'PUT') {
          answered[q2Id] =
              (jsonDecode(request.body) as Map<String, dynamic>)['label']
                  as String?;
          return http.Response('', 200);
        }

        if (path == ApiConstants.attemptFinish(attemptId) && method == 'POST') {
          finished = true;
          return jsonRes({
            'attemptId': attemptId,
            'quizId': quiz1Id,
            'format': 'TOPIC_QUIZ',
            'correctCount': 1,
            'wrongCount': 1,
            'blankCount': 0,
            'scorePct': 50.0,
            'durationMs': 35000,
            'items': [
              {
                'position': 1,
                'questionId': q1Id,
                'text': '2, 4, 8, ?',
                'options': [
                  {'label': 'A', 'text': '12'},
                  {'label': 'B', 'text': '16'},
                ],
                'selectedLabel': answered[q1Id] ?? 'B',
                'correctLabel': 'B',
                'outcome': 'CORRECT',
                'explanation': 'Hər addım 2 dəfə artır.',
                'explanationVisible': true,
              },
              {
                'position': 2,
                'questionId': q2Id,
                'text': '5 * 5 = ?',
                'options': [
                  {'label': 'A', 'text': '20'},
                  {'label': 'B', 'text': '25'},
                ],
                'selectedLabel': answered[q2Id] ?? 'A',
                'correctLabel': 'B',
                'outcome': 'WRONG',
                'explanation': null,
                'explanationVisible': false,
              },
            ],
          });
        }

        if (path == ApiConstants.leaderboardWeekly && method == 'GET') {
          return jsonRes({
            'period': 'WEEKLY',
            'entries': [
              {
                'position': 1,
                'userId': '99999999-9999-9999-9999-999999999991',
                'displayName': 'Tural Əliyev',
                'xp': 220,
                'rankLabel': 'Gold I',
              },
              {
                'position': 2,
                'userId': '11111111-1111-1111-1111-111111111111',
                'displayName': 'aysel_m',
                'xp': 85,
                'rankLabel': 'Bronze I',
              },
            ],
            'me': {'eligible': true, 'position': 2, 'xp': 85},
          });
        }

        return jsonRes({'status': 404, 'message': 'Not found'}, 404);
      });
    }

    test(
        'register -> check-otp -> login -> catalog -> server quiz -> leaderboard & rewards',
        () async {
      final store = MemoryKeyValueStore();
      final auth = ApiAuthRepository(
        store: store,
        httpClient: buildBackend(simulateExpiredFirstAuth: true),
      );

      final regError = await auth.registerWithEmail(
        name: 'Aysel',
        surname: 'Məmmədova',
        email: 'aysel@hazirol.az',
        password: 'Password123',
        trackId: 'track_mag',
        dailyGoalQuestions: 20,
      );
      expect(regError, isNull);
      expect(auth.isAuthenticated, isFalse);

      expect(
        await auth.verifyOtp(email: 'aysel@hazirol.az', code: '000000'),
        isFalse,
      );
      expect(
        await auth.verifyOtp(email: 'aysel@hazirol.az', code: '123456'),
        isTrue,
      );
      expect(auth.isAuthenticated, isTrue);
      expect(auth.currentUser?.activeTrackId, trackMagId);

      final progress = ApiProgressRepository(client: auth.client, auth: auth);
      final catalog = ApiCatalogRepository(
        client: auth.client,
        auth: auth,
        progressRepository: progress,
      );
      final quiz = ApiQuizRepository(client: auth.client);
      final rewards = ApiRewardRepository(
        client: auth.client,
        store: store,
        auth: auth,
        catalog: catalog,
      );
      final leaderboard = ApiLeaderboardRepository(
        client: auth.client,
        auth: auth,
      );

      await rewards.checkIn();
      expect(rewards.state.streak, 4);
      expect(rewards.state.balance, 18);

      final subjects = await catalog.getSubjects();
      expect(subjects, hasLength(1));
      expect(subjects.first.name, 'Məntiq');

      final topics = await catalog.getTopics(subjectId);
      expect(topics, hasLength(2));
      expect(topics[0].status, TopicStatus.open);
      expect(topics[1].status, TopicStatus.locked);

      final session = await quiz.startSession(quiz1Id);
      expect(session.isServerGraded, isTrue);
      expect(session.questions, hasLength(2));

      await quiz.submitAnswer(
        attemptId: session.attemptId!,
        questionId: q1Id,
        optionId: 'B',
      );
      await quiz.submitAnswer(
        attemptId: session.attemptId!,
        questionId: q2Id,
        optionId: 'A',
      );
      final result = await quiz.finishSession(
        attemptId: session.attemptId!,
        quizId: quiz1Id,
        topicId: topic1Id,
        subjectId: subjectId,
        quizTitle: 'Variant 1',
        questions: session.questions,
        fallbackElapsed: const Duration(seconds: 30),
      );
      expect(result.scorePercent, 50);
      expect(result.correctCount, 1);
      expect(result.wrongCount, 1);
      expect(result.answers[0].question.explanation, 'Hər addım 2 dəfə artır.');
      expect(result.answers[1].question.explanationVisible, isFalse);

      await progress.saveQuizResult(result);
      expect(progress.getDailySolvedCount(), 2);

      final board = await leaderboard.getBoard(LeaderboardPeriod.weekly);
      expect(board.isMock, isFalse);
      expect(board.myPosition, 2);
      // JWT full name override keeps ad+soyad instead of username handle:
      final meEntry = board.entries.firstWhere((e) => e.isCurrentUser);
      expect(meEntry.name, 'Aysel Məmmədova');
      expect(meEntry.rankLabel, 'Bronze I');

      await auth.logout();
      expect(auth.isAuthenticated, isFalse);
    });

    test('SESSION_REPLACED logs out user and surfaces session message',
        () async {
      final store = MemoryKeyValueStore();
      var anotherDeviceSignedIn = false;
      final auth = ApiAuthRepository(
        store: store,
        httpClient: buildBackend(
          simulateSessionReplaced: () => anotherDeviceSignedIn,
        ),
      );

      final err = await auth.loginWithEmail(
        email: 'aysel@hazirol.az',
        password: 'Password123',
      );
      expect(err, isNull);
      expect(auth.isAuthenticated, isTrue);

      anotherDeviceSignedIn = true;
      await expectLater(
        auth.client.get(ApiConstants.subjects, auth: true),
        throwsA(isA<ApiException>()),
      );
      await Future<void>.delayed(Duration.zero);
      expect(auth.isAuthenticated, isFalse);
      expect(auth.takeSessionMessage(), contains('başqa cihazdan'));
    });

    test('Google Sign-In sends idToken and Apple Sign-In surfaces clear notice',
        () async {
      final store = MemoryKeyValueStore();
      final auth = ApiAuthRepository(
        store: store,
        httpClient: buildBackend(),
        googleIdTokenFetcher: () async => 'google_id_token_sample',
      );

      await expectLater(
        auth.signInWithApple(),
        throwsA(isA<ApiException>()),
      );

      await auth.signInWithGoogle(trackId: 'track_mag', dailyGoalQuestions: 30);
      expect(auth.isAuthenticated, isTrue);
      expect(auth.currentUser?.dailyGoalQuestions, 30);
      expect(auth.currentUser?.activeTrackId, trackMagId);
    });

    testWidgets(
        'Server-graded QuizScreen flow runs end-to-end without changing existing UI',
        (tester) async {
      final store = MemoryKeyValueStore();
      final auth = ApiAuthRepository(
        store: store,
        httpClient: buildBackend(),
      );
      await auth.loginWithEmail(
        email: 'aysel@hazirol.az',
        password: 'Password123',
      );
      final progress = ApiProgressRepository(client: auth.client, auth: auth);
      final catalog = ApiCatalogRepository(
        client: auth.client,
        auth: auth,
        progressRepository: progress,
      );
      final quiz = ApiQuizRepository(client: auth.client);
      final rewards = ApiRewardRepository(
        client: auth.client,
        store: store,
        auth: auth,
        catalog: catalog,
      );
      final leaderboard = ApiLeaderboardRepository(
        client: auth.client,
        auth: auth,
      );

      await tester.pumpWidget(
        HazirolApp(
          useGoogleFonts: false,
          dependencies: AppDependencies(
            rewards: rewards,
            authRepository: auth,
            catalogRepository: catalog,
            quizRepository: quiz,
            progressRepository: progress,
            themeController: ThemeController(store: store),
            leaderboardRepository: leaderboard,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Salam, Aysel!'), findsOneWidget);
      expect(find.text('Məntiq'), findsOneWidget);

      await tester.tap(find.text('Məntiq'));
      await tester.pumpAndSettle();

      expect(find.text('Ədədi ardıcıllıqlar'), findsOneWidget);
      await tester.tap(find.text('Ədədi ardıcıllıqlar'));
      await tester.pumpAndSettle();

      expect(find.text('Variant 1'), findsOneWidget);
      await tester.tap(find.text('Testə başla'));
      await tester.pumpAndSettle();

      // Question 1: select B and advance (server-graded mode skips fake per-question banner)
      expect(find.text('1/2'), findsOneWidget);
      await tester.tap(find.text('B'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Davam et'));
      await tester.pumpAndSettle();

      // Question 2: select A and finish
      expect(find.text('2/2'), findsOneWidget);
      await tester.tap(find.text('A'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nəticəyə bax'));
      await tester.pumpAndSettle();

      // Server result screen
      expect(find.text('50%'), findsOneWidget);
      await tester.ensureVisible(find.text('İzi ilə təkrar'));
      await tester.tap(find.text('İzi ilə təkrar'));
      await tester.pumpAndSettle();

      expect(find.text('Sual təhlili'), findsOneWidget);
      expect(find.text('Bu sualın izahı ödənişli plana daxildir.'),
          findsOneWidget);

      // Navigate back to SubjectsScreen and verify Leaderboard & Profile tabs work with API data
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Mövzulara qayıt'));
      await tester.tap(find.text('Mövzulara qayıt'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();

      // Switch to Liderlər tab (with 1 completed test, locked gate is shown; verify real data in Profile tab)
      await tester.tap(find.byTooltip('Daha çox'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Aysel Məmmədova'), findsOneWidget);
      expect(find.text('Magistratura'), findsOneWidget);
    });
  });

  group('Security & Commission Regression Tests', () {
    http.Response jsonRes(Object body, {int status = 200}) =>
        http.Response.bytes(
          utf8.encode(jsonEncode(body)),
          status,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );

    test(
        'logout during in-flight refresh prevents token resurrection and wipes keys cleanly',
        () async {
      final refreshGate = Completer<void>();
      var logoutCalled = false;
      final store = MemoryKeyValueStore();

      final mockClient = MockClient((req) async {
        final path = req.url.path;
        if (path == ApiConstants.login) {
          return jsonRes({
            'accessToken': _makeJwt(sub: 'user-a'),
            'refreshToken': 'refresh-a',
            'status': 'ACTIVE',
            'isVerified': true,
          });
        }
        if (path == ApiConstants.myTracks) {
          return jsonRes([
            {'trackId': '22222222-2222-2222-2222-222222222222', 'active': true},
          ]);
        }
        if (path == ApiConstants.subjects) {
          return jsonRes([]);
        }
        if (path == ApiConstants.progressOverview) {
          // Force 401 so refresh begins
          return jsonRes({'status': 401, 'message': 'Expired'}, status: 401);
        }
        if (path == ApiConstants.refresh) {
          await refreshGate.future;
          return jsonRes({
            'accessToken': _makeJwt(sub: 'user-a'),
            'refreshToken': 'refresh-rotated',
          });
        }
        if (path == ApiConstants.logout) {
          logoutCalled = true;
          return jsonRes({});
        }
        return jsonRes({});
      });

      final auth = ApiAuthRepository(store: store, httpClient: mockClient);
      await auth.loginWithEmail(
        email: 'aysel@hazirol.az',
        password: 'Password123',
      );

      // Start an auth call that triggers 401 -> _refreshTokens() awaiting refreshGate.
      final pendingCall = auth.client
          .get(ApiConstants.progressOverview, auth: true)
          .catchError((Object _) => null);
      await Future<void>.delayed(Duration.zero);

      // Logout mid-refresh!
      final logoutFuture = auth.logout();
      refreshGate.complete();
      await Future.wait([logoutFuture, pendingCall]);

      expect(logoutCalled, isTrue);
      expect(auth.isAuthenticated, isFalse);
      expect(auth.currentUser, isNull);
      expect(store.read<String>('api_access_token'), isNull);
      expect(store.read<String>('api_refresh_token'), isNull);
      expect(store.read<String>('api_user_profile'), isNull);
      expect(auth.takeSessionMessage(), isNull);
    });

    test(
        'SESSION_REPLACED on refresh preserves session-replaced message and retried 401 fires callback',
        () async {
      // Scenario A: 401 -> /auth/refresh returns 401 SESSION_REPLACED
      final clientA = MockClient((req) async {
        if (req.url.path == ApiConstants.login) {
          return jsonRes({
            'accessToken': _makeJwt(sub: 'user-a'),
            'refreshToken': 'r-1',
            'status': 'ACTIVE',
            'isVerified': true,
          });
        }
        if (req.url.path == ApiConstants.refresh) {
          return jsonRes(
            {
              'status': 401,
              'code': 'SESSION_REPLACED',
              'message': 'Signed in elsewhere',
            },
            status: 401,
          );
        }
        if (req.url.path == ApiConstants.billingCoins) {
          return jsonRes({'status': 401, 'message': 'Expired'}, status: 401);
        }
        return jsonRes({});
      });

      final authA = ApiAuthRepository(
        store: MemoryKeyValueStore(),
        httpClient: clientA,
      );
      await authA.loginWithEmail(
        email: 'aysel@hazirol.az',
        password: 'Password123',
      );

      await expectLater(
        () => authA.client.get(ApiConstants.billingCoins, auth: true),
        throwsA(isA<ApiException>()),
      );
      await Future<void>.delayed(Duration.zero);
      expect(authA.isAuthenticated, isFalse);
      expect(
        authA.takeSessionMessage(),
        'Hesabınıza başqa cihazdan daxil olundu.',
      );

      // Scenario B: /auth/refresh succeeds, retried request gets 401 SESSION_REPLACED
      var attempts = 0;
      final clientB = MockClient((req) async {
        if (req.url.path == ApiConstants.login) {
          return jsonRes({
            'accessToken': _makeJwt(sub: 'user-b'),
            'refreshToken': 'r-1',
            'status': 'ACTIVE',
            'isVerified': true,
          });
        }
        if (req.url.path == ApiConstants.refresh) {
          return jsonRes({
            'accessToken': _makeJwt(sub: 'user-b'),
            'refreshToken': 'r-2',
          });
        }
        if (req.url.path == ApiConstants.billingCoins) {
          attempts++;
          if (attempts == 1) {
            return jsonRes({'status': 401, 'message': 'Expired'}, status: 401);
          }
          return jsonRes(
            {
              'status': 401,
              'code': 'SESSION_REPLACED',
              'message': 'Signed in elsewhere',
            },
            status: 401,
          );
        }
        return jsonRes({});
      });

      final authB = ApiAuthRepository(
        store: MemoryKeyValueStore(),
        httpClient: clientB,
      );
      await authB.loginWithEmail(
        email: 'aysel@hazirol.az',
        password: 'Password123',
      );
      await expectLater(
        () => authB.client.get(ApiConstants.billingCoins, auth: true),
        throwsA(isA<ApiException>()),
      );
      await Future<void>.delayed(Duration.zero);
      expect(authB.isAuthenticated, isFalse);
      expect(
        authB.takeSessionMessage(),
        'Hesabınıza başqa cihazdan daxil olundu.',
      );
    });

    test(
        'ApiRewardRepository resets cache across account switch and keeps coins server-authoritative',
        () async {
      var activeUser = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
      final store = MemoryKeyValueStore();

      final mockClient = MockClient((req) async {
        final path = req.url.path;
        if (path == ApiConstants.login) {
          return jsonRes({
            'accessToken': _makeJwt(sub: activeUser),
            'refreshToken': 'ref-$activeUser',
            'status': 'ACTIVE',
            'isVerified': true,
          });
        }
        if (path == ApiConstants.checkIn) {
          return jsonRes({
            'firstToday': true,
            'xpGained': 10,
            'profile': {
              'totalXp': activeUser.startsWith('a') ? 200 : 10,
              'currentStreak': activeUser.startsWith('a') ? 7 : 0,
            },
          });
        }
        if (path == ApiConstants.billingCoins) {
          return jsonRes({
            'balance': activeUser.startsWith('a') ? 45 : 3,
          });
        }
        return jsonRes({});
      });

      final auth = ApiAuthRepository(store: store, httpClient: mockClient);
      final progress = ApiProgressRepository(client: auth.client, auth: auth);
      final catalog = ApiCatalogRepository(
        client: auth.client,
        auth: auth,
        progressRepository: progress,
      );
      final rewards = ApiRewardRepository(
        client: auth.client,
        store: store,
        auth: auth,
        catalog: catalog,
      );

      await auth.loginWithEmail(email: 'a@hazirol.az', password: 'Password123');
      await rewards.checkIn();
      expect(rewards.state.balance, 45);
      expect(rewards.state.streak, 7);

      // Opening chest must not fabricate phantom local coins above server balance
      final gained = await rewards.claim(null);
      expect(gained, 0);
      expect(rewards.state.balance, 45);
      expect(rewards.state.dailyClaimed, isTrue);

      // Switch to User B: User A's 45 coins and 7 streak must be cleared immediately
      await auth.logout();
      activeUser = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb';
      await auth.loginWithEmail(email: 'b@hazirol.az', password: 'Password123');

      expect(rewards.state.balance, 0);
      await rewards.checkIn();
      expect(rewards.state.balance, 3);
      expect(rewards.state.streak, 0);
    });

    test(
        'ApiProgressRepository paginates >100 attempts, uses Baku UTC+4 day, and prevents infinite loop on 500 history',
        () async {
      var overviewCalls = 0;
      const trackId = '22222222-2222-2222-2222-222222222222';
      const subjectId = '33333333-3333-3333-3333-333333333333';
      var failHistory = false;

      final mockClient = MockClient((req) async {
        final path = req.url.path;
        if (path == ApiConstants.login) {
          return jsonRes({
            'accessToken': _makeJwt(),
            'refreshToken': 'r-1',
            'status': 'ACTIVE',
            'isVerified': true,
          });
        }
        if (path == ApiConstants.myTracks) {
          return jsonRes([
            {'trackId': trackId, 'active': true},
          ]);
        }
        if (path == ApiConstants.progressOverview) {
          overviewCalls++;
          return jsonRes({
            'subjects': [
              {
                'subjectId': subjectId,
                'totalTopics': 2,
                'completedTopics': 0,
              },
            ],
          });
        }
        if (path == ApiConstants.progressStatistics) {
          // 2026-12-14T21:30:00Z is 2026-12-15 01:30 in Asia/Baku (UTC+4)
          return jsonRes({
            'days': [
              {'day': '2026-12-15', 'answeredCount': 14},
            ],
          });
        }
        if (path == ApiConstants.attemptsHistory) {
          if (failHistory) {
            return jsonRes({'status': 500, 'message': 'DB down'}, status: 500);
          }
          final page = int.tryParse(req.url.queryParameters['page'] ?? '0') ?? 0;
          if (page == 0) {
            return jsonRes([
              for (var i = 0; i < 100; i++)
                {
                  'quizId': 'quiz-$i',
                  'subjectId': subjectId,
                  'topicId': 'topic-1',
                  'scorePct': 80,
                },
            ]);
          }
          return jsonRes([
            {
              'quizId': 'quiz-100',
              'subjectId': subjectId,
              'topicId': 'topic-1',
              'scorePct': 90,
            },
          ]);
        }
        if (path == ApiConstants.subjects) {
          return jsonRes([
            {'id': subjectId, 'code': 'MATH', 'name': 'Riyaziyyat', 'ordinal': 1},
          ]);
        }
        if (path == ApiConstants.subjectTopics(subjectId)) {
          return jsonRes([]);
        }
        if (path == ApiConstants.progressSubjectTopics(subjectId)) {
          return jsonRes([]);
        }
        return jsonRes({});
      });

      final auth = ApiAuthRepository(
        store: MemoryKeyValueStore(),
        httpClient: mockClient,
      );
      await auth.loginWithEmail(
        email: 'aysel@hazirol.az',
        password: 'Password123',
      );

      final progress = ApiProgressRepository(
        client: auth.client,
        auth: auth,
        // 2026-12-14 21:30 UTC == 2026-12-15 01:30 Baku (UTC+4)
        now: () => DateTime.utc(2026, 12, 14, 21, 30),
      );
      await progress.syncRemote();

      expect(progress.getDailySolvedCount(), 14);
      expect(progress.getCompletedQuizzesCount(), 101);
      expect(progress.getQuizProgress('quiz-100')?.bestScorePercent, 90);

      // Verify failing history does NOT spin SubjectsController into an infinite loop
      failHistory = true;
      overviewCalls = 0;
      final catalog = ApiCatalogRepository(
        client: auth.client,
        auth: auth,
        progressRepository: progress,
      );
      final subjectsCtrl = SubjectsController(
        catalogRepository: catalog,
        progressRepository: progress,
        authRepository: auth,
      );
      await subjectsCtrl.load();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      // ensureOverviewSynced was already marked attempted; overviewCalls stays <= 2
      expect(overviewCalls, lessThanOrEqualTo(2));
      subjectsCtrl.dispose();
    });

    test(
        'ApiCatalogRepository enforces >=70% completion threshold and returns null for unknown trackId',
        () async {
      const trackId = '22222222-2222-2222-2222-222222222222';
      const subjectId = '33333333-3333-3333-3333-333333333333';
      const topicId = '44444444-4444-4444-4444-444444444444';
      const quizId = '55555555-5555-5555-5555-555555555555';

      final mockClient = MockClient((req) async {
        final path = req.url.path;
        if (path == ApiConstants.login) {
          return jsonRes({
            'accessToken': _makeJwt(),
            'refreshToken': 'r-1',
            'status': 'ACTIVE',
            'isVerified': true,
          });
        }
        if (path == ApiConstants.myTracks) {
          return jsonRes([
            {'trackId': trackId, 'active': true},
          ]);
        }
        if (path == ApiConstants.catalogTracks) {
          return jsonRes([
            {'id': trackId, 'code': 'BAKALAVR', 'name': 'Abituriyent', 'ordinal': 1},
          ]);
        }
        if (path == ApiConstants.subjectTopics(subjectId)) {
          return jsonRes([
            {
              'id': topicId,
              'subjectId': subjectId,
              'name': 'Tənliklər',
              'ordinal': 1,
              'accessible': true,
            },
          ]);
        }
        if (path == ApiConstants.progressSubjectTopics(subjectId)) {
          return jsonRes([
            {
              'topicId': topicId,
              'completed': false,
              'quizAttempts': 1,
              'bestQuizScorePct': 55.0,
              'ordinal': 1,
            },
          ]);
        }
        if (path == ApiConstants.topicQuizzes(topicId)) {
          return jsonRes([
            {
              'id': quizId,
              'title': 'Variant 1',
              'ordinal': 1,
              'variantOrdinal': 1,
              'questionCount': 10,
              'accessible': true,
            },
          ]);
        }
        if (path == ApiConstants.attemptsHistory) {
          return jsonRes([
            {'quizId': quizId, 'subjectId': subjectId, 'topicId': topicId, 'scorePct': 55},
          ]);
        }
        return jsonRes({});
      });

      final auth = ApiAuthRepository(
        store: MemoryKeyValueStore(),
        httpClient: mockClient,
      );
      await auth.loginWithEmail(
        email: 'aysel@hazirol.az',
        password: 'Password123',
      );
      final progress = ApiProgressRepository(client: auth.client, auth: auth);
      await progress.syncRemote();
      final catalog = ApiCatalogRepository(
        client: auth.client,
        auth: auth,
        progressRepository: progress,
      );

      await catalog.getTracks();
      expect(catalog.trackById('unknown-track'), isNull);
      expect(catalog.trackById(''), isNull);
      expect(catalog.trackById(trackId)?.code, 'BAKALAVR');

      final topics = await catalog.getTopics(subjectId);
      expect(topics, hasLength(1));
      // 55% earned 1 star locally, MUST stay inProgress until server >=70%
      expect(topics.first.status, TopicStatus.inProgress);
      expect(topics.first.isCompleted, isFalse);
    });

    test(
        'ApiQuizRepository handles 409 finished answer via finishSession and preserves BLANK outcome',
        () async {
      const quizId = '55555555-5555-5555-5555-555555555555';
      const attemptId = '66666666-6666-6666-6666-666666666666';
      const q1Id = '77777777-7777-7777-7777-777777777771';
      const q2Id = '77777777-7777-7777-7777-777777777772';

      final mockClient = MockClient((req) async {
        final path = req.url.path;
        if (path == ApiConstants.login) {
          return jsonRes({
            'accessToken': _makeJwt(),
            'refreshToken': 'r-1',
            'status': 'ACTIVE',
            'isVerified': true,
          });
        }
        if (path == ApiConstants.attempts) {
          return jsonRes({
            'attemptId': attemptId,
            'quizId': quizId,
            'questions': [
              {
                'position': 1,
                'questionId': q1Id,
                'text': 'Sual 1',
                'options': [
                  {'label': 'A', 'text': 'Cavab A'},
                  {'label': 'B', 'text': 'Cavab B'},
                ],
              },
              {
                'position': 2,
                'questionId': q2Id,
                'text': 'Sual 2',
                'options': [
                  {'label': 'A', 'text': 'Cavab A'},
                  {'label': 'B', 'text': 'Cavab B'},
                ],
              },
            ],
          });
        }
        if (path == ApiConstants.attemptAnswer(attemptId, q1Id)) {
          return jsonRes(
            {'status': 409, 'message': 'Cəhd artıq bitib'},
            status: 409,
          );
        }
        if (path == ApiConstants.attemptFinish(attemptId)) {
          return jsonRes({
            'correctCount': 1,
            'wrongCount': 0,
            'blankCount': 1,
            'scorePct': 50,
            'durationMs': 12000,
            'items': [
              {
                'position': 1,
                'questionId': q1Id,
                'text': 'Sual 1',
                'selectedLabel': 'A',
                'correctLabel': 'A',
                'outcome': 'CORRECT',
                'explanationVisible': true,
                'explanation': 'İzah 1',
                'options': [
                  {'label': 'A', 'text': 'Cavab A'},
                ],
              },
              {
                'position': 2,
                'questionId': q2Id,
                'text': 'Sual 2',
                'selectedLabel': null,
                'correctLabel': 'B',
                'outcome': 'BLANK',
                'explanationVisible': true,
                'explanation': 'İzah 2',
                'options': [
                  {'label': 'B', 'text': 'Cavab B'},
                ],
              },
            ],
          });
        }
        return jsonRes({});
      });

      final auth = ApiAuthRepository(
        store: MemoryKeyValueStore(),
        httpClient: mockClient,
      );
      await auth.loginWithEmail(
        email: 'aysel@hazirol.az',
        password: 'Password123',
      );
      final progress = ApiProgressRepository(client: auth.client, auth: auth);
      final quizRepo = ApiQuizRepository(client: auth.client);
      final controller = QuizController(
        quizId: quizId,
        topicId: 'topic-1',
        subjectId: 'sub-1',
        quizTitle: 'Test',
        quizRepository: quizRepo,
        progressRepository: progress,
      );

      await controller.load();
      controller.selectOption('A');
      final result = await controller.submitAndAdvance();
      expect(result, isNotNull);
      expect(controller.isCompleted, isTrue);
      expect(result!.answers[0].isCorrect, isTrue);
      expect(result.answers[1].isBlank, isTrue);
      expect(result.answers[1].isCorrect, isFalse);
      expect(result.answers[1].isWrong, isFalse);
      controller.dispose();
    });

    test(
        'verifyOtp throws OtpVerifiedLoginRequiredException when no password is in RAM and NetworkImageView validates URIs',
        () async {
      final mockClient = MockClient((req) async {
        if (req.url.path == ApiConstants.checkOtp) {
          return http.Response('"VERIFIED"', 200);
        }
        return jsonRes({});
      });

      final auth = ApiAuthRepository(
        store: MemoryKeyValueStore(),
        httpClient: mockClient,
      );

      await expectLater(
        () => auth.verifyOtp(email: 'aysel@hazirol.az', code: '123456'),
        throwsA(isA<OtpVerifiedLoginRequiredException>()),
      );

      expect(
        NetworkImageView.resolveUri('/api/v1/file-storage/abc/download')
            .toString(),
        '${ApiConstants.baseUrl}/api/v1/file-storage/abc/download',
      );
      expect(NetworkImageView.resolveUri('javascript:alert(1)'), isNull);
      expect(NetworkImageView.resolveUri('   '), isNull);
    });

    test(
        'supportsAppleSignIn is false on API auth, updates notification prefs, and falls back to /result on 409 finish',
        () async {
      bool? lastStudyPref;
      var resultFetched = false;
      const quizId = '55555555-5555-5555-5555-555555555555';
      const attemptId = '66666666-6666-6666-6666-666666666666';

      final mockClient = MockClient((req) async {
        final path = req.url.path;
        if (path == ApiConstants.login) {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'accessToken': _makeJwt(),
                'refreshToken': 'r-1',
                'status': 'ACTIVE',
                'isVerified': true,
              }),
            ),
            200,
            headers: {
              'content-type': 'application/json; charset=utf-8',
              'date': 'Mon, 14 Dec 2026 12:00:00 GMT',
            },
          );
        }
        if (path == ApiConstants.notificationPreferences &&
            req.method == 'PUT') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          lastStudyPref = body['study'] as bool?;
          return jsonRes({'streak': lastStudyPref, 'study': lastStudyPref});
        }
        if (path == ApiConstants.notificationPreferences &&
            req.method == 'GET') {
          return jsonRes({'streak': true, 'study': true});
        }
        if (path == ApiConstants.attemptFinish(attemptId)) {
          return jsonRes(
            {'status': 409, 'message': 'Cəhd artıq bitib'},
            status: 409,
          );
        }
        if (path == ApiConstants.attemptResult(attemptId)) {
          resultFetched = true;
          return jsonRes({
            'correctCount': 1,
            'wrongCount': 0,
            'blankCount': 0,
            'scorePct': 100,
            'durationMs': 5000,
            'items': const [],
          });
        }
        return jsonRes({});
      });

      final auth = ApiAuthRepository(
        store: MemoryKeyValueStore(),
        httpClient: mockClient,
      );
      expect(auth.supportsAppleSignIn, isFalse);

      await auth.loginWithEmail(
        email: 'aysel@hazirol.az',
        password: 'Password123',
      );
      await auth.updateRemindersEnabled(false);
      expect(lastStudyPref, isFalse);
      expect(auth.currentUser?.remindersEnabled, isFalse);

      final quiz = ApiQuizRepository(client: auth.client);
      final res = await quiz.finishSession(
        attemptId: attemptId,
        quizId: quizId,
        topicId: 'topic-1',
        subjectId: 'sub-1',
        quizTitle: 'Test',
        questions: const [],
        fallbackElapsed: const Duration(seconds: 5),
      );
      expect(resultFetched, isTrue);
      expect(res.scorePercent, 100);
    });

    test(
        'syncPostLoginWithServer: false keeps login on API and makes zero post-login HTTP calls',
        () async {
      final hitPaths = <String>[];
      final mockClient = MockClient((request) async {
        hitPaths.add(request.url.path);
        if (request.url.path == ApiConstants.login) {
          return jsonRes({
            'accessToken': _makeJwt(email: 'aysel@hazirol.az'),
            'refreshToken': 'refresh-123',
            'status': 'ACTIVE',
            'isVerified': true,
          });
        }
        return jsonRes({'message': 'Unexpected post-login HTTP call'},
            status: 500);
      });

      final store = MemoryKeyValueStore();
      final auth = ApiAuthRepository(
        store: store,
        httpClient: mockClient,
        syncPostLoginWithServer: false,
      );
      final err = await auth.loginWithEmail(
        email: 'aysel@hazirol.az',
        password: 'Password123',
      );
      expect(err, isNull);
      expect(auth.isAuthenticated, isTrue);
      expect(auth.currentUser?.activeTrackId, 'track_mag');
      expect(hitPaths, [ApiConstants.login]);

      // Post-login operations must work locally without triggering HTTP calls.
      await auth.updateActiveTrack('track_dq');
      await auth.updateDailyGoal(20);
      await auth.updateRemindersEnabled(true);
      await auth.awardLocalXp(40);

      final progress = LocalProgressRepository(store: store, auth: auth);
      final catalog = MockCatalogRepository(progressRepository: progress);
      final quiz = MockQuizRepository();
      final rewards = LocalRewardRepository(
        store: store,
        auth: auth,
        catalog: catalog,
      );
      final leaderboard = MockLeaderboardRepository(
        auth: auth,
        rewards: rewards,
      );

      final subjects = await catalog.getSubjects();
      expect(subjects, isNotEmpty);
      final session = await quiz.startSession('inf_t1_q1');
      expect(session.isServerGraded, isFalse);
      expect(session.questions, isNotEmpty);
      final coins = await rewards.claim(null);
      expect(coins, LocalRewardRepository.dailyCoins);
      final board = await leaderboard.getBoard(LeaderboardPeriod.weekly);
      expect(board.isMock, isTrue);

      expect(auth.currentUser?.activeTrackId, 'track_mag');
      expect(auth.currentUser?.dailyGoalQuestions, 20);
      expect(auth.currentUser?.remindersEnabled, isTrue);
      expect(auth.currentUser?.xpPoints, 40);
      expect(hitPaths, [ApiConstants.login]);
    });
  });
}
