import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/push_notifications.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/models/study_preferences.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/profile/settings/notification_settings.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'settings_flow_test.dart' show settingsDeps, tapItem;

void main() {
  test(
      'Pre-upgrade queues replay the persisted choice rather than stale failures',
      () async {
    final deps = await settingsDeps();
    final user = deps.authRepository.currentUser!;
    await deps.profileStore.write(StudyPreferences.key(user.id), {
      'streak': true,
      'dirty': {'streak': false}
    });
    final sent = <Map<String, dynamic>>[];
    final prefs = StudyPreferences(deps.profileStore, deps.authRepository,
        saveRemote: (patch) async => sent.add(patch));
    await prefs.flushPending();
    expect(sent.single, {'streak': true});
  });

  test('In-flight acknowledgement cannot clear newer local changes', () async {
    final deps = await settingsDeps();
    final first = Completer<void>();
    final started = Completer<void>();
    final sent = <Map<String, dynamic>>[];
    final prefs = StudyPreferences(deps.profileStore, deps.authRepository,
        saveRemote: (patch) async {
      sent.add(patch);
      if (sent.length == 1) {
        started.complete();
        await first.future;
      }
    });
    await prefs.setEnabled(StudyOption.streak, false);
    await started.future;
    await prefs.setEnabled(StudyOption.streak, true);
    await prefs.setReminderTime('07:05');
    first.complete();
    await prefs.flushPending();
    expect(sent.last, {'streak': true, 'reminderTime': '07:05'});
    expect(sent.length, 2);
  });

  test('A delayed remote read cannot overwrite an edited reminder time',
      () async {
    final deps = await settingsDeps();
    final read = Completer<Map<String, dynamic>>();
    final started = Completer<void>();
    final prefs = StudyPreferences(deps.profileStore, deps.authRepository,
        fetchRemote: () {
      started.complete();
      return read.future;
    });
    final fetching = prefs.syncFromRemote();
    await started.future;
    await prefs.setReminderTime('07:05');
    read.complete({'reminderTime': '14:30'});
    await fetching;
    final push = PushNotificationCoordinator(deps.authRepository,
        store: deps.profileStore);
    expect(push.reminderTime, (hour: 7, minute: 5));
    await deps.authRepository.signInWithApple();
    expect(push.reminderTime, (hour: 20, minute: 0));
  });

  test('Server reminder time is validated before changing the alarm', () async {
    final deps = await settingsDeps();
    var time = '09:39';
    final prefs = StudyPreferences(deps.profileStore, deps.authRepository,
        fetchRemote: () async => {'reminderTime': time});
    final push = PushNotificationCoordinator(deps.authRepository,
        store: deps.profileStore);
    await prefs.syncFromRemote();
    expect(push.reminderTime, (hour: 9, minute: 39));
    time = '24:99';
    await prefs.syncFromRemote();
    expect(push.reminderTime, (hour: 9, minute: 39));
  });

  testWidgets(
      'All notifications includes offers; offers can be changed separately',
      (tester) async {
    final deps = await settingsDeps();
    final id = deps.authRepository.currentUser!.id;
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const NotificationSettings(),
        )));
    final key = ApiAuthRepository.offersPushKey(id);
    await tapItem(tester, find.text('Bütün bildirişlər'));
    expect(deps.profileStore.read<bool>(key), false);
    await tapItem(tester, find.text('Bütün bildirişlər'));
    expect(deps.profileStore.read<bool>(key), true);
    await tapItem(tester, find.text('Təkliflər'));
    expect(deps.profileStore.read<bool>(key), false);
    expect(deps.authRepository.currentUser!.remindersEnabled, true);
    expect(
        deps.profileStore.read<bool>(ApiAuthRepository.studyPushKey(id)), true);
  });

  test('Push updates require server confirmation for every selected category',
      () async {
    final user = (await settingsDeps()).authRepository.currentUser!;
    final store = MemoryKeyValueStore();
    await store.write('api_user_profile', user.toJson());
    await store.write('api_access_token', 'token');
    await store.write('api_refresh_token', 'test');
    final sent = <Map<String, dynamic>>[];
    final api = ApiAuthRepository(
        store: store,
        httpClient: MockClient((req) async {
          if (req.method == 'PUT' &&
              req.url.path == ApiConstants.notificationPreferences) {
            final patch = jsonDecode(req.body) as Map<String, dynamic>;
            sent.add(patch);
            return http.Response(
                jsonEncode(sent.length == 1 ? patch : {}), 200);
          }
          if (req.url.path.endsWith('/auth/refresh')) {
            return http.Response(
                '{"accessToken":"token2","refreshToken":"test"}', 200);
          }
          return http.Response('{}', 200);
        }));
    await api.waitUntilBootstrapped();
    await api.updatePushSettings(study: true, offers: true, streak: true);
    expect(sent.first, {'study': true, 'offers': true, 'streak': true});
    await expectLater(api.updatePushSettings(offers: false), throwsStateError);
    expect(store.read<bool>(ApiAuthRepository.offersPushKey(user.id)), true);
  });
}
