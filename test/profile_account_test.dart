import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/profile/settings/profile_settings.dart';
import 'package:hazirol_mobile/features/profile/settings/subscription_notice.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'settings_flow_test.dart' show settingsDeps, tapItem;

class _FailingDeleteStore extends MemoryKeyValueStore {
  bool failTokenRemoval = false;

  @override
  Future<void> remove(String key) async {
    if (failTokenRemoval && key == 'api_access_token') {
      throw StateError('Keychain unavailable');
    }
    await super.remove(key);
  }
}

void main() {
  late _FailingDeleteStore store;
  late ApiAuthRepository api;
  late String id;
  late Future<http.Response> Function(http.Request request) answer;
  setUp(() async {
    final deps = await settingsDeps();
    final user = deps.authRepository.currentUser!;
    id = user.id;
    store = _FailingDeleteStore();
    await store.write('api_user_profile', user.toJson());
    await store.write('api_access_token', 'test');
    await store.write('api_refresh_token', 'test');
    api = ApiAuthRepository(
        store: store,
        syncPostLoginWithServer: false,
        httpClient: MockClient((request) async {
          if (request.url.path.endsWith('/refresh') ||
              request.url.path.endsWith('/refresh-token')) {
            return http.Response(
                '{"accessToken":"test","refreshToken":"test"}', 200);
          }
          return answer(request);
        }));
    await api.waitUntilBootstrapped();
    addTearDown(api.dispose);
  });

  test('Confirmed deletion still signs out if one local key cannot be removed',
      () async {
    final pending = ApiAuthRepository.pendingReferralKey(id);
    await store.write(pending, 'DEMO');
    store.failTokenRemoval = true;
    answer = (request) async => http.Response(
        '{"deleted":true,"hasActiveSubscription":true}', 200);
    var signedOut = false;
    api.addListener(() => signedOut = !api.isAuthenticated);
    expect((await api.deleteAccount()).deleted, isTrue);
    expect(signedOut, isTrue);
    expect(store.read<String>('api_refresh_token'), isNull);
    expect(store.read<Map>('api_user_profile'), isNull);
    expect(store.read<String>(pending), isNull);
    final message = api.takeSessionMessage();
    expect(message, contains('Hesab silindi'));
    expect(message, contains('bəzi məlumatları silmək alınmadı'));
    expect(api.takeSubscriptionNotice(), isNotNull);
  });

  test('Only boolean true confirms deletion and clears scoped profile data',
      () async {
    for (final key in [
      'profile.avatar.$id',
      'study_preferences_$id',
      'social.visibility.$id',
      'profile.avatar.other'
    ]) {
      await store.write(key, true);
    }
    answer = (request) async => http.Response('{"deleted":"true"}', 200);
    expect((await api.deleteAccount()).deleted, isFalse);
    expect(store.read<bool>('profile.avatar.$id'), isTrue);
    answer = (request) async {
      expect(request.headers['Authorization'], 'Bearer test');
      expect(jsonDecode(request.body)['confirm'], isTrue);
      return http.Response(
          '{"deleted":true,"hasActiveSubscription":true,"manageSubscriptionUrl":"https://play.google.com/store/account/subscriptions"}',
          200);
    };
    expect((await api.deleteAccount()).deleted, isTrue);
    expect(api.isAuthenticated, isFalse);
    expect(api.takeSessionMessage(), contains('abunəliyin'));
    expect(api.takeSubscriptionNotice()?.url, contains('play.google.com'));
    expect(api.takeSubscriptionNotice(), isNull);
    expect(store.read<bool>('profile.avatar.$id'), isNull);
    expect(store.read<bool>('study_preferences_$id'), isNull);
    expect(store.read<bool>('social.visibility.$id'), isNull);
    expect(store.read<bool>('profile.avatar.other'), isTrue);
  });

  test(
      'Late delete cannot clear a different session or replay with new credentials',
      () async {
    final sent = Completer<void>();
    final response = Completer<http.Response>();
    answer = (request) async {
      if (request.method == 'DELETE' &&
          request.url.path.endsWith('/users/me')) {
        sent.complete();
        return response.future;
      }
      if (request.url.path.endsWith('/login')) {
        return http.Response(
            '{"accessToken":"new","refreshToken":"new-refresh"}', 200);
      }
      return http.Response('{}', 200);
    };
    final deletion = api.deleteAccount();
    await sent.future;
    await api.logout();
    await api.loginWithEmail(
        email: 'new@example.org', password: 'new-pass-123');
    response.complete(http.Response('{"deleted":true}', 200));
    await expectLater(deletion, throwsA(isA<ApiException>()));
    expect(api.isAuthenticated, isTrue);
    expect(store.read<String>('api_access_token'), 'new');
  });

  test('Set and change use the authenticated password DTOs', () async {
    final calls = <http.Request>[];
    answer = (request) async {
      calls.add(request);
      return http.Response('', 200);
    };
    expect(api.hasLocalPassword, isFalse);
    await api.savePassword(
        newPassword: 'new-pass-1', confirmPassword: 'new-pass-1');
    expect(api.hasLocalPassword, isTrue);
    await api.savePassword(
        currentPassword: 'new-pass-1',
        newPassword: 'new-pass-2',
        confirmPassword: 'new-pass-2');
    expect(calls.first.url.path, '/api/v1/auth/set-password');
    expect(jsonDecode(calls.first.body),
        {'newPassword': 'new-pass-1', 'confirmPassword': 'new-pass-1'});
    expect(calls.last.url.path, '/api/v1/auth/change-password');
    expect(jsonDecode(calls.last.body)['currentPassword'], 'new-pass-1');
    expect(calls.every((r) => r.headers['Authorization'] == 'Bearer test'),
        isTrue);
  });

  test('Only trusted subscription destinations can replace platform defaults',
      () {
    expect(
        subscriptionUri('https://apps.apple.com.fake/account/subscriptions',
                TargetPlatform.android)
            .host,
        'play.google.com');
    expect(
        subscriptionUri('https://play.google.com/other', TargetPlatform.iOS)
            .host,
        'apps.apple.com');
    expect(
        subscriptionUri(
                'https://play.google.com/store/account/subscriptions?sku=x',
                TargetPlatform.iOS)
            .queryParameters['sku'],
        'x');
  });

  testWidgets('Name and surname match API bounds and export can be cancelled',
      (tester) async {
    final deps = await settingsDeps();
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
            theme: AppTheme.dark(),
            home: ProfileSettings(user: deps.authRepository.currentUser!))));
    await tester.enterText(find.byType(TextFormField).first, 'A');
    await tester.enterText(find.byType(TextFormField).at(1), '');
    final form = tester.state<FormState>(find.byType(Form));
    expect(form.validate(), isTrue);
    await tester.enterText(find.byType(TextFormField).first, 'a' * 61);
    expect(form.validate(), isFalse);
    await tester.pumpAndSettle();
    await tapItem(tester, find.text('Profil xülasəsini ixrac et'));
    expect(find.textContaining('JSON faylına'), findsOneWidget);
    await tapItem(tester, find.text('Ləğv et'));
    expect(find.byType(ProfileSettings), findsOneWidget);
  });
}
