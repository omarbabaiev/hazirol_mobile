import 'package:firebase_messaging/firebase_messaging.dart'
    hide NotificationSettings;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/network/notification_route.dart';
import 'package:hazirol_mobile/core/network/push_notifications.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/feed/activity_view.dart';
import 'package:hazirol_mobile/features/notifications/notification_inbox_tab.dart';
import 'package:hazirol_mobile/features/profile/settings/notification_settings.dart';
import 'package:hazirol_mobile/features/streak/friend_streak_nudge_store.dart';
import 'package:hazirol_mobile/features/streak/streak_screen.dart';

class _FakeSocial extends Fake implements ApiSocialRepository {
  @override
  Future<SocialActivityFeed> getActivity({int page = 0, int size = 50}) async {
    return SocialActivityFeed(
      unreadCount: 0,
      items: [
        const SocialActivityItem(
          id: 'n1',
          kind: 'FRIEND_STREAK_NUDGE',
          actor: SocialPerson(userId: 'u2', displayName: 'Aylin'),
          title: 'Aylin sənə xatırlatma göndərdi!',
          read: true,
        ),
        const SocialActivityItem(
          id: 'n2',
          kind: 'FRIEND_STREAK_ACCEPTED',
          actor: SocialPerson(userId: 'u3', displayName: 'Murad'),
          title: 'Murad dəvətini qəbul etdi!',
          read: true,
        ),
      ],
    );
  }
}

