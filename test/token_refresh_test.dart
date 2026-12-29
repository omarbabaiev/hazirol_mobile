import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/app/hazirol_app.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/api/api_catalog_repository.dart';
import 'package:hazirol_mobile/data/api/api_progress_repository.dart';
import 'package:hazirol_mobile/data/api/api_quiz_repository.dart';
import 'package:hazirol_mobile/data/api/api_reward_repository.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

String _makeJwt({
  String sub = '11111111-1111-1111-1111-111111111111',
  String email = 'aysel@hazirol.az',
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
        'given_name': 'Aysel',
        'family_name': 'Məmmədova',
        'preferred_username': 'aysel_m',
        'exp': exp,
      }),
    ),
  );
  return '$header.$payload.sig';
}

http.Response _jsonRes(Object body, {int status = 200}) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );

class _FlakyRefreshStore extends MemoryKeyValueStore {
  bool failRefreshWrite = false;

  @override
  Future<void> write(String key, dynamic value) async {
    if (key == 'api_refresh_token' && failRefreshWrite) {
      throw StateError('Keychain temporarily locked');
    }
    return super.write(key, value);
  }
}

void main() {
  test(
      'proactively refreshes near-expiry token before authenticated call and sends X-Device-Id',
      () async {
    final nearExpiryJwt = _makeJwt(
      expEpochSeconds:
          DateTime.now().add(const Duration(seconds: 20)).millisecondsSinceEpoch ~/
              1000,
    );
    final freshJwt = _makeJwt(
      expEpochSeconds:
          DateTime.now().add(const Duration(minutes: 10)).millisecondsSinceEpoch ~/
              1000,
    );
    final calls = <String>[];
    String? seenLoginDeviceId;
    String? seenRefreshDeviceId;
    var subjectAuthHeaders = <String?>[];

    final client = MockClient((req) async {
      calls.add(req.url.path);
      if (req.url.path == ApiConstants.login) {
        seenLoginDeviceId = req.headers['X-Device-Id'];
        return _jsonRes({
          'accessToken': nearExpiryJwt,
          'refreshToken': 'rt-initial',
          'expiresIn': 20,
          'status': 'ACTIVE',
          'isVerified': true,
        });
      }
      if (req.url.path == ApiConstants.refresh) {
        seenRefreshDeviceId = req.headers['X-Device-Id'];
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body['refreshToken'], 'rt-initial');
        return _jsonRes({
          'accessToken': freshJwt,
          'refreshToken': 'rt-rotated',
          'expiresIn': 300,
          'tokenType': 'Bearer',
        });
      }
      if (req.url.path == ApiConstants.subjects) {
        subjectAuthHeaders.add(req.headers['Authorization']);
        return _jsonRes([]);
      }
      return _jsonRes({});
    });

    final store = MemoryKeyValueStore();
    final auth = ApiAuthRepository(
      store: store,
      httpClient: client,
      syncPostLoginWithServer: false,
    );

    expect(
      await auth.loginWithEmail(
        email: 'aysel@hazirol.az',
        password: 'Password123',
      ),
      isNull,
    );
    expect(seenLoginDeviceId, isNotEmpty);

    await auth.client.getList(ApiConstants.subjects, auth: true);

    expect(calls, [
      ApiConstants.login,
      ApiConstants.refresh,
      ApiConstants.subjects,
    ]);
    expect(seenRefreshDeviceId, seenLoginDeviceId);
    expect(subjectAuthHeaders, ['Bearer $freshJwt']);
    expect(store.read<String>('api_access_token'), freshJwt);
    expect(store.read<String>('api_refresh_token'), 'rt-rotated');
    auth.dispose();
  });

  test(
      'startup requests await in-flight bootstrap refresh instead of firing expired token',
      () async {
    final expiredJwt = _makeJwt(
      expEpochSeconds: DateTime.now()
              .subtract(const Duration(minutes: 5))
              .millisecondsSinceEpoch ~/
          1000,
    );
    final freshJwt = _makeJwt();
    final refreshGate = Completer<void>();
    var refreshCount = 0;
    final sentAuthHeaders = <String?>[];

    final store = MemoryKeyValueStore();
    const user = UserProfile(
      id: '11111111-1111-1111-1111-111111111111',
      name: 'Aysel',
      surname: 'Məmmədova',
      username: 'aysel_m',
      email: 'aysel@hazirol.az',
      provider: AuthProviderType.email,
      activeTrackId: 'track-1',
      xpPoints: 10,
      streakDays: 1,
      longestStreak: 1,
    );
    await store.write('api_user_profile', user.toJson());
    await store.write('api_access_token', expiredJwt);
    await store.write('api_refresh_token', 'rt-boot-1');

    final client = MockClient((req) async {
      if (req.url.path == ApiConstants.refresh) {
        refreshCount++;
        await refreshGate.future;
        return _jsonRes({
          'accessToken': freshJwt,
          'refreshToken': 'rt-boot-2',
          'expiresIn': 300,
        });
      }
      if (req.url.path == ApiConstants.subjects) {
        sentAuthHeaders.add(req.headers['Authorization']);
        return _jsonRes([]);
      }
      return _jsonRes({});
    });

    final auth = ApiAuthRepository(
      store: store,
      httpClient: client,
      syncPostLoginWithServer: false,
    );

    final subjectsFuture = auth.client.getList(ApiConstants.subjects, auth: true);
    await Future<void>.delayed(Duration.zero);
    expect(sentAuthHeaders, isEmpty);

    refreshGate.complete();
    await Future.wait([subjectsFuture, auth.waitUntilBootstrapped()]);

    expect(refreshCount, 1);
    expect(sentAuthHeaders, ['Bearer $freshJwt']);
    expect(store.read<String>('api_refresh_token'), 'rt-boot-2');
    auth.dispose();
  });

  test(
      'ApiClient still calls tokenRefresher if a retry with a newer concurrent token also returns 401',
      () async {
    var currentToken = 'tok-1';
    var refreshCalls = 0;
    var expiredCallbacks = 0;
    final sentTokens = <String?>[];

    final apiClient = ApiClient(
      tokenProvider: () => currentToken,
      tokenRefresher: () async {
        refreshCalls++;
        currentToken = 'tok-3';
        return true;
      },
      onSessionExpired: () => expiredCallbacks++,
      httpClient: MockClient((req) async {
        final authHeader = req.headers['Authorization'];
        sentTokens.add(authHeader);
        if (authHeader == 'Bearer tok-1') {
          // Another concurrent request updated tokenProvider before this 401 arrived.
          currentToken = 'tok-2';
          return _jsonRes({'status': 401, 'message': 'Expired'}, status: 401);
        }
        if (authHeader == 'Bearer tok-2') {
          return _jsonRes({'status': 401, 'message': 'Expired'}, status: 401);
        }
        if (authHeader == 'Bearer tok-3') {
          return _jsonRes({'ok': true});
        }
        return _jsonRes({'status': 401}, status: 401);
      }),
    );

    final res = await apiClient.get('/api/v1/subjects', auth: true);
    expect(res, {'ok': true});
    expect(refreshCalls, 1);
    expect(expiredCallbacks, 0);
    expect(sentTokens, ['Bearer tok-1', 'Bearer tok-2', 'Bearer tok-3']);
  });

  test(
      'transient refresh error inside proactive buffer still allows unexpired token and preserves session',
      () async {
    final nearExpiryJwt = _makeJwt(
      expEpochSeconds:
          DateTime.now().add(const Duration(seconds: 25)).millisecondsSinceEpoch ~/
              1000,
    );
    var refreshAttempts = 0;

    final client = MockClient((req) async {
      if (req.url.path == ApiConstants.login) {
        return _jsonRes({
          'accessToken': nearExpiryJwt,
          'refreshToken': 'rt-1',
          'expiresIn': 25,
          'status': 'ACTIVE',
          'isVerified': true,
        });
      }
      if (req.url.path == ApiConstants.refresh) {
        refreshAttempts++;
        return _jsonRes({'status': 503, 'message': 'Temporary outage'},
            status: 503);
      }
      if (req.url.path == ApiConstants.subjects) {
        expect(req.headers['Authorization'], 'Bearer $nearExpiryJwt');
        return _jsonRes([]);
      }
      return _jsonRes({});
    });

    final auth = ApiAuthRepository(
      store: MemoryKeyValueStore(),
      httpClient: client,
      syncPostLoginWithServer: false,
    );
    await auth.loginWithEmail(
      email: 'aysel@hazirol.az',
      password: 'Password123',
    );

    final subjects = await auth.client.getList(ApiConstants.subjects, auth: true);
    expect(subjects, isEmpty);
    expect(refreshAttempts, 1);
    expect(auth.isAuthenticated, isTrue);
    expect(auth.takeSessionMessage(), isNull);
    auth.dispose();
  });

  test(
      'keychain write failure during refresh preserves rotated token in memory and flushes on next check',
      () async {
    final nearExpiryJwt = _makeJwt(
      expEpochSeconds:
          DateTime.now().add(const Duration(seconds: 15)).millisecondsSinceEpoch ~/
              1000,
    );
    final freshJwt = _makeJwt();
    final store = _FlakyRefreshStore();

    final client = MockClient((req) async {
      if (req.url.path == ApiConstants.login) {
        return _jsonRes({
          'accessToken': nearExpiryJwt,
          'refreshToken': 'rt-1',
          'expiresIn': 15,
          'status': 'ACTIVE',
          'isVerified': true,
        });
      }
      if (req.url.path == ApiConstants.refresh) {
        return _jsonRes({
          'accessToken': freshJwt,
          'refreshToken': 'rt-2-rotated',
          'expiresIn': 300,
        });
      }
      if (req.url.path == ApiConstants.subjects) {
        expect(req.headers['Authorization'], 'Bearer $freshJwt');
        return _jsonRes([]);
      }
      return _jsonRes({});
    });

    final auth = ApiAuthRepository(
      store: store,
      httpClient: client,
      syncPostLoginWithServer: false,
    );
    await auth.loginWithEmail(
      email: 'aysel@hazirol.az',
      password: 'Password123',
    );

    store.failRefreshWrite = true;
    await auth.client.getList(ApiConstants.subjects, auth: true);
    expect(auth.accessToken, freshJwt);
    expect(store.read<String>('api_refresh_token'), 'rt-1');

    store.failRefreshWrite = false;
    expect(await auth.ensureValidAccessToken(), isTrue);
    expect(store.read<String>('api_refresh_token'), 'rt-2-rotated');
    auth.dispose();
  });

  testWidgets(
      'HazirolApp proactively refreshes near-expiry token via foreground timer and disposes cleanly',
      (tester) async {
    var clock = DateTime.utc(2026, 12, 26, 12, 0, 0);
    final initialJwt = _makeJwt(
      expEpochSeconds:
          clock.add(const Duration(seconds: 46)).millisecondsSinceEpoch ~/ 1000,
    );
    final freshJwt = _makeJwt(
      expEpochSeconds:
          clock.add(const Duration(minutes: 5)).millisecondsSinceEpoch ~/ 1000,
    );
    var refreshCalls = 0;

    final store = MemoryKeyValueStore();
    final client = MockClient((req) async {
      if (req.url.path == ApiConstants.login) {
        return _jsonRes({
          'accessToken': initialJwt,
          'refreshToken': 'rt-1',
          // 46s TTL -> proactive refresh window (45s leeway) opens in 1s.
          'expiresIn': 46,
          'status': 'ACTIVE',
          'isVerified': true,
        });
      }
      if (req.url.path == ApiConstants.refresh) {
        refreshCalls++;
        return _jsonRes({
          'accessToken': freshJwt,
          'refreshToken': 'rt-2',
          'expiresIn': 300,
        });
      }
      if (req.url.path == ApiConstants.myTracks) {
        return _jsonRes([
          {'trackId': '22222222-2222-2222-2222-222222222222', 'active': true},
        ]);
      }
      if (req.url.path == ApiConstants.subjects) {
        return _jsonRes([]);
      }
      if (req.url.path == ApiConstants.catalogTracks) {
        return _jsonRes([]);
      }
      if (req.url.path == ApiConstants.rewardsState) {
        return _jsonRes({'balance': 10, 'dayOrdinal': 20446, 'streak': 1});
      }
      return _jsonRes({});
    });

    final auth = ApiAuthRepository(
      store: store,
      httpClient: client,
      now: () => clock,
      syncPostLoginWithServer: false,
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
    await tester.pump();
    expect(refreshCalls, 0);

    // Advance both our injectable clock and FakeAsync timers by 2s.
    clock = clock.add(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(refreshCalls, 1);
    expect(auth.accessToken, freshJwt);
    expect(store.read<String>('api_refresh_token'), 'rt-2');

    // Simulate backgrounding and resuming.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    rewards.dispose();
    catalog.dispose();
    progress.dispose();
    auth.dispose();
  });

  testWidgets('HazirolApp refreshes expiring token on app resume',
      (tester) async {
    var clock = DateTime.utc(2026, 12, 26, 12, 0, 0);
    final shortJwt = _makeJwt(
      expEpochSeconds:
          clock.add(const Duration(seconds: 60)).millisecondsSinceEpoch ~/ 1000,
    );
    final resumedJwt = _makeJwt(
      expEpochSeconds:
          clock.add(const Duration(minutes: 10)).millisecondsSinceEpoch ~/ 1000,
    );
    var refreshCalls = 0;

    final store = MemoryKeyValueStore();
    final client = MockClient((req) async {
      if (req.url.path == ApiConstants.login) {
        return _jsonRes({
          'accessToken': shortJwt,
          'refreshToken': 'rt-1',
          'expiresIn': 60,
          'status': 'ACTIVE',
          'isVerified': true,
        });
      }
      if (req.url.path == ApiConstants.refresh) {
        refreshCalls++;
        return _jsonRes({
          'accessToken': resumedJwt,
          'refreshToken': 'rt-resumed',
          'expiresIn': 300,
        });
      }
      if (req.url.path == ApiConstants.subjects) {
        return _jsonRes([]);
      }
      if (req.url.path == ApiConstants.catalogTracks) {
        return _jsonRes([]);
      }
      if (req.url.path == ApiConstants.rewardsState) {
        return _jsonRes({'balance': 10, 'dayOrdinal': 20446, 'streak': 1});
      }
      return _jsonRes({});
    });

    final auth = ApiAuthRepository(
      store: store,
      httpClient: client,
      now: () => clock,
      syncPostLoginWithServer: false,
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
    expect(refreshCalls, 0);

    // Background the app (cancels timer), let the access token expire, then resume.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    clock = clock.add(const Duration(minutes: 2));
    expect(refreshCalls, 0);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();

    expect(refreshCalls, 1);
    expect(auth.accessToken, resumedJwt);
    expect(store.read<String>('api_refresh_token'), 'rt-resumed');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    rewards.dispose();
    catalog.dispose();
    progress.dispose();
    auth.dispose();
  });
}
