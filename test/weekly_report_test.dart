import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hazirol_mobile/core/network/push_notifications.dart';
import 'package:hazirol_mobile/features/quiz/weekly_record.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';

import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/data/models/daily_records.dart';
import 'package:hazirol_mobile/features/profile/weekly_report.dart';

class _Progress extends LocalProgressRepository {
  _Progress({required super.store, required super.auth});
  @override
  final dailyRecords = DailyRecords();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Weekly celebration skips ties and groups simultaneous first crossings',
      () async {
    final store = MemoryKeyValueStore();
    final progress =
        _Progress(store: store, auth: MockAuthRepository(store: store));
    final day =
        BakuClock.now().millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
    progress.dailyRecords.add(day - 7, correct: 10, stars: 2);
    final baseline = WeeklyBaseline.capture(progress)!;
    progress.dailyRecords.add(day, correct: 10, stars: 2);
    expect(baseline.highlight(progress), isNull);
    progress.dailyRecords.add(day, correct: 1, stars: 1);
    final item = baseline.highlight(progress)!;
    expect(item.title, '2 yeni həftəlik rekord!');
    expect(item.recordSuffix, isEmpty);
    expect(item.to, 11);
    final later = WeeklyBaseline.capture(progress)!;
    progress.dailyRecords.add(day, correct: 1, stars: 1);
    expect(later.highlight(progress), isNull);
  });

  test('Android retires both weekly alarms and handles a cold launch',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    const native = MethodChannel('hazirol/notifications');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(native, (call) async => null);
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'initialize' ||
          call.method == 'areNotificationsEnabled') {
        return true;
      }
      if (call.method == 'getNotificationAppLaunchDetails') {
        return {
          'notificationLaunchedApp': true,
          'notificationResponse': {
            'notificationResponseType': 0,
            'payload': 'weekly_report'
          }
        };
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      messenger.setMockMethodCallHandler(native, null);
      PushNotificationCoordinator.active = null;
      PushNotificationCoordinator.weeklyRequested.value = false;
      debugDefaultTargetPlatformOverride = null;
    });
    final store = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    final progress = _Progress(store: store, auth: auth);
    final push = PushNotificationCoordinator(auth,
        store: store, isAndroidOverride: true, isIOSOverride: false);
    await push.init();
    expect(PushNotificationCoordinator.weeklyRequested.value, isTrue);
    final id = auth.currentUser!.id;
    await push.setWeekly(id, true);
    final scheduled = calls.where((c) =>
        c.method == 'zonedSchedule' &&
        c.arguments['payload'] == 'weekly_report');
    expect(scheduled, isEmpty);
    progress.dailyRecords.add(
        BakuClock.now().millisecondsSinceEpoch ~/ Duration.millisecondsPerDay,
        correct: 3);
    await push.setWeekly(id, true);
    await push.setWeekly(id, true);
    expect(scheduled, isEmpty);
    expect(
        calls.where((c) => c.method == 'cancel').map((c) => c.arguments['id']),
        containsAll([20003, 20004]));
    await push.setWeekly(id, false);
    await push.handleForegroundMessage(const RemoteMessage(data: {
      'campaign': 'WEEKLY_SUMMARY',
      'title': 'İzi',
      'body': 'Hesabat'
    }));
    expect(calls.singleWhere((c) => c.method == 'show').arguments['payload'],
        'weekly_report');
  });

  test('Only consecutive weeks and their daily counts survive storage', () {
    final records = DailyRecords()
      ..add(4, correct: 2, wrong: 3)
      ..add(4, correct: 1)
      ..add(10, wrong: 1)
      ..add(11, correct: 7);
    final restored = DailyRecords.fromJson(records.toJson());
    expect(restored.weekly.forWeek(10)!.answers, [6, 0, 0, 0, 0, 0, 1]);
    expect(restored.weekly.current(WeeklyMetric.correct, 11), 7);
    restored.add(25, correct: 1);
    expect(restored.weekly.forWeek(11), isNull);
  });
  testWidgets('Banner opens last week and stays dismissed after returning',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    final store = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    final progress = _Progress(store: store, auth: auth);
    final catalog = MockCatalogRepository(progressRepository: progress);
    final deps = AppDependencies(
      rewards:
          LocalRewardRepository(store: store, auth: auth, catalog: catalog),
      authRepository: auth,
      catalogRepository: catalog,
      quizRepository: MockQuizRepository(),
      progressRepository: progress,
      themeController: ThemeController(store: store),
      highlightStore: store,
    );

    final day =
        BakuClock.now().millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
    progress.dailyRecords
      ..add(day - 7, correct: 17)
      ..add(day, correct: 22);
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
            theme: AppTheme.dark(),
            home: Scaffold(
                body: ListView(
                    children: const [WeeklyBanner(), WeeklySummaryCard()])))));
    await tester.tap(find.text('Həftəlik hesabatın hazırdır!'));
    await tester.pumpAndSettle();
    expect(find.text('Keçən həftənin nəticələri'), findsOneWidget);
    expect(find.text('17'), findsWidgets);
    await tester.tap(find.byTooltip('Bu həftə'));
    await tester.pumpAndSettle();
    expect(find.text('22'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Həftəlik hesabatın hazırdır!'), findsNothing);
    expect(find.text('Həftəlik hesabata bax'), findsOneWidget);
  });
}