Future<AppDependencies> _makeDeps(MemoryKeyValueStore store) async {
  final auth = MockAuthRepository(store: store);
  await auth.signInWithGoogle();
  final progress = LocalProgressRepository(store: store, auth: auth);
  final catalog = MockCatalogRepository(progressRepository: progress);
  return AppDependencies(
    rewards: LocalRewardRepository(store: store, auth: auth, catalog: catalog),
    authRepository: auth,
    catalogRepository: catalog,
    quizRepository: MockQuizRepository(),
    progressRepository: progress,
    themeController: ThemeController(store: store),
    highlightStore: store,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NotificationRoute & ChannelSpec', () {
    test('parses friend streak, social, league, exam, offer, and system pushes',
        () {
      final invite = NotificationRoute.fromMessageData({
        'campaign': 'FRIEND_STREAK_INVITE',
        'streakId': 'st-123',
        'userId': 'u-99',
      })!;
      expect(invite.target, NotificationTarget.friendStreakInvite);
      expect(invite.streakId, 'st-123');
      expect(invite.channel.androidId, 'friend_streaks_v1');

      final nudge = NotificationRoute.fromMessageData({
        'campaign': 'FRIEND_NUDGE',
      })!;
      expect(nudge.target, NotificationTarget.streakFriends);
      expect(nudge.category, NotificationCategory.friendStreaks);

      final comment = NotificationRoute.fromMessageData({
        'kind': 'COMMENT',
        'postId': 'p-42',
      })!;
      expect(comment.target, NotificationTarget.post);
      expect(comment.openComments, isTrue);
      expect(comment.channel.androidId, 'social_v1');

      final overtaken = NotificationRoute.fromMessageData({
        'campaign': 'LEADERBOARD_OVERTAKEN',
      })!;
      expect(overtaken.target, NotificationTarget.leaderboard);
      expect(overtaken.channel.androidId, 'leagues_v1');

      final energy = NotificationRoute.fromMessageData({
        'campaign': 'ENERGY_FULL',
      })!;
      expect(energy.target, NotificationTarget.energy);
      expect(energy.channel.androidId, 'rewards_energy_v1');

      final essay = NotificationRoute.fromMessageData({
        'campaign': 'ESSAY_REVIEWED',
        'attemptId': 'att-7',
      })!;
      expect(essay.target, NotificationTarget.essayResult);
      expect(essay.attemptId, 'att-7');
      expect(essay.channel.androidId, 'exams_study_v1');

      final promo = NotificationRoute.fromMessageData({
        'campaign': 'PROMO_EXPIRING',
        'promoCode': 'YENI2027',
      })!;
      expect(promo.target, NotificationTarget.promo);
      expect(promo.promoCode, 'YENI2027');
      expect(promo.channel.androidId, 'offers_v1');

      final support = NotificationRoute.fromMessageData({
        'campaign': 'SUPPORT_REPLIED',
      })!;
      expect(support.target, NotificationTarget.support);
      expect(support.category.isTransactional, isTrue);
      expect(support.channel.androidId, 'system_v1');

      final weekly = NotificationRoute.fromMessageData({
        'type': 'WEEKLY_SUMMARY',
      })!;
      expect(weekly.target, NotificationTarget.weeklyReport);
      expect(weekly.encodePayload(), 'weekly_report');
    });

    test('round-trips JSON payloads and preserves legacy strings', () {
      const original = NotificationRoute(
        target: NotificationTarget.post,
        rawScreen: 'post',
        campaign: 'COMMENT',
        postId: 'abc',
        openComments: true,
      );
      final decoded = NotificationRoute.decodePayload(original.encodePayload())!;
      expect(decoded.target, NotificationTarget.post);
      expect(decoded.postId, 'abc');
      expect(decoded.openComments, isTrue);
      expect(decoded.campaign, 'COMMENT');

      expect(
        NotificationRoute.decodePayload('daily_study')?.target,
        NotificationTarget.dailyStudy,
      );
      expect(
        NotificationRoute.decodePayload('weekly_report')?.target,
        NotificationTarget.weeklyReport,
      );
      expect(NotificationRoute.decodePayload('debug_preview'), isNull);
    });
  });

  group('NotificationPreferencesStore & Quiet Hours', () {
    test('handles overnight quiet window in Asia/Baku and shifts instant',
        () async {
      final store = MemoryKeyValueStore();
      await NotificationPreferencesStore.setQuietHours(
        store,
        'u1',
        enabled: true,
        start: '23:00',
        end: '08:30',
      );
      // 2027-01-02 00:15 Baku == 2027-01-01 20:15 UTC (inside quiet hours)
      final inside = DateTime.utc(2027, 1, 1, 20, 15);
      expect(NotificationPreferencesStore.isQuietAt(store, 'u1', inside), isTrue);

      final shifted =
          NotificationPreferencesStore.nextAllowedInstant(store, 'u1', inside);
      // Expected: 2027-01-02 08:30 Baku == 2027-01-02 04:30 UTC
      expect(shifted.toUtc(), DateTime.utc(2027, 1, 2, 4, 30));

      // 2027-01-02 12:00 Baku == 2027-01-02 08:00 UTC (outside quiet hours)
      final outside = DateTime.utc(2027, 1, 2, 8, 0);
      expect(
          NotificationPreferencesStore.isQuietAt(store, 'u1', outside), isFalse);
      expect(
        NotificationPreferencesStore.nextAllowedInstant(store, 'u1', outside),
        outside,
      );
    });

    test('merges extended server preferences and protects transactional',
        () async {
      final store = MemoryKeyValueStore();
      await NotificationPreferencesStore.mergeRemote(store, 'u1', {
        'friendStreaks': false,
        'social': false,
        'quietHoursEnabled': true,
        'quietHoursStart': '22:00',
        'quietHoursEnd': '07:00',
        'system': false,
      });
      expect(
        NotificationPreferencesStore.isCategoryEnabled(
          store,
          'u1',
          NotificationCategory.friendStreaks,
        ),
        isFalse,
      );
      expect(
        NotificationPreferencesStore.isCategoryEnabled(
          store,
          'u1',
          NotificationCategory.system,
        ),
        isTrue,
      );
      expect(NotificationPreferencesStore.quietHoursStart(store, 'u1'), '22:00');
      expect(NotificationPreferencesStore.quietHoursEnd(store, 'u1'), '07:00');
    });
  });

  test('FriendStreakNudgeStore persists within Baku day and resets next day',
      () async {
    final store = MemoryKeyValueStore();
    await FriendStreakNudgeStore.markNudged(
      store,
      'u1',
      'streak-1',
      dayOrdinal: 100,
    );
    await FriendStreakNudgeStore.markNudged(
      store,
      'u1',
      'streak-2',
      dayOrdinal: 100,
    );
    expect(
      FriendStreakNudgeStore.readToday(store, 'u1', dayOrdinal: 100),
      {'streak-1', 'streak-2'},
    );
    expect(
      FriendStreakNudgeStore.readToday(store, 'u1', dayOrdinal: 101),
      isEmpty,
    );
  });

  test('Android foreground push routes FRIEND_STREAK_INVITE with dual actions and respects granular prefs',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    const nativeChannel = MethodChannel('hazirol/notifications');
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

    final store = MemoryKeyValueStore();
    final auth = ApiAuthRepository(store: store, syncPostLoginWithServer: false);
    final coordinator = PushNotificationCoordinator(
      auth,
      store: store,
      isAndroidOverride: true,
      isIOSOverride: false,
    );

    await coordinator.handleForegroundMessage(
      const RemoteMessage(
        notification: RemoteNotification(
          title: 'Ortaq seriya dəvəti',
          body: 'Aylin səni dəvət edir!',
        ),
        data: {
          'campaign': 'FRIEND_STREAK_INVITE',
          'streakId': 'st-77',
        },
      ),
    );
    final shown = calls.singleWhere((c) => c.method == 'showPushNotification');
    final args = Map<String, dynamic>.from(shown.arguments as Map);
    expect(args['channelId'], 'friend_streaks_v1');
    expect(args['ctaLabel'], 'Qəbul et');
    expect(args['actionId'], 'accept_friend_streak');
    expect(args['secondaryActionId'], 'open_friend_streaks');
    expect(args['secondaryActionLabel'], 'Bax');
  });

  test('System transactional push is delivered even when quiet hours active',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    const nativeChannel = MethodChannel('hazirol/notifications');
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

    final store = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    await NotificationPreferencesStore.setQuietHours(
      store,
      auth.currentUser!.id,
      enabled: true,
      start: '00:00',
      end: '23:59',
    );
    final coordinator = PushNotificationCoordinator(
      auth,
      store: store,
      isAndroidOverride: true,
      isIOSOverride: false,
    );

    // Non-transactional push is suppressed during quiet hours.
    await coordinator.handleForegroundMessage(
      const RemoteMessage(
        data: {
          'title': 'Dost xatırlatması',
          'body': 'Gəl məşq edək',
          'campaign': 'FRIEND_NUDGE',
        },
      ),
    );
    expect(calls, isEmpty);

    // Transactional system push still comes through!
    await coordinator.handleForegroundMessage(
      const RemoteMessage(
        data: {
          'title': 'Dəstək cavabı',
          'body': 'Müraciətinə cavab verildi',
          'campaign': 'SUPPORT_REPLIED',
        },
      ),
    );
    expect(calls.where((c) => c.method == 'showPushNotification'), hasLength(1));
  });

  testWidgets('ApiActivityScreen shows unified tabs and routes friend streak nudge to onFriendStreaks',
      (tester) async {
    final social = _FakeSocial();
    var openedFriendStreaks = 0;
    String? openedProfile;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Builder(
          builder: (ctx) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(ctx).push(
                MaterialPageRoute<void>(
                  builder: (_) => ApiActivityScreen(
                    social: social,
                    avatar: (_) => const SizedBox(),
                    openProfile: (p) => openedProfile = p.userId,
                    onPost: (_) {},
                    onRead: () {},
                    onFriendStreaks: () => openedFriendStreaks++,
                    inboxLoader: ({int page = 0, int size = 30}) async => [
                      {
                        'id': 'in-1',
                        'title': 'Dəstək cavabı',
                        'body': 'Müraciətiniz həll edildi.',
                        'data': {'campaign': 'SUPPORT_REPLIED'},
                        'sentAt': DateTime.now().toIso8601String(),
                      },
                    ],
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('SOSİAL'), findsOneWidget);
    expect(find.text('SİSTEM VƏ TƏKLİFLƏR'), findsOneWidget);

    await tester.tap(find.text('SİSTEM VƏ TƏKLİFLƏR'));
    await tester.pumpAndSettle();
    expect(find.text('Dəstək cavabı'), findsOneWidget);
    expect(find.byType(NotificationInboxTab), findsOneWidget);

    await tester.tap(find.text('SOSİAL'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('sənə xatırlatma göndərdi!'));
    await tester.pumpAndSettle();
    expect(openedFriendStreaks, 1);
    expect(openedProfile, isNull);
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('NotificationSettings exposes granular categories and quiet hours on narrow screen',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);

    final store = MemoryKeyValueStore();
    final deps = await _makeDeps(store);
    final userId = deps.authRepository.currentUser!.id;

    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const NotificationSettings(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Dost seriyaları'));
    await tester.tap(find.text('Dost seriyaları'));
    await tester.pumpAndSettle();
    expect(
      NotificationPreferencesStore.isCategoryEnabled(
        store,
        userId,
        NotificationCategory.friendStreaks,
      ),
      isFalse,
    );

    await tester.ensureVisible(find.text('Sakit saatlar').last);
    await tester.tap(find.text('Sakit saatlar').last);
    await tester.pumpAndSettle();
    expect(
      NotificationPreferencesStore.quietHoursEnabled(store, userId),
      isTrue,
    );
    expect(find.text('Başlama'), findsOneWidget);
    expect(find.text('Bitmə'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('StreakScreen supports initialTab=1 for friend streak deep link',
      (tester) async {
    final store = MemoryKeyValueStore();
    final deps = await _makeDeps(store);
    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const StreakScreen(initialTab: 1),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('streak_tab_friends')), findsOneWidget);
  });

  test('syncEnergyFullReminder and syncFriendStreakRiskReminder schedule cleanly',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    const flnChannel = MethodChannel('dexterous.com/flutter/local_notifications');
    const nativeChannel = MethodChannel('hazirol/notifications');
    final flnCalls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(flnChannel, (call) async {
      flnCalls.add(call);
      if (call.method == 'initialize') return true;
      return null;
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async => null);
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(flnChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(nativeChannel, null);
    });

    final store = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    final coordinator = PushNotificationCoordinator(
      auth,
      store: store,
      isAndroidOverride: true,
      isIOSOverride: false,
    );
    await coordinator.init();

    await coordinator.syncEnergyFullReminder(
      userId: auth.currentUser!.id,
      fullAt: DateTime.now().add(const Duration(hours: 2)),
      isFull: false,
      skipPermissionCheck: true,
    );
    expect(
      flnCalls.where((c) => c.method == 'zonedSchedule' && (c.arguments as Map)['id'] == 20010),
      hasLength(1),
    );

    await coordinator.syncEnergyFullReminder(
      userId: auth.currentUser!.id,
      fullAt: null,
      isFull: true,
      skipPermissionCheck: true,
    );
    expect(
      flnCalls.where((c) =>
          c.method == 'cancel' &&
          (c.arguments == 20010 ||
              (c.arguments is Map && (c.arguments as Map)['id'] == 20010))),
      hasLength(1),
    );

    await coordinator.syncFriendStreakRiskReminder(
      userId: auth.currentUser!.id,
      dayOrdinal: 100,
      pendingPartnerNames: const ['Aylin', 'Murad'],
      anyPartnerDoneToday: true,
      skipPermissionCheck: true,
    );
    // Cancel works even when past 21:00 Baku local time.
    await coordinator.syncFriendStreakRiskReminder(
      userId: auth.currentUser!.id,
      dayOrdinal: 100,
      pendingPartnerNames: const [],
      anyPartnerDoneToday: false,
      skipPermissionCheck: true,
    );
  });
}
