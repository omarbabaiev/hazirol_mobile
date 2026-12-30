import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/app/hazirol_app.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/design_system/widgets/network_image_view.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/api/api_catalog_repository.dart';
import 'package:hazirol_mobile/data/api/api_progress_repository.dart';
import 'package:hazirol_mobile/data/api/api_quiz_repository.dart';
import 'package:hazirol_mobile/data/api/api_reward_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/profile/settings/devices_settings.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

String _jwt({
  String sub = '11111111-1111-1111-1111-111111111111',
  String email = 'user@hazirol.az',
  int? expSeconds,
}) {
  final header = base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'));
  final exp = expSeconds ??
      (DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/
          1000);
  final payload = base64Url.encode(
    utf8.encode(
      jsonEncode({
        'sub': sub,
        'email': email,
        'given_name': 'Aysel',
        'family_name': 'Məmmədova',
        'exp': exp,
      }),
    ),
  );
  return '$header.$payload.sig';
}

http.Response _json(Object body, {int status = 200}) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );

void main() {
  test('ApiClient ignores stale SESSION_REPLACED from a superseded token',
      () async {
    var activeToken = 'old-token';
    var replacedCalls = 0;
    final oldReqGate = Completer<void>();

    final client = ApiClient(
      tokenProvider: () => activeToken,
      onSessionReplaced: () => replacedCalls++,
      httpClient: MockClient((req) async {
        if (req.headers['Authorization'] == 'Bearer old-token') {
          await oldReqGate.future;
          return _json(
            {
              'status': 401,
              'code': 'SESSION_REPLACED',
              'message': 'Old session replaced',
            },
            status: 401,
          );
        }
        return _json({'ok': true});
      }),
    );

    final staleFuture = client.get('/api/v1/subjects', auth: true);
    activeToken = 'new-token';
    oldReqGate.complete();

    await expectLater(staleFuture, throwsA(isA<ApiException>()));
    expect(replacedCalls, 0);
  });

  test('ApiClient triggers onAccountBlocked only for the active token',
      () async {
    var activeToken = 'live-token';
    final blockedCodes = <String?>[];

    final client = ApiClient(
      tokenProvider: () => activeToken,
      onAccountBlocked: (err) => blockedCodes.add(err.code),
      httpClient: MockClient((req) async {
        return _json(
          {
            'status': 403,
            'code': 'ACCOUNT_BLOCKED',
            'message': 'Hesab bloklanıb.',
          },
          status: 403,
        );
      }),
    );

    await expectLater(
      client.get(ApiConstants.me, auth: true),
      throwsA(isA<ApiException>()),
    );
    expect(blockedCodes, ['ACCOUNT_BLOCKED']);
  });

  test('ApiClient sanitizes control characters out of X-Device-Id', () async {
    String? seenHeader;
    final client = ApiClient(
      tokenProvider: () => 'tok',
      deviceIdProvider: () => 'bad-device\r\nInjected: yes',
      httpClient: MockClient((req) async {
        seenHeader = req.headers['X-Device-Id'];
        return _json({});
      }),
    );

    await client.get('/api/v1/public/support/faqs');
    expect(seenHeader, isNull);
  });

  test('NetworkImageView rejects URLs with userinfo', () {
    expect(
      NetworkImageView.resolveUri('https://user:pass@hazirol.az/img.png'),
      isNull,
    );
  });

  test('login ignores legacy 409 device-limit response on POST /users/devices',
      () async {
    var logoutCalled = false;
    final store = MemoryKeyValueStore();
    final auth = ApiAuthRepository(
      store: store,
      httpClient: MockClient((req) async {
        if (req.url.path == ApiConstants.login) {
          return _json({
            'accessToken': _jwt(),
            'refreshToken': 'rt-ok',
            'status': 'ACTIVE',
            'isVerified': true,
          });
        }
        if (req.url.path == ApiConstants.myTracks) {
          return _json([
            {'trackId': '22222222-2222-2222-2222-222222222222', 'active': true},
          ]);
        }
        if (req.url.path == ApiConstants.devices && req.method == 'POST') {
          return _json(
            {
              'status': 409,
              'code': 'DEVICE_LIMIT_REACHED',
              'message':
                  'Aktiv cihaz limitinə çatılıb (1). Bu cihazda davam etmək üçün başqa bir cihazı silin',
            },
            status: 409,
          );
        }
        if (req.url.path == ApiConstants.logout) {
          logoutCalled = true;
          return _json({});
        }
        return _json({});
      }),
    );

    final err = await auth.loginWithEmail(
      email: 'user@hazirol.az',
      password: 'Password123',
    );
    await Future<void>.delayed(Duration.zero);

    expect(err, isNull);
    expect(auth.isAuthenticated, isTrue);
    expect(auth.currentUser, isNotNull);
    expect(logoutCalled, isFalse);
    expect(auth.takeSessionAlertFlag(), isFalse);
    auth.dispose();
  });

  test(
      'verifyActiveSession logs out when device is removed or replaced on server',
      () async {
    final store = MemoryKeyValueStore();
    var mode = 'ok_multi';
    String? myDeviceId;

    final auth = ApiAuthRepository(
      store: store,
      httpClient: MockClient((req) async {
        myDeviceId ??= req.headers['X-Device-Id'];
        if (req.url.path == ApiConstants.login) {
          return _json({
            'accessToken': _jwt(),
            'refreshToken': 'rt-1',
            'status': 'ACTIVE',
            'isVerified': true,
          });
        }
        if (req.url.path == ApiConstants.myTracks) {
          return _json([
            {'trackId': '22222222-2222-2222-2222-222222222222', 'active': true},
          ]);
        }
        if (req.url.path == ApiConstants.devices && req.method == 'POST') {
          return _json({
            'limit': 3,
            'removalsLeft': 2,
            'devices': [
              {
                'id': 'dev-1',
                'deviceId': myDeviceId,
                'platform': 'ANDROID',
                'name': 'This phone',
                'current': true,
                'lastSeenAt': '2026-12-30T10:00:00Z',
              }
            ],
          });
        }
        if (req.url.path == ApiConstants.devices && req.method == 'GET') {
          if (mode == 'ok_multi') {
            return _json({
              'limit': 3,
              'removalsLeft': 2,
              'devices': [
                {
                  'id': 'dev-1',
                  'deviceId': myDeviceId,
                  'platform': 'ANDROID',
                  'name': 'This phone',
                  'current': true,
                  'lastSeenAt': '2026-12-30T10:00:00Z',
                },
                {
                  'id': 'dev-2',
                  'deviceId': 'other-device',
                  'platform': 'IOS',
                  'name': 'Other phone',
                  'current': false,
                  'lastSeenAt': '2026-12-30T10:01:00Z',
                },
              ],
            });
          }
          if (mode == 'limit_one_newer') {
            return _json({
              'limit': 1,
              'removalsLeft': 1,
              'devices': [
                {
                  'id': 'dev-1',
                  'deviceId': myDeviceId,
                  'platform': 'ANDROID',
                  'name': 'This phone',
                  'current': false,
                  'lastSeenAt': '2026-12-30T10:00:00Z',
                },
                {
                  'id': 'dev-2',
                  'deviceId': 'other-device',
                  'platform': 'IOS',
                  'name': 'Newer phone',
                  'current': true,
                  'lastSeenAt': '2026-12-30T10:05:00Z',
                },
              ],
            });
          }
          if (mode == 'missing') {
            return _json({
              'limit': 1,
              'removalsLeft': 1,
              'devices': [
                {
                  'id': 'dev-2',
                  'deviceId': 'other-device',
                  'platform': 'IOS',
                  'name': 'Other phone',
                  'current': true,
                },
              ],
            });
          }
        }
        return _json({});
      }),
    );

    expect(
      await auth.loginWithEmail(
        email: 'user@hazirol.az',
        password: 'Password123',
      ),
      isNull,
    );

    // Server limit > 1 and current device is still active -> stays logged in.
    await auth.verifyActiveSession(force: true);
    expect(auth.isAuthenticated, isTrue);

    // Server switched current to another device -> forced logout.
    mode = 'limit_one_newer';
    await auth.verifyActiveSession(force: true);
    await Future<void>.delayed(Duration.zero);
    expect(auth.isAuthenticated, isFalse);
    expect(auth.takeSessionMessage(), ApiAuthRepository.sessionReplacedMessage);
    expect(auth.takeSessionAlertFlag(), isTrue);

    // Log back in and test missing device row.
    mode = 'ok_multi';
    expect(
      await auth.loginWithEmail(
        email: 'user@hazirol.az',
        password: 'Password123',
      ),
      isNull,
    );
    mode = 'missing';
    await auth.verifyActiveSession(force: true);
    await Future<void>.delayed(Duration.zero);
    expect(auth.isAuthenticated, isFalse);
    expect(auth.takeSessionMessage(), ApiAuthRepository.sessionReplacedMessage);
    auth.dispose();
  });

  testWidgets('ActiveDevicesScreen lists devices and removes another session',
      (tester) async {
    var removedId = '';
    final store = MemoryKeyValueStore();
    final auth = ApiAuthRepository(
      store: store,
      httpClient: MockClient((req) async {
        if (req.url.path == ApiConstants.login) {
          return _json({
            'accessToken': _jwt(),
            'refreshToken': 'rt-1',
            'status': 'ACTIVE',
            'isVerified': true,
          });
        }
        if (req.url.path == ApiConstants.myTracks) {
          return _json([
            {'trackId': '22222222-2222-2222-2222-222222222222', 'active': true},
          ]);
        }
        if (req.url.path == ApiConstants.devices && req.method == 'GET') {
          return _json({
            'limit': 2,
            'removalsLeft': 1,
            'devices': [
              {
                'id': 'dev-self',
                'deviceId': req.headers['X-Device-Id'],
                'platform': 'IOS',
                'name': 'iPhone 15',
                'current': true,
              },
              {
                'id': 'dev-other',
                'deviceId': 'other-uuid',
                'platform': 'ANDROID',
                'name': 'Galaxy S24',
                'current': false,
              },
            ],
          });
        }
        if (req.url.path == ApiConstants.myDevice('dev-other') &&
            req.method == 'DELETE') {
          removedId = 'dev-other';
          return _json({
            'limit': 2,
            'removalsLeft': 0,
            'devices': [
              {
                'id': 'dev-self',
                'deviceId': req.headers['X-Device-Id'],
                'platform': 'IOS',
                'name': 'iPhone 15',
                'current': true,
              },
            ],
          });
        }
        return _json({});
      }),
    );
    await auth.loginWithEmail(
      email: 'user@hazirol.az',
      password: 'Password123',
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

    await tester.pumpWidget(
      AppScope(
        dependencies: AppDependencies(
          rewards: rewards,
          authRepository: auth,
          catalogRepository: catalog,
          quizRepository: ApiQuizRepository(client: auth.client),
          progressRepository: progress,
          themeController: ThemeController(store: store),
        ),
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const ActiveDevicesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('iPhone 15'), findsOneWidget);
    expect(find.text('Galaxy S24'), findsOneWidget);
    expect(find.textContaining('1 başqa aktiv cihaz'), findsOneWidget);

    await tester.tap(find.text('Çıxar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Çıxar').last);
    await tester.pumpAndSettle();

    expect(removedId, 'dev-other');
    expect(find.text('Galaxy S24'), findsNothing);
    rewards.dispose();
    catalog.dispose();
    progress.dispose();
    auth.dispose();
  });

  testWidgets('HazirolApp shows modal alert when session is replaced on resume',
      (tester) async {
    var replaced = false;
    final store = MemoryKeyValueStore();
    final auth = ApiAuthRepository(
      store: store,
      httpClient: MockClient((req) async {
        if (req.url.path == ApiConstants.login) {
          return _json({
            'accessToken': _jwt(),
            'refreshToken': 'rt-1',
            'status': 'ACTIVE',
            'isVerified': true,
          });
        }
        if (req.url.path == ApiConstants.myTracks) {
          return _json([
            {'trackId': '22222222-2222-2222-2222-222222222222', 'active': true},
          ]);
        }
        if (req.url.path == ApiConstants.devices && replaced) {
          return _json(
            {
              'status': 401,
              'code': 'SESSION_REPLACED',
              'message': 'Replaced',
            },
            status: 401,
          );
        }
        if (req.url.path == ApiConstants.rewardsState) {
          return _json({'balance': 0, 'dayOrdinal': 20450, 'streak': 1});
        }
        if (req.url.path == ApiConstants.subjects ||
            req.url.path == ApiConstants.catalogTracks) {
          return _json([]);
        }
        return _json({});
      }),
    );
    await auth.loginWithEmail(
      email: 'user@hazirol.az',
      password: 'Password123',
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

    await tester.pumpWidget(
      HazirolApp(
        dependencies: AppDependencies(
          rewards: rewards,
          authRepository: auth,
          catalogRepository: catalog,
          quizRepository: ApiQuizRepository(client: auth.client),
          progressRepository: progress,
          themeController: ThemeController(store: store),
        ),
      ),
    );
    await tester.pumpAndSettle();

    replaced = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(auth.isAuthenticated, isFalse);
    expect(find.text('Sessiya bağlandı'), findsOneWidget);
    expect(
      find.text(ApiAuthRepository.sessionReplacedMessage),
      findsOneWidget,
    );

    await tester.tap(find.text('Başa düşdüm'));
    await tester.pumpAndSettle();
    rewards.dispose();
    catalog.dispose();
    progress.dispose();
    auth.dispose();
  });
}
