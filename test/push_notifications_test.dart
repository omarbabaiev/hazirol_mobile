import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_notification_preview.dart';
import 'package:hazirol_mobile/core/network/push_notifications.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/profile/more_screens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const nativeChannel = MethodChannel('hazirol/notifications');
  const flnChannel = MethodChannel('dexterous.com/flutter/local_notifications');

  test('Android coordinator schedules, cancels, and shows Duo-İzi notifications',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    final calls = <MethodCall>[];
    final flnCalls = <MethodCall>[];

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async {
      calls.add(call);
      return null;
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(flnChannel, (call) async {
      flnCalls.add(call);
      return null;
    });
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(nativeChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(flnChannel, null);
    });

    final auth = ApiAuthRepository(
      store: MemoryKeyValueStore(),
      syncPostLoginWithServer: false,
    );
    final coordinator = PushNotificationCoordinator(
      auth,
      isAndroidOverride: true,
      isIOSOverride: false,
    );

    await coordinator.syncReminderSchedule(true, skipPermissionCheck: true);
    expect(flnCalls.any((c) => c.method == 'cancel'), isTrue);
    final scheduled = calls.singleWhere((c) => c.method == 'scheduleDailyReminder');
    final scheduledArgs = Map<String, dynamic>.from(scheduled.arguments as Map);
    expect(scheduledArgs['title'], 'İzi ilə məşq vaxtıdır');
    expect(
      scheduledArgs['body'],
      'Bir az vaxtın var? Gəl, bir sualdan başlayaq.',
    );
    expect(scheduledArgs['hour'], 20);
    expect(scheduledArgs['minute'], 0);
    expect(scheduledArgs['timezone'], 'Asia/Baku');

    await coordinator.syncReminderSchedule(
      true,
      hour: 9,
      minute: 30,
      skipPermissionCheck: true,
    );
    final rescheduled = calls
        .where((c) => c.method == 'scheduleDailyReminder')
        .last;
    final rescheduledArgs =
        Map<String, dynamic>.from(rescheduled.arguments as Map);
    expect(rescheduledArgs['hour'], 9);
    expect(rescheduledArgs['minute'], 30);

    await coordinator.presentStyledNotification(
      id: 42,
      title: 'Yeni sual',
      body: 'Gəl, davam edək.',
      payload: 'quiz',
      isReminder: false,
    );
    final shown = calls.singleWhere((c) => c.method == 'showPushNotification');
    final shownArgs = Map<String, dynamic>.from(shown.arguments as Map);
    expect(shownArgs['id'], 42);
    expect(shownArgs['title'], 'Yeni sual');
    expect(shownArgs['body'], 'Gəl, davam edək.');
    expect(shownArgs['isReminder'], isFalse);

    await coordinator.syncReminderSchedule(false, skipPermissionCheck: true);
    expect(calls.any((c) => c.method == 'cancelDailyReminder'), isTrue);
  });

  test('iOS coordinator stages banner attachment and attaches Duo-İzi details',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    IOSFlutterLocalNotificationsPlugin.registerWith();
    final flnCalls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async {
      if (call.method == 'stageNotificationBanner') {
        return '/tmp/izi_banner_test.png';
      }
      return null;
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(flnChannel, (call) async {
      flnCalls.add(call);
      return null;
    });
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(nativeChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(flnChannel, null);
    });

    final auth = ApiAuthRepository(
      store: MemoryKeyValueStore(),
      syncPostLoginWithServer: false,
    );
    final coordinator = PushNotificationCoordinator(
      auth,
      isAndroidOverride: false,
      isIOSOverride: true,
    );

    await coordinator.presentStyledNotification(
      id: 20001,
      title: 'İzi ilə məşq vaxtıdır',
      body: 'Bir az vaxtın var? Gəl, bir sualdan başlayaq.',
      payload: 'daily_study',
      isReminder: true,
    );

    final showCall = flnCalls.singleWhere((c) => c.method == 'show');
    final args = Map<String, dynamic>.from(showCall.arguments as Map);
    expect(args['title'], 'İzi ilə məşq vaxtıdır');
    expect(args['body'], 'Bir az vaxtın var? Gəl, bir sualdan başlayaq.');
    final specifics = Map<String, dynamic>.from(
        args['platformSpecifics'] as Map);
    expect(specifics['sound'], 'izi_notif.caf');
    expect(specifics['subtitle'], 'HazırOl • Gündəlik məşq');
    expect(specifics['categoryIdentifier'], 'izi_reminder');
    final attachments = specifics['attachments'] as List;
    expect(attachments, hasLength(1));
    expect((attachments.first as Map)['filePath'], '/tmp/izi_banner_test.png');
  });

  for (final dark in [false, true]) {
    testWidgets(
        'Notifications preferences screen allows time changes without preview (dark=$dark)',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);

      final store = MemoryKeyValueStore();
      final auth = MockAuthRepository(store: store);
      await auth.signInWithGoogle();
      final progress = LocalProgressRepository(store: store, auth: auth);
      final catalog = MockCatalogRepository(progressRepository: progress);
      final deps = AppDependencies(
        rewards: LocalRewardRepository(
            store: store, auth: auth, catalog: catalog),
        authRepository: auth,
        catalogRepository: catalog,
        quizRepository: MockQuizRepository(),
        progressRepository: progress,
        themeController: ThemeController(store: store),
        highlightStore: store,
      );

      await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: dark ? AppTheme.dark() : AppTheme.dark(),
          home: const PreferencesScreen(notifications: true),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Gündəlik xatırlatmalar'), findsOneWidget);
      expect(find.byType(IziNotificationPreviewCard), findsNothing);
      expect(find.text('Test bildirişi göndər'), findsNothing);

      await tester.tap(find.text('Dəyiş'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('18:00'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('TƏSDİQLƏ'));
      await tester.pumpAndSettle();

      expect(
        PushNotificationCoordinator.readReminderTime(store, auth.currentUser!.id),
        (hour: 18, minute: 0),
      );
      expect(find.text('18:00'), findsWidgets);
    });
  }

  test('iOS skips duplicate foreground notification when OS already presents it',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    IOSFlutterLocalNotificationsPlugin.registerWith();
    final flnCalls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async => null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(flnChannel, (call) async {
      flnCalls.add(call);
      return null;
    });
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(nativeChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(flnChannel, null);
    });

    final auth = ApiAuthRepository(
      store: MemoryKeyValueStore(),
      syncPostLoginWithServer: false,
    );
    final coordinator = PushNotificationCoordinator(
      auth,
      isAndroidOverride: false,
      isIOSOverride: true,
    );

    await coordinator.handleForegroundMessage(
      const RemoteMessage(
        notification: RemoteNotification(title: 'Dəvət', body: '+50 almaz'),
      ),
    );
    expect(flnCalls.where((c) => c.method == 'show'), isEmpty);

    await coordinator.handleForegroundMessage(
      const RemoteMessage(
        data: {'title': 'Xəbərdarlıq', 'body': 'Data-only mesaj'},
      ),
    );
    expect(flnCalls.where((c) => c.method == 'show'), hasLength(1));
  });

  test('Android routes PRACTICE_REMINDER foreground pushes to reminder channel',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(nativeChannel, null);
    });

    final auth = ApiAuthRepository(
      store: MemoryKeyValueStore(),
      syncPostLoginWithServer: false,
    );
    final coordinator = PushNotificationCoordinator(
      auth,
      isAndroidOverride: true,
      isIOSOverride: false,
    );

    await coordinator.handleForegroundMessage(
      const RemoteMessage(
        notification: RemoteNotification(
          title: 'Məşq vaxtıdır',
          body: 'Gündəlik hədəfə çat!',
        ),
        data: {'kind': 'PRACTICE_REMINDER'},
      ),
    );
    final shown = calls.singleWhere((c) => c.method == 'showPushNotification');
    final args = Map<String, dynamic>.from(shown.arguments as Map);
    expect(args['isReminder'], isTrue);
    expect(args['title'], 'Məşq vaxtıdır');
  });
}
