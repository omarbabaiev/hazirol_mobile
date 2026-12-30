// Profile regression scenarios. All requests use a local test double.
import 'dart:convert';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/data/api/api_progress_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/models/study_preferences.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/achievements/achievement_definitions.dart';
import 'package:hazirol_mobile/features/achievements/achievement_store.dart';
import 'package:hazirol_mobile/features/achievements/widgets/achievement_detail_sheet.dart';
import 'package:hazirol_mobile/features/profile/profile_screen.dart';
import 'package:hazirol_mobile/features/profile/settings/profile_settings.dart';
import 'package:hazirol_mobile/features/profile/weekly_report.dart';
import 'settings_flow_test.dart' show settingsDeps;

void main() {
  test(
      'History beyond 1000 attempts deduplicates IDs, skips unknown quizzes and retains the last snapshot on repeated pages',
      () async {
    final deps = await settingsDeps();
    var repeated = false;
    final client = ApiClient(
        tokenProvider: () => 'test',
        httpClient: MockClient((r) async {
          if (r.url.path != ApiConstants.attemptsHistory) {
            return http.Response('{}', 200);
          }
          final page = repeated ? 0 : int.parse(r.url.queryParameters['page']!);
          final rows = page == 10
              ? [
                  {'attemptId': 'last', 'quizId': 'q0'},
                  {'attemptId': 'unknown'},
                  {'attemptId': 'last', 'quizId': 'q0'},
                ]
              : List.generate(
                  100,
                  (i) => {
                        'attemptId': 'a${page * 100 + i}',
                        'quizId': 'q${page * 100 + i}'
                      });
          return http.Response(jsonEncode(rows), 200);
        }));
    final progress =
        ApiProgressRepository(client: client, auth: deps.authRepository);
    addTearDown(progress.dispose);
    await progress.syncRemote();
    expect(progress.attemptCount, 1001);
    expect(progress.getCompletedQuizzesCount(), 1000);
    expect(progress.getQuizProgress('q0')?.attemptsCount, 2);
    repeated = true;
    await progress.syncRemote();
    expect(progress.lastSyncFailed, isTrue);
    expect(progress.attemptCount, 1001);
    const result = QuizAttemptResult(
        quizId: 'q0',
        topicId: '',
        subjectId: '',
        quizTitle: 'Test',
        answers: [],
        elapsed: Duration.zero,
        attemptId: 'one-new-attempt',
        serverScorePercent: 75);
    await progress.saveQuizResult(result);
    await progress.saveQuizResult(result);
    expect(progress.attemptCount, 1002);
    expect(progress.getQuizProgress('q0')?.attemptsCount, 3);
  });

  testWidgets('Empty week and test statistics both offer practice', (t) async {
    final deps = await settingsDeps();
    await t.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
            theme: AppTheme.dark(),
            home: Builder(
                builder: (context) => Scaffold(
                      body: Column(
                        children: [
                          TextButton(
                              onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const ProfileScreen())),
                              child: const Text('Subjects')),
                          const WeeklySummaryCard(),
                        ],
                      ),
                    )))));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Həftəlik hesabata bax'));
    await t.pumpAndSettle();
    await t.tap(find.text('Həftəlik hesabata bax'));
    await t.pumpAndSettle();
    final weekStart = find.text('Məşqə başla');
    await t.ensureVisible(weekStart);
    await t.pumpAndSettle();
    await t.tap(weekStart);
    await t.pumpAndSettle();
    expect(find.text('Subjects'), findsOneWidget);

    await t.tap(find.text('Subjects'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('0 test'));
    await t.pumpAndSettle();
    await t.tap(find.text('0 test'));
    await t.pumpAndSettle();
    final start = find.text('Məşqə başla');
    await t.ensureVisible(start);
    await t.pumpAndSettle();
    await t.tap(start);
    await t.pumpAndSettle();
    expect(find.text('Subjects'), findsOneWidget);
  });
  test('An incomplete delete acknowledgement must not count as deletion',
      () async {
    final deps = await settingsDeps();
    final store = MemoryKeyValueStore();
    await store.write(
        'api_user_profile', deps.authRepository.currentUser!.toJson());
    await store.write('api_access_token', 'test');
    await store.write('api_refresh_token', 'test');
    final api = ApiAuthRepository(
        store: store,
        syncPostLoginWithServer: false,
        httpClient: MockClient((request) async {
          if (request.method == 'DELETE') {
            expect(request.url.path, '/api/v1/users/me');
            return http.Response('{}', 200);
          }
          return http.Response(
              jsonEncode({'accessToken': 'test', 'refreshToken': 'test'}), 200);
        }));
    await api.waitUntilBootstrapped();
    expect(api.currentUser, isNotNull);
    final result = await api.deleteAccount();
    expect(result.deleted, isFalse);
    expect(api.currentUser, isNotNull);
  });
  test('An offline change cannot overwrite a later successful change',
      () async {
    final deps = await settingsDeps();
    final sent = <bool>[];
    final prefs = StudyPreferences(MemoryKeyValueStore(), deps.authRepository,
        saveRemote: (patch) async {
      sent.add(patch['streak'] as bool);
      if (sent.length == 1) throw Exception('offline');
    });
    await prefs.setEnabled(StudyOption.streak, false);
    await Future<void>.delayed(Duration.zero);
    await prefs.setEnabled(StudyOption.streak, true);
    await Future<void>.delayed(Duration.zero);
    await prefs.flushPending();
    expect(sent, [false, true]);
  });
  testWidgets('Profile accepts only documented username characters', (t) async {
    final deps = await settingsDeps();
    await t.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
            theme: AppTheme.dark(),
            home: ProfileSettings(user: deps.authRepository.currentUser!))));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField).last, 'abc!123');
    final form = t.state<FormState>(find.byType(Form));
    expect(form.validate(), isFalse);
  });
  testWidgets('Start practice returns from the pushed profile to subjects',
      (t) async {
    final deps = await settingsDeps();
    await t.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
            theme: AppTheme.dark(),
            home: AppShellScope(
                selectedIndex: 0,
                selectTab: (_) {},
                child: Builder(
                    builder: (context) => TextButton(
                        onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ProfileScreen())),
                        child: const Text('Subjects')))))));
    await t.tap(find.text('Subjects'));
    await t.pumpAndSettle();
    final context = t.element(find.byType(ProfileScreen));
    showAchievementDetail(context,
        AchievementProgress(spec: AchievementCatalog.all.first, value: 0));
    await t.pumpAndSettle();
    await t.tap(find.text('Məşqə başla'));
    await t.pumpAndSettle();
    expect(find.text('Subjects'), findsOneWidget);
  });
  testWidgets('Profile on narrow screen with 2x text', (t) async {
    final deps = await settingsDeps();
    await t.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => t.binding.setSurfaceSize(null));
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(AppScope(
        dependencies: deps,
        child:
            MaterialApp(theme: AppTheme.dark(), home: const ProfileScreen())));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
