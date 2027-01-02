import 'package:hazirol_mobile/data/models/daily_records.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart'
    show MethodChannelFirebase;
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show
        JSONMethodCodec,
        MethodCall,
        MethodChannel,
        MissingPluginException,
        SystemChannels;
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/app/hazirol_app.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/design_system/widgets/network_image_view.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/api/api_catalog_repository.dart';
import 'package:hazirol_mobile/data/api/api_energy_controller.dart';
import 'package:hazirol_mobile/data/api/api_extras_repository.dart';
import 'package:hazirol_mobile/data/api/api_leaderboard_repository.dart';
import 'package:hazirol_mobile/data/api/api_progress_repository.dart';
import 'package:hazirol_mobile/data/api/api_quiz_repository.dart';
import 'package:hazirol_mobile/data/api/api_reward_repository.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_leaderboard_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/models/question.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/models/topic.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_editor.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_style.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_view.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:hazirol_mobile/features/profile/profile_invite.dart';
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
  testWidgets('iOS registers FCM after APNs becomes available', (tester) async {
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    const channel = MethodChannel('plugins.flutter.io/firebase_messaging');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      debugDefaultTargetPlatformOverride = null;
      MethodChannelFirebase.appInstances.clear();
      MethodChannelFirebase.isCoreInitialized = false;
      TestFirebaseCoreHostApi.setUp(null);
    });

    var apnsReady = false;
    final messagingCalls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      messagingCalls.add(call.method);
      return switch (call.method) {
        'Messaging#setAutoInitEnabled' => {'isAutoInitEnabled': true},
        'Messaging#getAPNSToken' => {'token': apnsReady ? 'apns' : null},
        'Messaging#getToken' => {'token': 'fcm'},
        _ => throw MissingPluginException(call.method),
      };
    });

    final store = MemoryKeyValueStore();
    final accessToken = _makeJwt();
    await store.write('api_access_token', accessToken);
    final registrations = <http.Request>[];
    final auth = ApiAuthRepository(
      store: store,
      httpClient: MockClient((request) async {
        if (request.url.path == ApiConstants.pushTokens) {
          registrations.add(request);
          return http.Response('', 200);
        }
        return http.Response('{}', 404);
      }),
    );

    final sync = auth.syncPushToken();
    await tester.pump();
    expect(messagingCalls, [
      'Messaging#setAutoInitEnabled',
      'Messaging#getAPNSToken',
    ]);
    expect(registrations, isEmpty);

    apnsReady = true;
    await tester.pump(const Duration(seconds: 1));
    await sync;
    expect(registrations, hasLength(1));
    expect(
      registrations.single.headers['Authorization'],
      'Bearer $accessToken',
    );
    expect(jsonDecode(registrations.single.body), {
      'token': 'fcm',
      'platform': 'IOS',
      'locale': 'az',
    });
    expect(auth.cachedFcmToken, 'fcm');
    debugDefaultTargetPlatformOverride = null;
  });

  group('Swagger contract verification (api-docs.json)', () {
    final spec = jsonDecode(File('api-docs.json').readAsStringSync())
        as Map<String, dynamic>;
    final paths = spec['paths'] as Map<String, dynamic>;

    String normalize(String path) =>
        path.replaceAll(RegExp(r'\{[^}]+\}'), '{}').replaceAll('/X', '/{}');

    final specPaths = <String, Set<String>>{};
    for (final e in paths.entries) {
      specPaths
          .putIfAbsent(normalize(e.key), () => <String>{})
          .addAll((e.value as Map<String, dynamic>)
              .keys
              .map((m) => m.toUpperCase()));
    }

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
      'appleMobile': ApiConstants.appleMobile,
      'me': ApiConstants.me,
      'meOnboarding': ApiConstants.meOnboarding,
      'meOnboardingDiagnostic': ApiConstants.meOnboardingDiagnostic,
      'mePreferences': ApiConstants.mePreferences,
      'updateUser': ApiConstants.updateUser,
      'myTracks': ApiConstants.myTracks,
      'myTrack': ApiConstants.myTrack(x),
      'myTrackActive': ApiConstants.myTrackActive(x),
      'devices': ApiConstants.devices,
      'myDevice': ApiConstants.myDevice(x),
      'catalogTracks': ApiConstants.catalogTracks,
      'subjects': ApiConstants.subjects,
      'freeSamples': ApiConstants.freeSamples,
      'subjectTopics': ApiConstants.subjectTopics(x),
      'subjectMocks': ApiConstants.subjectMocks(x),
      'topicMocks': ApiConstants.topicMocks(x),
      'topicQuizzes': ApiConstants.topicQuizzes(x),
      'generalMocks': ApiConstants.generalMocks,
      'attempts': ApiConstants.attempts,
      'attemptsCustomPractice': ApiConstants.attemptsCustomPractice,
      'attemptsHistory': ApiConstants.attemptsHistory,
      'attemptsInProgress': ApiConstants.attemptsInProgress,
      'attempt': ApiConstants.attempt(x),
      'attemptAbandon': ApiConstants.attemptAbandon(x),
      'attemptFinish': ApiConstants.attemptFinish(x),
      'attemptResult': ApiConstants.attemptResult(x),
      'attemptProgress': ApiConstants.attemptProgress(x),
      'attemptAnswer': ApiConstants.attemptAnswer(x, x),
      'attemptFlag': ApiConstants.attemptFlag(x, x),
      'examMistakes': ApiConstants.examMistakes,
      'examMistakesSummary': ApiConstants.examMistakesSummary,
      'examMistakesReplay': ApiConstants.examMistakesReplay,
      'examMistake': ApiConstants.examMistake(x),
      'weakTopicsReview': ApiConstants.weakTopicsReview,
      'questionReport': ApiConstants.questionReport(x),
      'contentSaved': ApiConstants.contentSaved,
      'contentSavedIds': ApiConstants.contentSavedIds,
      'contentSavedItem': ApiConstants.contentSavedItem(x, x),
      'topicNote': ApiConstants.topicNote(x),
      'energy': ApiConstants.energy,
      'energyClaimDailyFree': ApiConstants.energyClaimDailyFree,
      'energyConsume': ApiConstants.energyConsume,
      'energyWidget': ApiConstants.energyWidget,
      'energyRefill': ApiConstants.energyRefill,
      'energyClaimAdReward': ApiConstants.energyClaimAdReward,
      'wallet': ApiConstants.wallet,
      'walletTransactions': ApiConstants.walletTransactions,
      'rewardsState': ApiConstants.rewardsState,
      'rewardsAdsClaim': ApiConstants.rewardsAdsClaim,
      'rewardsChestDailyClaim': ApiConstants.rewardsChestDailyClaim,
      'rewardsChestGoalClaim': ApiConstants.rewardsChestGoalClaim,
      'rewardsChestTopicClaim': ApiConstants.rewardsChestTopicClaim,
      'rewardsStreakRepair': ApiConstants.rewardsStreakRepair,
      'shopItems': ApiConstants.shopItems,
      'shopPurchase': ApiConstants.shopPurchase,
      'shopHintsConsume': ApiConstants.shopHintsConsume,
      'progressOverview': ApiConstants.progressOverview,
      'progressStatistics': ApiConstants.progressStatistics,
      'progressRecords': ApiConstants.progressRecords,
      'progressGoal': ApiConstants.progressGoal,
      'progressAnalytics': ApiConstants.progressAnalytics,
      'progressDailyPlan': ApiConstants.progressDailyPlan,
      'progressExamPrep': ApiConstants.progressExamPrep,
      'progressPrediction': ApiConstants.progressPrediction,
      'progressSubjectTopics': ApiConstants.progressSubjectTopics(x),
      'gamificationProfile': ApiConstants.gamificationProfile,
      'gamificationAchievements': ApiConstants.gamificationAchievements,
      'gamificationMedals': ApiConstants.gamificationMedals,
      'gamificationXpHistory': ApiConstants.gamificationXpHistory,
      'checkIn': ApiConstants.checkIn,
      'leaguesCurrent': ApiConstants.leaguesCurrent,
      'leagueResultAcknowledge': ApiConstants.leagueResultAcknowledge(x),
      'leagueResultsHistory': ApiConstants.leagueResultsHistory,
      'publicProfile': ApiConstants.publicProfile(x),
      'entitlementsAccess': ApiConstants.entitlementsAccess,
      'billingDiamonds': ApiConstants.billingDiamonds,
      'billingDiamondsTransactions': ApiConstants.billingDiamondsTransactions,
      'billingStore': ApiConstants.billingStore,
      'billingSubscription': ApiConstants.billingSubscription,
      'billingSubscriptionCancel': ApiConstants.billingSubscriptionCancel,
      'billingSubscriptionSubject': ApiConstants.billingSubscriptionSubject,
      'billingPurchases': ApiConstants.billingPurchases,
      'billingPayments': ApiConstants.billingPayments,
      'billingReferral': ApiConstants.billingReferral,
      'billingReferralApply': ApiConstants.billingReferralApply,
      'billingExamPackTopic': ApiConstants.billingExamPackTopic(x),
      'billingPromoMine': ApiConstants.billingPromoMine,
      'billingPromoQuote': ApiConstants.billingPromoQuote,
      'billingPromoRedeem': ApiConstants.billingPromoRedeem,
      'socialFeed': ApiConstants.socialFeed,
      'socialFeedHead': ApiConstants.socialFeedHead,
      'socialPostShareQuestion': ApiConstants.socialPostShareQuestion,
      'socialPost': ApiConstants.socialPost(x),
      'socialStories': ApiConstants.socialStories,
      'socialStorySeen': ApiConstants.socialStorySeen(x),
      'socialActivity': ApiConstants.socialActivity,
      'socialActivityRead': ApiConstants.socialActivityRead,
      'socialActivityReadBatch': ApiConstants.socialActivityReadBatch,
      'socialPostAnswer': ApiConstants.socialPostAnswer(x),
      'socialPostKudos': ApiConstants.socialPostKudos(x),
      'socialPostComments': ApiConstants.socialPostComments(x),
      'socialPostComment': ApiConstants.socialPostComment(x, x),
      'socialFriendStreaks': ApiConstants.socialFriendStreaks,
      'socialFriendStreakInvite': ApiConstants.socialFriendStreakInvite(x),
      'socialFriendStreakAccept': ApiConstants.socialFriendStreakAccept(x),
      'socialFriendStreak': ApiConstants.socialFriendStreak(x),
      'socialFriendStreakNudge': ApiConstants.socialFriendStreakNudge(x),
      'socialSuggestions': ApiConstants.socialSuggestions,
      'socialSuggestionsHidden': ApiConstants.socialSuggestionsHidden,
      'socialSuggestionHidden': ApiConstants.socialSuggestionHidden(x),
      'socialUsersSearch': ApiConstants.socialUsersSearch,
      'socialUserFollow': ApiConstants.socialUserFollow(x),
      'socialUserFollowers': ApiConstants.socialUserFollowers(x),
      'socialUserFollowing': ApiConstants.socialUserFollowing(x),
      'socialBlocks': ApiConstants.socialBlocks,
      'socialUserBlock': ApiConstants.socialUserBlock(x),
      'socialMutes': ApiConstants.socialMutes,
      'socialUserMute': ApiConstants.socialUserMute(x),
      'socialUserReport': ApiConstants.socialUserReport(x),
      'socialPreferences': ApiConstants.socialPreferences,
      'publicOnboardingTracks': ApiConstants.publicOnboardingTracks,
      'publicOnboardingDiagnostic': ApiConstants.publicOnboardingDiagnostic,
      'publicOnboardingDiagnosticCheck':
          ApiConstants.publicOnboardingDiagnosticCheck,
      'mobileHome': ApiConstants.mobileHome,
      'mobileBanners': ApiConstants.mobileBanners,
      'mobileWidgetSnapshot': ApiConstants.mobileWidgetSnapshot,
      'notifications': ApiConstants.notifications,
      'notificationPreferences': ApiConstants.notificationPreferences,
      'pushTokens': ApiConstants.pushTokens,
      'publicFaqs': ApiConstants.publicFaqs,
      'legal': ApiConstants.legal(x),
      'supportMessages': ApiConstants.supportMessages,
      'publicContactUs': ApiConstants.publicContactUs,
      'fileImageUpload': ApiConstants.fileImageUpload,
      'fileDownload': ApiConstants.fileDownload(x),
      'fileUrl': ApiConstants.fileUrl(x),
    };

    for (final entry in constants.entries) {
      test('${entry.key} exists in api-docs.json and is non-admin', () {
        expect(entry.value.contains('/admin'), isFalse);
        expect(specPaths.containsKey(normalize(entry.value)), isTrue,
            reason: '${entry.value} missing from api-docs.json');
      });
    }

    // Planned endpoints implemented in client repositories before the OpenAPI
    // snapshot (api-docs.json) is regenerated. Keep non-admin verification on
    // every entry and move each into `constants` once documented.
    final pendingBackendEndpoints = <String, String>{
      'gamesCatalog': ApiConstants.gamesCatalog,
      'gamesAttemptsInProgress': ApiConstants.gamesAttemptsInProgress,
      'gameStartAttempt': ApiConstants.gameStartAttempt(x),
      'gameAttempt': ApiConstants.gameAttempt(x),
      'gameAttemptBeginTimer': ApiConstants.gameAttemptBeginTimer(x),
      'gameAttemptBatch': ApiConstants.gameAttemptBatch(x),
      'gameAttemptStepComplete': ApiConstants.gameAttemptStepComplete(x, 1),
      'gameAttemptTimeBoost': ApiConstants.gameAttemptTimeBoost(x),
      'gameAttemptFinish': ApiConstants.gameAttemptFinish(x),
      'gameAttemptAbandon': ApiConstants.gameAttemptAbandon(x),
      'mobileSheets': ApiConstants.mobileSheets,
      'mobileSheetEvents': ApiConstants.mobileSheetEvents,
      'publicProfileByUsername': ApiConstants.publicProfileByUsername(x),
      'socialConfig': ApiConstants.socialConfig,
      'socialContactsMatch': ApiConstants.socialContactsMatch,
      'userMePhone': ApiConstants.userMePhone,
      'userMePhoneDiscoverability': ApiConstants.userMePhoneDiscoverability,
    };

    for (final entry in pendingBackendEndpoints.entries) {
      test('${entry.key} pending endpoint is non-admin', () {
        expect(entry.value.contains('/admin'), isFalse);
      });
    }

    test('API repositories only call documented method+path pairs', () {
      final callPattern = RegExp(
        r'_client\s*\.\s*(get|getList|post|postMultipart|postRawString|put|patch|delete)\s*\(\s*ApiConstants\.(\w+)',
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
            'postRawString' || 'postMultipart' => 'POST',
            final other => other.toUpperCase(),
          };
          final constant = m.group(2)!;
          final path = constants[constant];
          if (path == null) {
            final pendingPath = pendingBackendEndpoints[constant];
            expect(pendingPath, isNotNull,
                reason: 'ApiConstants.$constant in ${file.path} not mapped');
            expect(pendingPath!.contains('/admin'), isFalse);
            continue;
          }
          final methods = specPaths[normalize(path)];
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

        if (path == ApiConstants.billingDiamonds && method == 'GET') {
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

        if (path == ApiConstants.rewardsState && method == 'GET') {
          return jsonRes({
            'balance': 18,
            'dayOrdinal': 20446,
            'streak': 4,
            'longestStreak': 5,
            'dailyChest': {'claimed': false, 'available': true, 'diamonds': 10},
            'goalChest': {'claimed': false, 'available': false, 'diamonds': 15},
            'topicChests': const [],
            'practiceDays': [20446],
            'frozenDays': const [],
            'repairs': const [],
          });
        }

        if (path == ApiConstants.shopItems && method == 'GET') {
          return jsonRes({'balance': 18, 'items': const []});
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
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final label = body['label'] as String?;
          answered[q1Id] = label;
          if (body['check'] == true) {
            return jsonRes({
              'questionId': q1Id,
              'selectedLabel': label,
              'correctLabel': 'B',
              'outcome': label == 'B' ? 'CORRECT' : 'WRONG',
              'explanation': 'Hər addım 2 dəfə artır.',
              'locked': true,
            });
          }
          return http.Response('', 200);
        }

        if (path == ApiConstants.attemptAnswer(attemptId, q2Id) &&
            method == 'PUT') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final label = body['label'] as String?;
          answered[q2Id] = label;
          if (body['check'] == true) {
            return jsonRes({
              'questionId': q2Id,
              'selectedLabel': label,
              'correctLabel': 'B',
              'outcome': label == 'B' ? 'CORRECT' : 'WRONG',
              'explanation': null,
              'locked': true,
            });
          }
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

        if (path == ApiConstants.leaguesCurrent && method == 'GET') {
          return jsonRes({
            'weekId': '2026-W53',
            'status': 'ACTIVE',
            'tier': 'BRONZE',
            'promotionZoneSize': 15,
            'demotionZoneSize': 0,
            'entries': [
              {
                'position': 1,
                'userId': '99999999-9999-9999-9999-999999999991',
                'displayName': 'Tural Əliyev',
                'weeklyXp': 220,
                'zone': 'PROMOTION',
                'isMe': false,
              },
              {
                'position': 2,
                'userId': '11111111-1111-1111-1111-111111111111',
                'displayName': 'aysel_m',
                'weeklyXp': 85,
                'zone': 'PROMOTION',
                'isMe': true,
              },
            ],
            'me': {'eligible': true, 'tier': 'BRONZE', 'position': 2, 'weeklyXp': 85},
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
      expect(meEntry.rankTier, 'BRONZE');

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

      expect(find.byKey(const Key('home_module_banner')), findsOneWidget);
      expect(find.text('BÖLMƏ 1 · MAGİSTRATURA'), findsOneWidget);
      expect(find.text('Məntiq'), findsOneWidget);

      expect(find.text('Ədədi ardıcıllıqlar'), findsOneWidget);
      await tester.tap(find.text('Ədədi ardıcıllıqlar'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Variant 1'), findsOneWidget);
      await tester.tap(find.text('BAŞLA: +20 XP'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('quiz_start_with_energy')));
      await tester.pumpAndSettle();

      // Question 1: untimed server lesson checks immediately via check:true
      expect(find.text('1/2'), findsOneWidget);
      await tester.tap(find.text('B'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('NÖVBƏTİ'));
      await tester.pumpAndSettle();
      expect(find.text('Hər addım 2 dəfə artır.'), findsOneWidget);
      await tester.tap(find.text('DAVAM ET'));
      await tester.pumpAndSettle();

      // Question 2: select wrong A, verify feedback banner, then complete retry
      expect(find.text('2/2'), findsOneWidget);
      await tester.tap(find.text('A'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('NÖVBƏTİ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('DAVAM ET'));
      await tester.pumpAndSettle();

      // Retry phase replays missed Q2 locally without re-submitting locked PUT
      expect(find.text('Səhv təkrarı'), findsOneWidget);
      await tester.tap(find.text('B'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('NÖVBƏTİ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('NƏTİCƏYƏ BAX'));
      await tester.pumpAndSettle();

      // Close the automatic first-test celebration before inspecting the result.
      for (var i = 0;
          i < 20 && find.text('NÖVBƏTİ').evaluate().isNotEmpty;
          i++) {
        await tester.tap(find.text('NÖVBƏTİ'));
        await tester.pumpAndSettle();
      }
      for (var i = 0;
          i < 20 && find.text('Növbəti').evaluate().isNotEmpty;
          i++) {
        await tester.tap(find.text('Növbəti'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Keç'));
      await tester.pumpAndSettle();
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

      // Switch to Liderlər tab (with 1 completed test, locked gate is shown; verify real data in Profile)
      await tester.tap(find.byKey(const Key('home_avatar_profile_button')));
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
        if (req.url.path == ApiConstants.billingDiamonds) {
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
        () => authA.client.get(ApiConstants.billingDiamonds, auth: true),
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
        if (req.url.path == ApiConstants.billingDiamonds) {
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
        () => authB.client.get(ApiConstants.billingDiamonds, auth: true),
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
        'ApiRewardRepository resets cache across account switch and keeps diamonds server-authoritative',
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
        if (path == ApiConstants.rewardsState) {
          return jsonRes({
            'balance': activeUser.startsWith('a') ? 45 : 3,
            'dayOrdinal': 20446,
            'streak': activeUser.startsWith('a') ? 7 : 0,
            'longestStreak': activeUser.startsWith('a') ? 10 : 0,
            'dailyChest': {
              'claimed': false,
              'available': true,
              'diamonds': 10,
            },
            'goalChest': {
              'claimed': false,
              'available': false,
              'diamonds': 15,
            },
            'topicChests': const [],
            'practiceDays': activeUser.startsWith('a') ? [20446] : const [],
            'frozenDays': const [],
            'repairs': const [],
          });
        }
        if (path == ApiConstants.rewardsChestDailyClaim) {
          expect(req.headers['Idempotency-Key'], isNotEmpty);
          return jsonRes({'diamonds': 10, 'balance': 55});
        }
        if (path == ApiConstants.shopItems) {
          return jsonRes({
            'balance': activeUser.startsWith('a') ? 45 : 3,
            'items': const [],
          });
        }
        if (path == ApiConstants.billingDiamonds) {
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

      // Daily chest uses server endpoint with Idempotency-Key and updates balance
      final gained = await rewards.claim(null);
      expect(gained, 10);
      expect(rewards.state.balance, 55);
      expect(rewards.state.dailyClaimed, isTrue);

      // Switch to User B: User A's 55 diamonds and 7 streak must be cleared immediately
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
          final page =
              int.tryParse(req.url.queryParameters['page'] ?? '0') ?? 0;
          if (page == 0) {
            return jsonRes([
              for (var i = 0; i < 100; i++)
                {
                  'quizId': 'quiz-$i',
                  'subjectId': subjectId,
                  'topicId': 'topic-1',
                  'scorePct': i == 1 ? 80 : 100,
                  'correctCount': i == 1 ? 8 : 10,
                  'wrongCount': i == 1 ? 2 : 0,
                  if (i < 4) 'finishedAt': '2026-12-14T20:0${4 - i}:00Z',
                },
            ]);
          }
          return jsonRes([
            {
              'quizId': 'quiz-100',
              'subjectId': subjectId,
              'topicId': 'topic-1',
              'scorePct': 90,
              'correctCount': 9,
              'wrongCount': 1,
              'finishedAt': '2026-12-14T19:59:00Z',
            },
          ]);
        }
        if (path == ApiConstants.subjects) {
          return jsonRes([
            {
              'id': subjectId,
              'code': 'MATH',
              'name': 'Riyaziyyat',
              'ordinal': 1
            },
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

      final daily = progress.dailyRecords;
      final day = DateTime.utc(2026, 12, 15).millisecondsSinceEpoch ~/
          Duration.millisecondsPerDay;
      expect(daily.best(DailyMetric.correct), (value: 38, day: day));
      expect(daily.best(DailyMetric.flawless).value, 2);
      expect(daily.best(DailyMetric.variety).value, 4);
      expect(daily.totalCorrect, 47);
      expect(daily.activeDays, 2);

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
            {
              'id': trackId,
              'code': 'BAKALAVR',
              'name': 'Abituriyent',
              'ordinal': 1
            },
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
            {
              'quizId': quizId,
              'subjectId': subjectId,
              'topicId': topicId,
              'scorePct': 55
            },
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
      final immediate = await controller.submitAndAdvance();
      await controller.flushPendingSaves();
      await Future<void>.delayed(Duration.zero);
      final result = immediate ?? controller.result;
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
          if (body.containsKey('study')) {
            expect(body.keys, ['study']);
            lastStudyPref = body['study'] as bool?;
          }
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
      expect(lastStudyPref, isNull);
      await auth.updateStudyPush(true);
      expect(lastStudyPref, isTrue);
      await auth.updateStudyPush(false);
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
      await auth.updateProfile(
          name: 'Lalə', surname: 'Quliyeva', username: 'lale_q');
      await auth.updateActiveTrack('track_dq');
      await auth.updateDailyGoal(20);
      await auth.updateRemindersEnabled(true);
      await auth.awardLocalXp(40);
      await auth.updateAvatar(const AvatarStyle().withChoice(Feature.hair, 3));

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
      final diamonds = await rewards.claim(null);
      expect(diamonds, LocalRewardRepository.dailyDiamonds);
      final board = await leaderboard.getBoard(LeaderboardPeriod.weekly);
      expect(board.isMock, isTrue);

      expect(auth.currentUser?.activeTrackId, 'track_mag');
      expect(auth.currentUser?.dailyGoalQuestions, 20);
      expect(auth.currentUser?.remindersEnabled, isTrue);
      expect(auth.currentUser?.xpPoints, 40);
      expect(auth.currentUser?.avatar?[Feature.hair], 3);
      expect(auth.currentUser?.username, 'lale_q');
      expect(auth.currentUser?.fullName, 'Lalə Quliyeva');
      expect(hitPaths, [ApiConstants.login]);
    });
  });

  group('Hybrid Avatar Backend Sync', () {
    http.Response jsonRes(Object body, {int status = 200}) =>
        http.Response.bytes(
          utf8.encode(jsonEncode(body)),
          status,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );

    test(
        'updateAvatar uploads PNG, updates user with avatar JSON + fileId, retries 401 multipart, and syncs on login',
        () async {
      const trackId = '22222222-2222-2222-2222-222222222222';
      const uploadedFileId = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
      const remoteInitialFileId = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb';
      final initialServerAvatar = const AvatarStyle()
          .withChoice(Feature.look, 1)
          .withChoice(Feature.hair, 9)
          .withChoice(Feature.outfit, 6);
      var uploadAttempts = 0;
      Map<String, dynamic>? lastUpdateUserBody;
      Map<String, dynamic>? storedServerAvatar =
          initialServerAvatar.toBackendJson();
      var storedServerFileId = remoteInitialFileId;
      var failProfile = false;
      var profileXp = 320;

      final mockClient = MockClient((req) async {
        final path = req.url.path;
        if (path == ApiConstants.login) {
          return jsonRes({
            'accessToken': _makeJwt(sub: 'user-avatar-1'),
            'refreshToken': 'rt-avatar-1',
            'status': 'ACTIVE',
            'isVerified': true,
          });
        }
        if (path == ApiConstants.refresh) {
          return jsonRes({
            'accessToken':
                _makeJwt(sub: 'user-avatar-1', username: 'refreshed'),
            'refreshToken': 'rt-avatar-2',
          });
        }
        if (path == ApiConstants.myTracks) {
          return jsonRes([
            {'trackId': trackId, 'active': true},
          ]);
        }
        if (path == ApiConstants.devices ||
            path == ApiConstants.notificationPreferences) {
          return jsonRes({});
        }
        if (path == ApiConstants.me) {
          if (failProfile) return jsonRes({'message': 'offline'}, status: 500);
          return jsonRes({'id': 'user-avatar-1','name':'Aysel'});
        }
        if (path == ApiConstants.gamificationProfile) {
          return jsonRes({
            'userId': 'user-avatar-1',
            'totalXp': profileXp,
            'rankLabel': 'Gümüş II',
            'nextThreshold': 400,
            'currentStreak': 5,
            'longestStreak': 8,
            'avatar': storedServerAvatar,
            'photoFileId': storedServerFileId,
          });
        }
        if (path == ApiConstants.fileImageUpload) {
          uploadAttempts++;
          if (uploadAttempts == 1) {
            return jsonRes({'status': 401, 'message': 'Expired'}, status: 401);
          }
          expect(req.headers['content-type'], contains('multipart/form-data'));
          expect(req.bodyBytes, isNotEmpty);
          return jsonRes({
            'fileId': uploadedFileId,
            'fileName': 'avatar_user-avatar-1.png',
            'fileSize': 123,
            'fileType': 'image/png',
          }, status: 201);
        }
        if (path == ApiConstants.updateUser && req.method == 'PUT') {
          lastUpdateUserBody = jsonDecode(req.body) as Map<String, dynamic>;
          storedServerAvatar =
              lastUpdateUserBody!['avatar'] as Map<String, dynamic>;
          storedServerFileId =
              lastUpdateUserBody!['profilePhotoFileId'] as String;
          return jsonRes({
            'id': 'user-avatar-1',
            'profilePhotoFileId': storedServerFileId,
            'avatar': storedServerAvatar,
          });
        }
        return jsonRes({'status': 404, 'message': 'Not found'}, status: 404);
      });

      final store = MemoryKeyValueStore();
      final auth = ApiAuthRepository(
        store: store,
        httpClient: mockClient,
        avatarPngRenderer: (_) async =>
            Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3]),
      );
      final avatars = AvatarStore(store, auth: auth);
      addTearDown(avatars.dispose);

      expect(
        await auth.loginWithEmail(
          email: 'aysel@hazirol.az',
          password: 'Password123',
        ),
        isNull,
      );
      profileXp = 340;
      await auth.refreshProfile();
      expect(auth.currentUser?.xpPoints, 340);
      expect(auth.currentUser?.name, 'Aysel');
      failProfile = true;
      profileXp = 360;
      await expectLater(auth.refreshProfile(), throwsA(isA<ApiException>()));
      expect(auth.currentUser?.xpPoints, 360);
      failProfile = false;
      expect(auth.currentRank, (label: 'Gümüş II', threshold: 400));
      expect(auth.currentUser?.avatar, initialServerAvatar);
      expect(auth.currentUser?.profilePhotoFileId, remoteInitialFileId);
      expect(avatars.read('user-avatar-1'), initialServerAvatar);

      final edited = initialServerAvatar
          .withChoice(Feature.eyes, 17)
          .withChoice(Feature.mouth, 16)
          .withChoice(Feature.beard, 12)
          .withChoice(Feature.mustache, 13)
          .withChoice(Feature.hair, 27)
          .withChoice(Feature.accessory, 18)
          .withChoice(Feature.glasses, 19)
          .withChoice(Feature.outfit, 4);
      await avatars.save('user-avatar-1', edited);

      expect(uploadAttempts, 2);
      expect(lastUpdateUserBody?['profilePhotoFileId'], uploadedFileId);
      expect(lastUpdateUserBody?['avatar']?['version'], 1);
      expect(lastUpdateUserBody?['avatar']?['eyes'], 17);
      expect(lastUpdateUserBody?['avatar']?['mouth'], 16);
      expect(lastUpdateUserBody?['avatar']?['beard'], 12);
      expect(lastUpdateUserBody?['avatar']?['mustache'], 13);
      expect(lastUpdateUserBody?['avatar']?['hair'], 27);
      expect(lastUpdateUserBody?['avatar']?['accessory'], 18);
      expect(lastUpdateUserBody?['avatar']?['glasses'], 19);
      expect(lastUpdateUserBody?['avatar']?['outfit'], 4);
      expect(auth.currentUser?.avatar, edited);
      expect(auth.currentUser?.profilePhotoFileId, uploadedFileId);
      expect(avatars.read('user-avatar-1'), edited);
    });

    test('Failed server update throws and leaves local AvatarStore unchanged',
        () async {
      const trackId = '22222222-2222-2222-2222-222222222222';
      final initialStyle = const AvatarStyle().withChoice(Feature.hair, 4);

      final mockClient = MockClient((req) async {
        final path = req.url.path;
        if (path == ApiConstants.login) {
          return jsonRes({
            'accessToken': _makeJwt(sub: 'user-avatar-err'),
            'refreshToken': 'rt-err',
            'status': 'ACTIVE',
            'isVerified': true,
          });
        }
        if (path == ApiConstants.myTracks) {
          return jsonRes([
            {'trackId': trackId, 'active': true},
          ]);
        }
        if (path == ApiConstants.devices ||
            path == ApiConstants.notificationPreferences) {
          return jsonRes({});
        }
        if (path == ApiConstants.gamificationProfile) {
          return jsonRes({
            'userId': 'user-avatar-err',
            'totalXp': 30,
            'currentStreak': 1,
            'avatar': initialStyle.toBackendJson(),
          });
        }
        if (path == ApiConstants.fileImageUpload) {
          return jsonRes({'fileId': 'cccccccc-cccc-cccc-cccc-cccccccccccc'});
        }
        if (path == ApiConstants.updateUser && req.method == 'PUT') {
          return jsonRes({
            'status': 403,
            'message': 'Bu kostyum üçün 250 XP lazımdır.',
            'code': 'AVATAR_OUTFIT_LOCKED',
          }, status: 403);
        }
        return jsonRes({});
      });

      final store = MemoryKeyValueStore();
      final auth = ApiAuthRepository(
        store: store,
        httpClient: mockClient,
        avatarPngRenderer: (_) async => Uint8List.fromList([1, 2, 3, 4]),
      );
      final avatars = AvatarStore(store, auth: auth);
      addTearDown(avatars.dispose);

      await auth.loginWithEmail(
        email: 'aysel@hazirol.az',
        password: 'Password123',
      );
      expect(avatars.read('user-avatar-err'), initialStyle);

      final lockedAttempt = initialStyle.withChoice(Feature.outfit, 4);
      await expectLater(
        avatars.save('user-avatar-err', lockedAttempt),
        throwsA(isA<ApiException>()
            .having((e) => e.status, 'status', 403)
            .having((e) => e.code, 'code', 'AVATAR_OUTFIT_LOCKED')),
      );
      expect(avatars.read('user-avatar-err'), initialStyle);
      expect(auth.currentUser?.avatar, initialStyle);
    });

    test(
        'Leaderboard recognizes the current row when session and row IDs differ',
        () async {
      final mockClient = MockClient((req) async {
        if (req.url.path == ApiConstants.login) {
          return jsonRes({
            'accessToken': _makeJwt(sub: 'session-user'),
            'refreshToken': 'rt-1',
            'status': 'ACTIVE',
            'isVerified': true,
          });
        }
        if (req.url.path == ApiConstants.leaguesCurrent) {
          return jsonRes({
            'status': 'ACTIVE',
            'tier': 'GOLD',
            'entries': [
              {
                'position': 1,
                'userId': 'leaderboard-user',
                'displayName': 'Aysel Məmmədova',
                'weeklyXp': 89,
                'streakDays': 2,
              },
              {
                'position': 1,
                'userId': 'other-user',
                'displayName': 'Nigar Həsənova',
                'weeklyXp': 89,
              },
            ],
            'pairChallenge': {'enabled': false, 'entranceAnimationEnabled': false},
            'me': {'eligible': true, 'position': 1, 'weeklyXp': 89},
          });
        }
        return jsonRes({});
      });
      final auth = ApiAuthRepository(
        store: MemoryKeyValueStore(),
        httpClient: mockClient,
        syncPostLoginWithServer: false,
      );
      await auth.loginWithEmail(
        email: 'aysel@hazirol.az',
        password: 'Password123',
      );
      final leaderboard = ApiLeaderboardRepository(
        client: auth.client,
        auth: auth,
      );

      final board = await leaderboard.getBoard(LeaderboardPeriod.weekly);
      final me = board.entries.where((entry) => entry.isCurrentUser).single;
      expect(board.pairChallengeEnabled, isFalse);
      expect(board.pairChallengeAnimationEnabled, isFalse);
      expect(me.id, 'leaderboard-user');
      expect(me.streakDays, 2);
      expect(board.entries, hasLength(2));
    });

    testWidgets(
        'ApiLeaderboardRepository parses entry avatar/photoFileId and MemberAvatar renders AvatarView',
        (tester) async {
      final competitorAvatar = const AvatarStyle()
          .withChoice(Feature.look, 1)
          .withChoice(Feature.outfit, 7);
      final mockClient = MockClient((req) async {
        if (req.url.path == ApiConstants.login) {
          return jsonRes({
            'accessToken': _makeJwt(sub: 'me-1'),
            'refreshToken': 'rt-1',
            'status': 'ACTIVE',
            'isVerified': true,
          });
        }
        if (req.url.path == ApiConstants.leaguesCurrent) {
          return jsonRes({
            'status': 'ACTIVE',
            'tier': 'GOLD',
            'entries': [
              {
                'position': 1,
                'userId': 'other-1',
                'displayName': 'Tural Əliyev',
                'photoFileId': 'dddddddd-dddd-dddd-dddd-dddddddddddd',
                'avatar': competitorAvatar.toBackendJson(),
                'weeklyXp': 500,
                'zone': 'PROMOTION',
              },
              {
                'position': 2,
                'userId': 'other-2',
                'displayName': 'Nigar Həsənova',
                'weeklyXp': 300,
                'zone': 'PROMOTION',
              },
            ],
            'me': {
              'eligible': true,
              'tier': 'GOLD',
              'position': 2,
              'weeklyXp': 120,
            },
          });
        }
        return jsonRes({});
      });

      final store = MemoryKeyValueStore();
      final auth = ApiAuthRepository(
        store: store,
        httpClient: mockClient,
        syncPostLoginWithServer: false,
      );
      await auth.loginWithEmail(
        email: 'aysel@hazirol.az',
        password: 'Password123',
      );
      final leaderboard = ApiLeaderboardRepository(
        client: auth.client,
        auth: auth,
      );

      final board = await leaderboard.getBoard(LeaderboardPeriod.weekly);
      expect(board.entries[0].avatar, competitorAvatar);
      expect(
        board.entries[0].photoFileId,
        'dddddddd-dddd-dddd-dddd-dddddddddddd',
      );
      expect(board.entries[1].avatar, isNull);
      expect(board.entries[1].photoFileId, isNull);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Row(
              children: [
                MemberAvatar(
                  userId: board.entries[0].id,
                  initials: board.entries[0].initials,
                  fallbackColor: AppColors.primary,
                  avatar: board.entries[0].avatar,
                  photoFileId: board.entries[0].photoFileId,
                ),
                MemberAvatar(
                  userId: board.entries[1].id,
                  initials: board.entries[1].initials,
                  fallbackColor: AppColors.iziOrange,
                  avatar: board.entries[1].avatar,
                  photoFileId: board.entries[1].photoFileId,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AvatarView), findsOneWidget);
      expect(find.text('NH'), findsOneWidget);
    });

    testWidgets('AvatarEditor shows ApiException message on save failure',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: AvatarEditor(
            initial: const AvatarStyle(),
            xp: 30,
            save: (_) async => throw const ApiException(
              message: 'Server avatarı qəbul etmədi.',
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('skin-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Saxla'));
      await tester.pumpAndSettle();
      expect(find.text('Server avatarı qəbul etmədi.'), findsOneWidget);
    });

    test(
        'New OpenAPI v2 endpoints: energy, shop, hints, social, records, delete account, preferences, extras',
        () async {
      final energyNow = DateTime.utc(2026, 12, 27, 9);
      final seenCalls = <String>[];
      const u1 = '11111111-1111-1111-1111-111111111111';
      const u2 = '22222222-2222-2222-2222-222222222222';
      const postId = '33333333-3333-3333-3333-333333333333';
      const qId = '44444444-4444-4444-4444-444444444444';
      const aId = '55555555-5555-5555-5555-555555555555';
      const sId = '66666666-6666-6666-6666-666666666666';

      final mockClient = MockClient((req) async {
        final key = '${req.method} ${req.url.path}';
        seenCalls.add(key);
        switch (key) {
          case 'POST /api/v1/auth/login':
            return jsonRes({
              'accessToken': _makeJwt(sub: u1),
              'refreshToken': 'ref-1',
              'status': 'ACTIVE',
              'isVerified': true,
            });
          case 'GET /api/v1/users/me':
            return jsonRes({
              'id': u1,
              'name': 'Aysel',
              'surname': 'Məmmədova',
              'username': 'aysel_m',
              'followerCount': 12,
              'registeredAt': '2026-01-15T10:00:00Z',
            });
          case 'GET /api/v1/users/me/onboarding':
            return jsonRes({
              'completed': true,
              'dailyGoalQuestions': 20,
              'experienceLevel': 'INTERMEDIATE',
              'remindersEnabled': true,
            });
          case 'PUT /api/v1/users/me/preferences':
            return jsonRes(jsonDecode(req.body));
          case 'GET /api/v1/energy':
            return jsonRes({
              'current': 10,
              'max': 25,
              'unlimited': false,
              'freeClaimAvailable': true,
              'freeClaimedToday': false,
              'refillCostDiamonds': 60,
              'adBonusStep': 5,
              'adsRemainingToday': 3,
              'nextRechargeAt': '2026-12-27T09:03:15Z',
              'lastRechargeAt': '2026-12-27T09:00:00Z',
            });
          case 'POST /api/v1/energy/claim-daily-free':
            return jsonRes({
              'current': 15,
              'max': 25,
              'unlimited': false,
              'freeClaimAvailable': false,
              'freeClaimedToday': true,
              'refillCostDiamonds': 60,
            });
          case 'POST /api/v1/energy/consume':
            return jsonRes({
              'charged': true,
              'energy': {'current': 14, 'max': 25, 'unlimited': false},
            });
          case 'POST /api/v1/energy/refill':
            expect(req.headers['Idempotency-Key'], isNotEmpty);
            return jsonRes({'current': 25, 'max': 25, 'unlimited': false});
          case 'GET /api/v1/rewards/state':
            return jsonRes({
              'balance': 120,
              'dayOrdinal': 20446,
              'streak': 5,
              'longestStreak': 9,
              'hintCount': 2,
              'freezeCount': 1,
            });
          case 'POST /api/v1/shop/purchase':
            expect(req.headers['Idempotency-Key'], isNotEmpty);
            return jsonRes({
              'item': 'HINT',
              'balance': 105,
              'freezeCount': 1,
              'hintCount': 3,
            });
          case 'POST /api/v1/shop/hints/consume':
            return jsonRes({
              'questionId': qId,
              'eliminatedLabels': ['B', 'D'],
              'hintCount': 2,
            });
          case 'GET /api/v1/progress/records':
            return jsonRes({
              'activeDays': 14,
              'totalCorrect': 210,
              'recoveries': 2,
              'steadyWeeks': 3,
              'strongDays': 7,
              'daily': {
                'correct': {'value': 30, 'dayOrdinal': 20446},
              },
              'weekly': {
                'correct': {'value': 95, 'mondayOrdinal': 20442},
              },
            });
          case 'POST /api/v1/content/questions/$qId/report':
            return jsonRes({'reportId': sId, 'status': 'OPEN'});
          case 'GET /api/v1/social/feed':
            return jsonRes({
              'items': [
                {
                  'id': postId,
                  'type': 'WEEKLY_XP',
                  'author': {
                    'userId': u2,
                    'displayName': 'Murad',
                    'totalXp': 400
                  },
                  'title': '400 XP topladı',
                  'kudosCount': 3,
                  'kudosByMe': false,
                },
              ],
              'nextCursor': null,
            });
          case 'POST /api/v1/social/posts/$postId/kudos':
            return jsonRes(
                {'postId': postId, 'kudosByMe': true, 'kudosCount': 4});
          case 'POST /api/v1/social/users/$u2/follow':
            return jsonRes({
              'userId': u2,
              'isFollowing': true,
              'followerCount': 5,
              'followingCount': 8,
            });
          case 'GET /api/v1/gamification/users/$u2/public':
            return jsonRes({
              'userId': u2,
              'displayName': 'Murad',
              'totalXp': 400,
              'currentStreak': 4,
              'stats': {'testsCompleted': 12},
              'medals': ['firstTest'],
            });
          case 'GET /api/v1/gamification/medals':
            return jsonRes({
              'earned': ['firstTest', 'streak7']
            });
          case 'GET /api/v1/mobile/widget-snapshot':
            return jsonRes({
              'dayOrdinal': 20446,
              'streak': 5,
              'weekMask': 31,
              'frozenMask': 0,
              'freezeCount': 1,
              'solvedToday': 8,
              'goalToday': 20,
              'nextGoal': 20,
            });
          case 'GET /api/v1/billing/referral':
            return jsonRes({
              'code': 'AYSEL2026',
              'link': 'https://hazirol.az/?ref=AYSEL2026',
              'rewardDiamonds': 25,
            });
          case 'DELETE /api/v1/users/me':
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            expect(body['confirm'], isTrue);
            return jsonRes({
              'deleted': true,
              'hasActiveSubscription': false,
            });
          default:
            return jsonRes({});
        }
      });

      final store = MemoryKeyValueStore();
      final auth = ApiAuthRepository(store: store, httpClient: mockClient);
      await auth.loginWithEmail(
          email: 'aysel@hazirol.az', password: 'Password123');
      expect(auth.currentUser?.followerCount, 12);
      expect(auth.currentUser?.dailyGoalQuestions, 20);

      final progress = ApiProgressRepository(client: auth.client, auth: auth);
      await progress.syncRemote();
      expect(progress.dailyRecords.activeDays, 14);
      expect(progress.dailyRecords.best(DailyMetric.correct).value, 30);
      await progress.reportQuestion(
        questionId: qId,
        attemptId: aId,
        reason: 'WRONG_ANSWER',
      );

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
      await rewards.refreshDiamonds();
      expect(rewards.state.balance, 120);
      expect(await rewards.purchase(ShopItem.hint), isTrue);
      expect(rewards.state.balance, 105);
      final hint = await rewards.consumeHintForQuestion(
        attemptId: aId,
        questionId: qId,
      );
      expect(hint?.eliminatedLabels, ['B', 'D']);

      final energy = ApiEnergyController(
        now: () => energyNow,
        client: auth.client,
        store: store,
        auth: auth,
        onWalletChanged: rewards.refreshDiamonds,
      );
      await energy.refreshRemote(force: true);
      expect(energy.state.current, 10);
      expect(energy.timeUntilNext(energy.state),
          const Duration(minutes: 3, seconds: 15));
      expect(await energy.claimFree(), 5);
      expect(await energy.consumeForQuestion(attemptId: aId, questionId: qId),
          isTrue);
      expect(energy.state.current, 14);
      expect(await energy.refillFromServer(), isTrue);
      expect(energy.state.current, 25);

      final social = ApiSocialRepository(client: auth.client);
      final feed = await social.getFeed();
      expect(feed.items.single.author.displayName, 'Murad');
      expect((await social.toggleKudos(postId)).kudosCount, 4);
      expect((await social.follow(u2)).isFollowing, isTrue);
      expect((await social.getPublicProfile(u2)).testsCompleted, 12);

      final extras = ApiExtrasRepository(client: auth.client);
      expect(await extras.fetchEarnedMedals(), {'firstTest', 'streak7'});
      expect((await extras.fetchWidgetSnapshot())?.streak, 5);
      expect((await extras.fetchReferral())?.code, 'AYSEL2026');

      await auth.updateDailyGoal(30);
      final del = await auth.deleteAccount();
      expect(del.deleted, isTrue);
      expect(auth.isAuthenticated, isFalse);
      expect(seenCalls, contains('DELETE /api/v1/users/me'));
    });

    test(
        'Daily goal tracking resists stale statistics, sync races, midnight rollover, and syncs rewards/state',
        () async {
      // 2026-12-15 00:30 Baku (UTC+4) == 2026-12-14 20:30 UTC
      var now = DateTime.utc(2026, 12, 14, 20, 30);
      final bakuDayOrdinal =
          DateTime.utc(2026, 12, 15).millisecondsSinceEpoch ~/
              Duration.millisecondsPerDay;
      final staleSyncGate = Completer<void>();
      var statsCall = 0;
      var historyCalls = 0;
      var rewardDailySolved = 0;
      var returnNineFromStats = false;

      final mockClient = MockClient((req) async {
        final path = req.url.path;
        if (path == ApiConstants.login) {
          return jsonRes({
            'accessToken': _makeJwt(sub: 'user-goal'),
            'refreshToken': 'ref-goal',
            'status': 'ACTIVE',
            'isVerified': true,
          });
        }
        if (path == ApiConstants.myTracks) {
          return jsonRes([
            {'trackId': '22222222-2222-2222-2222-222222222222', 'active': true},
          ]);
        }
        if (path == ApiConstants.progressStatistics) {
          statsCall++;
          if (statsCall == 1) {
            await staleSyncGate.future;
            return jsonRes({
              'days': [
                {'day': '2026-12-15', 'answeredCount': 0},
              ],
            });
          }
          if (!returnNineFromStats) {
            // Backend statistics misses Baku today (only returns UTC day 2026-12-14)
            return jsonRes({
              'days': [
                {'day': '2026-12-14', 'answeredCount': 0},
              ],
            });
          }
          return jsonRes({
            'days': [
              {'day': '2026-12-15', 'answeredCount': 9},
            ],
          });
        }
        if (path == ApiConstants.attemptsHistory) {
          historyCalls++;
          return jsonRes([]);
        }
        if (path == ApiConstants.rewardsState) {
          return jsonRes({
            'balance': 20,
            'dayOrdinal': bakuDayOrdinal,
            'streak': 1,
            'longestStreak': 1,
            'dailySolved': rewardDailySolved,
            'goalForDay': 10,
            'dailyChest': {'claimed': false, 'available': true, 'diamonds': 10},
            'goalChest': {'claimed': false, 'available': false, 'diamonds': 15},
            'topicChests': const [],
            'practiceDays': [bakuDayOrdinal],
            'frozenDays': const [],
            'repairs': const [],
          });
        }
        return jsonRes({});
      });

      final store = MemoryKeyValueStore();
      final auth = ApiAuthRepository(
        store: store,
        httpClient: mockClient,
        syncPostLoginWithServer: false,
      );
      await auth.loginWithEmail(
        email: 'aysel@hazirol.az',
        password: 'Password123',
      );
      final progress = ApiProgressRepository(
        client: auth.client,
        auth: auth,
        store: store,
        now: () => now,
      );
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
        now: () => now,
        onDailySolvedSynced: progress.observeRewardDailySolved,
      );

      // Start an initial sync that stalls before returning 0.
      final initialSync = progress.syncRemote();
      await Future<void>.delayed(Duration.zero);

      const q = Question(
        id: 'q1',
        prompt: 'Sual',
        options: [AnswerOption(id: 'A', text: '1')],
        correctOptionId: 'A',
        explanation: 'İzah',
      );
      final reviewAttempt = QuizAttemptResult(
        attemptId: 'att-review-1',
        quizId: 'mistake_replay',
        topicId: '',
        subjectId: 'sub-1',
        quizTitle: 'Səhv təkrarı',
        answers: const [
          AnsweredQuestion(
              question: q, selectedOptionId: 'A', outcome: 'CORRECT'),
        ],
        elapsed: const Duration(seconds: 10),
        serverCorrectCount: 4,
        serverWrongCount: 1,
        serverBlankCount: 0,
        serverScorePercent: 80,
      );

      await progress.saveQuizResult(reviewAttempt);
      // Even though statistics returned only 2026-12-14, the 5 solved questions persist
      // and synthetic review IDs do not inflate completed quiz count.
      expect(progress.getDailySolvedCount(), 5);
      expect(progress.getCompletedQuizzesCount(), 0);

      // Duplicate save for the same attemptId does not double count.
      await progress.saveQuizResult(reviewAttempt);
      expect(progress.getDailySolvedCount(), 5);

      // Unblock the older pre-quiz sync; it must not overwrite the newer result.
      staleSyncGate.complete();
      await initialSync;
      expect(progress.getDailySolvedCount(), 5);

      // When rewards/state returns a higher server dailySolved (e.g., 7) and goalForDay (10),
      // both progress and rewards reflect it.
      rewardDailySolved = 7;
      await rewards.refreshDiamonds();
      expect(progress.getDailySolvedCount(), 7);
      expect(rewards.state.goalFor(20), 10);

      // Lightweight refreshDailySolved updates from /statistics without hitting history.
      returnNineFromStats = true;
      final historyBefore = historyCalls;
      await progress.refreshDailySolved();
      expect(historyCalls, historyBefore);
      expect(progress.getDailySolvedCount(), 9);

      // Crossing Baku midnight resets today's count to 0 immediately.
      now = DateTime.utc(2026, 12, 15, 20, 1); // 2026-12-16 00:01 Baku
      expect(progress.getDailySolvedCount(), 0);

      rewards.dispose();
      catalog.dispose();
      progress.dispose();
      auth.dispose();
    });

    test('syncPushTokenValue registers device before posting push token',
        () async {
      final calls = <String>[];
      final store = MemoryKeyValueStore();
      await store.write('api_access_token', _makeJwt());
      final auth = ApiAuthRepository(
        store: store,
        httpClient: MockClient((req) async {
          calls.add('${req.method} ${req.url.path}');
          return http.Response('{}', 200);
        }),
      );
      await auth.waitUntilBootstrapped();
      await Future<void>.delayed(Duration.zero);
      calls.clear();

      await auth.syncPushTokenValue('fcm-refreshed-token');
      expect(calls, [
        'POST ${ApiConstants.devices}',
        'POST ${ApiConstants.pushTokens}',
      ]);
      expect(auth.cachedFcmToken, 'fcm-refreshed-token');
      auth.dispose();
    });

    test('logout removes a token whose registration is still in flight',
        () async {
      final store = MemoryKeyValueStore();
      await store.write('api_access_token', _makeJwt());
      await store.write('api_refresh_token', 'refresh');
      final registrationStarted = Completer<void>();
      final finishRegistration = Completer<void>();
      final calls = <String>[];
      final auth = ApiAuthRepository(
        store: store,
        httpClient: MockClient((req) async {
          if (req.url.path == ApiConstants.pushTokens && req.method == 'POST') {
            calls.add('register');
            registrationStarted.complete();
            await finishRegistration.future;
          } else if (req.url.path == ApiConstants.pushTokens &&
              req.method == 'DELETE') {
            calls.add('delete:${req.url.queryParameters['token']}');
          } else if (req.url.path == ApiConstants.logout) {
            calls.add('logout');
          }
          return http.Response('{}', 200);
        }),
      );
      await auth.waitUntilBootstrapped();
      final registration = auth.syncPushTokenValue('pending-token');
      await registrationStarted.future;
      final logout = auth.logout();
      await Future<void>.delayed(Duration.zero);
      expect(calls, ['register']);
      finishRegistration.complete();
      await Future.wait([registration, logout]);
      expect(calls, ['register', 'delete:pending-token', 'logout']);
      expect(auth.cachedFcmToken, isNull);
      auth.dispose();
    });

    testWidgets(
        'HazirolApp captures /i/<code> referral link and applies it once authenticated',
        (tester) async {
      final store = MemoryKeyValueStore();
      final appliedCodes = <String>[];
      final releaseSlowRequest = Completer<void>();
      var walletBalance = 20;
      final mockClient = MockClient((req) async {
        final key = '${req.method} ${req.url.path}';
        switch (key) {
          case 'POST /api/v1/billing/referral/apply':
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            appliedCodes.add(body['code'] as String);
            if (body['code'] == 'SLOW') await releaseSlowRequest.future;
            if (body['code'] == 'OFFLINE') return http.Response('{}', 503);
            walletBalance = 70;
            return http.Response(
              jsonEncode({
                'code': body['code'],
                'rewardDiamonds': 50,
                'status': body['code'] == 'WARM99' ? 'PENDING' : 'REWARDED',
                'requiredTests': 2,
              }),
              200,
            );
          case 'GET /api/v1/rewards/state':
            return http.Response(
              jsonEncode({
                'balance': walletBalance,
                'dayOrdinal': 20448,
                'streak': 1,
                'practiceDays': <int>[],
                'frozenDays': <int>[],
                'repairs': <int>[],
              }),
              200,
            );
          default:
            return http.Response('{}', 200);
        }
      });

      final accessToken = _makeJwt();
      await store.write('api_access_token', accessToken);
      final auth = ApiAuthRepository(
        store: store,
        httpClient: mockClient,
        syncPostLoginWithServer: true,
      );
      await auth.waitUntilBootstrapped();
      final pending = ApiAuthRepository.pendingReferralKey(auth.currentUser!.id);
      final other = ApiAuthRepository.pendingReferralKey('other');
      await store.write(other, 'NOT_MINE');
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
      final extras = ApiExtrasRepository(client: auth.client);
      final deps = AppDependencies(
        rewards: rewards,
        authRepository: auth,
        catalogRepository: catalog,
        quizRepository: MockQuizRepository(),
        progressRepository: progress,
        themeController: ThemeController(store: store),
        highlightStore: store,
        extrasRepository: extras,
      );

      tester.platformDispatcher.defaultRouteNameTestValue =
          'https://hazirol.az/i/AYSEL2026';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);

      await tester.pumpWidget(HazirolApp(dependencies: deps));
      await tester.pumpAndSettle();

      expect(appliedCodes, ['AYSEL2026']);
      expect(store.read<String>(pending), isNull);
      expect(rewards.state.balance, 70);
      expect(
        find.text('Dəvət qəbul edildi. Cüzdanınıza 50 almaz əlavə olundu.'),
        findsOneWidget,
      );

      // Warm-start deep link route via platform pushRouteInformation
      Future<void> openLink(String code) async {
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          'flutter/navigation',
          const JSONMethodCodec().encodeMethodCall(
            MethodCall('pushRouteInformation', {
              'location': 'https://hazirol.az/i/$code',
            }),
          ),
          (_) {},
        );
        await tester.pumpAndSettle();
      }

      await openLink('WARM99');
      expect(appliedCodes, ['AYSEL2026', 'WARM99']);
      expect(find.textContaining('Dəvət gözləmədədir.'), findsOneWidget);
      expect(store.read<String>(pending), isNull);

      // A later link survives completion of the earlier in-flight request.
      await openLink('SLOW');
      await openLink('NEXT');
      expect(store.read<String>(pending), 'NEXT');
      releaseSlowRequest.complete();
      await tester.pumpAndSettle();
      expect(appliedCodes, ['AYSEL2026', 'WARM99', 'SLOW', 'NEXT']);
      expect(store.read<String>(pending), isNull);

      // Failed attempts stay attached to the authenticated account.
      await openLink('OFFLINE');
      expect(store.read<String>(pending), 'OFFLINE');
      expect(store.read<String>(other), 'NOT_MINE');

      rewards.dispose();
      catalog.dispose();
      progress.dispose();
      auth.dispose();
    });

    testWidgets('showInvite retries and shows personal invite terms without wallet access',
        (tester) async {
      final store = MemoryKeyValueStore();
      await store.write('api_access_token', _makeJwt());
      var failReferral = true;
      var walletRequests = 0;
      final auth = ApiAuthRepository(
        store: store,
        syncPostLoginWithServer: false,
        httpClient: MockClient((req) async {
          switch ('${req.method} ${req.url.path}') {
            case 'GET /api/v1/billing/referral':
              if (failReferral) return http.Response('{}', 500);
              return http.Response(
                jsonEncode({
                  'code': 'AYSEL2026',
                  'link': 'https://hazirol.az/i/AYSEL2026',
                  'rewardDiamonds': 50,
                  'requiredTests': 3,
                  'invited': 12,
                  'rewarded': 7,
                  'rewardsRemaining': 5,
                }),
                200,
              );
            case 'GET /api/v1/rewards/state':
              walletRequests++;
              return http.Response(
                jsonEncode({
                  'balance': 145,
                  'dayOrdinal': 20448,
                  'streak': 3,
                  'practiceDays': <int>[],
                  'frozenDays': <int>[],
                  'repairs': <int>[],
                }),
                200,
              );
            default:
              return http.Response('{}', 200);
          }
        }),
      );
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
      final deps = AppDependencies(
        rewards: rewards,
        authRepository: auth,
        catalogRepository: catalog,
        quizRepository: MockQuizRepository(),
        progressRepository: progress,
        themeController: ThemeController(store: store),
        highlightStore: store,
        extrasRepository: ApiExtrasRepository(client: auth.client),
      );

      String? copied;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );

      await tester.pumpWidget(
        AppScope(
          dependencies: deps,
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => showInvite(context, auth.currentUser!),
                  child: const Text('Dəvət et'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Dəvət et'));
      await tester.pumpAndSettle();

      expect(
        find.text('Dəvət linki alınmadı. Yenidən yoxlayın.'),
        findsOneWidget,
      );
      expect(find.text('Kopyala'), findsNothing);

      failReferral = false;
      await tester.tap(find.text('Yenidən yoxla'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Kod: AYSEL2026'), findsOneWidget);
      expect(find.textContaining('3 test tamamlamalıdır'), findsOneWidget);
      expect(find.textContaining('Uyğun dəvətə 50 almaz'), findsOneWidget);
      expect(find.textContaining('Qalan mükafat sayı: 5'), findsOneWidget);
      expect(find.textContaining('Dəvət edilənlər: 12'), findsOneWidget);
      expect(find.textContaining('Mükafat qazandıranlar: 7'), findsOneWidget);
      expect(find.textContaining('Almaz balansı'), findsNothing);
      expect(walletRequests, 0);

      await tester.ensureVisible(find.text('Kopyala'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kopyala'));
      await tester.pumpAndSettle();
      expect(copied, 'https://hazirol.az/i/AYSEL2026');

      rewards.dispose();
      catalog.dispose();
      progress.dispose();
      auth.dispose();
    });

    test(
      'fetchMe resolves Keycloak sub to backend userId and rejects subsequent mismatch',
      () async {
        const keycloakSub = '5e9dca14-156a-44e8-b52c-46b6e519c22b';
        const backendUserId = '1a7b19aa-2f63-4618-af28-e00eba3b8c3c';
        var meId = backendUserId;
        final mockClient = MockClient((req) async {
          if (req.url.path == ApiConstants.login) {
            return jsonRes({
              'accessToken': _makeJwt(sub: keycloakSub, email: 'salam@hazirol.az'),
              'refreshToken': 'ref-kc',
              'status': 'ACTIVE',
              'isVerified': true,
            });
          }
          if (req.url.path == ApiConstants.me) {
            return jsonRes({
              'id': meId,
              'name': 'Salam',
              'surname': 'Babayev',
              'username': 'salamki',
              'registeredAt': '2026-12-24T12:43:53.688016Z',
              'followerCount': 2,
              'followingCount': 4,
              'hasPassword': true,
            });
          }
          if (req.url.path == ApiConstants.gamificationProfile) {
            return jsonRes({
              'userId': backendUserId,
              'totalXp': 492,
              'currentStreak': 6,
              'longestStreak': 6,
              'leagueTier': 'BRONZE',
              'rankLabel': 'Bürünc',
            });
          }
          return jsonRes({}, status: 404);
        });

        final store = MemoryKeyValueStore();
        final auth = ApiAuthRepository(store: store, httpClient: mockClient);
        expect(
          await auth.loginWithEmail(
            email: 'salamki',
            password: 'TestPassword123',
          ),
          isNull,
        );
        expect(auth.currentUser?.id, backendUserId);
        expect(auth.currentUser?.username, 'salamki');
        expect(auth.currentUser?.followerCount, 2);
        expect(auth.currentUser?.followingCount, 4);
        expect(auth.currentUser?.registeredAt, isNotNull);

        meId = '99999999-9999-9999-9999-999999999999';
        await auth.fetchMe();
        expect(auth.currentUser?.id, backendUserId);
        await expectLater(
          auth.fetchMe(strict: true),
          throwsA(isA<FormatException>()),
        );
        auth.dispose();
      },
    );
  });
}
