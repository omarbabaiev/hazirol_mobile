import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/network/notification_route.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/models/study_preferences.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/firebase_options.dart';
import 'package:timezone/data/latest.dart' as data;
import 'package:timezone/timezone.dart' as tz;

const String _kStudyChannelId = 'daily_study_v2';

const String _kStudyTitle = 'İzi ilə məşq vaxtıdır';
const String _kStudyBody = 'Bir az vaxtın var? Gəl, bir sualdan başlayaq.';

const String _kActionPractice = 'start_practice';
const String _kActionSnooze = 'remind_later';
const String _kActionOpenWeekly = 'open_weekly';
const String _kActionAcceptFriendStreak = 'accept_friend_streak';
const String _kActionOpenFriendStreaks = 'open_friend_streaks';
const String _kActionOpenPost = 'open_post';
const String _kActionOpenComments = 'open_comments';
const String _kActionOpenLeaderboard = 'open_leaderboard';
const String _kActionOpenEnergy = 'open_energy';
const String _kActionOpenStore = 'open_store';
const String _kActionOpenSupport = 'open_support';
const String _kIosSound = 'izi_notif.caf';
const String _kAndroidSmallIcon = 'izi_notif_small';
const String _kAndroidAvatar = 'izi_notif_avatar';
const String _kAndroidBanner = 'izi_notif_banner';
const String _kAndroidRawSound = 'izi_notif';

String? _screen(RemoteMessage message) {
  final route = NotificationRoute.fromMessageData(message.data);
  if (route != null) return route.encodePayload();
  return message.data['screen']?.toString();
}

@pragma('vm:entry-point')
Future<void> hazirolFirebaseBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {}

  // Only render a fallback Duo-İzi card on Android for data-only background
  // pushes; FCM `notification` payloads are already rendered by the OS using
  // AndroidManifest defaults and the specified channel.
  if (kIsWeb || !Platform.isAndroid || message.notification != null) {
    return;
  }
  final title = message.data['title']?.toString();
  final body = message.data['body']?.toString();
  if (title == null && body == null) return;

  try {
    final local = FlutterLocalNotificationsPlugin();
    await local.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings(_kAndroidSmallIcon),
      ),
    );
    final route = NotificationRoute.fromMessageData(message.data);
    final spec = _resolveChannelSpec(
      route: route,
      isReminder: message.data['kind'] == 'PRACTICE_REMINDER',
      explicitChannelId: message.data['channel']?.toString(),
    );
    await local.show(
      message.hashCode,
      title ?? 'HazırOl',
      body ?? '',
      _buildAndroidFallbackDetails(
        isReminder: spec.androidId == _kStudyChannelId,
        weekly: route?.target == NotificationTarget.weeklyReport,
        channel: spec,
        route: route,
        title: title,
        body: body,
      ),
      payload: _screen(message),
    );
  } catch (e) {
    if (kDebugMode) {
      debugPrint('Background notification fallback skipped: $e');
    }
  }
}

NotificationChannelSpec _resolveChannelSpec({
  NotificationRoute? route,
  required bool isReminder,
  String? explicitChannelId,
}) {
  if (explicitChannelId != null && explicitChannelId.trim().isNotEmpty) {
    final explicit = NotificationChannelSpec.fromChannelId(explicitChannelId);
    if (explicit != NotificationChannelSpec.pushDefault) return explicit;
  }
  if (isReminder) return NotificationChannelSpec.dailyStudy;
  if (route != null) return route.channel;
  return NotificationChannelSpec.pushDefault;
}

({String id, String label}) _primaryActionFor(
  NotificationChannelSpec spec, {
  required bool weekly,
  NotificationRoute? route,
}) {
  if (weekly) return (id: _kActionOpenWeekly, label: 'Hesabata bax');
  if (route?.target == NotificationTarget.friendStreakInvite &&
      route?.streakId != null) {
    return (id: _kActionAcceptFriendStreak, label: 'Qəbul et');
  }
  return switch (spec.androidId) {
    'friend_streaks_v1' => (
        id: _kActionPractice,
        label: 'Məşqə başla',
      ),
    'social_v1' => route?.openComments == true
        ? (id: _kActionOpenComments, label: 'Cavabla')
        : (id: _kActionOpenPost, label: 'Paylaşıma bax'),
    'leagues_v1' => (id: _kActionOpenLeaderboard, label: 'Reytinqə bax'),
    'rewards_energy_v1' => (id: _kActionOpenEnergy, label: 'Bax'),
    'offers_v1' => (id: _kActionOpenStore, label: 'Ətraflı'),
    'system_v1' => (id: _kActionOpenSupport, label: 'Bax'),
    _ => (id: _kActionPractice, label: spec.ctaLabel),
  };
}

NotificationDetails _buildAndroidFallbackDetails({
  required bool isReminder,
  bool weekly = false,
  NotificationChannelSpec? channel,
  NotificationRoute? route,
  String? title,
  String? body,
}) {
  final spec = channel ??
      (isReminder
          ? NotificationChannelSpec.dailyStudy
          : NotificationChannelSpec.pushDefault);
  final primary = _primaryActionFor(spec, weekly: weekly, route: route);
  final secondary = isReminder
      ? const AndroidNotificationAction(
          _kActionSnooze,
          'Sonra',
          showsUserInterface: true,
        )
      : (route?.target == NotificationTarget.friendStreakInvite
          ? const AndroidNotificationAction(
              _kActionOpenFriendStreaks,
              'Bax',
              showsUserInterface: true,
            )
          : null);
  return NotificationDetails(
    android: AndroidNotificationDetails(
      spec.androidId,
      spec.androidName,
      channelDescription: spec.androidDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: _kAndroidSmallIcon,
      color: AppColors.iziOrange,
      largeIcon: const DrawableResourceAndroidBitmap(_kAndroidAvatar),
      subText: spec.subText,
      sound: const RawResourceAndroidNotificationSound(_kAndroidRawSound),
      styleInformation: BigPictureStyleInformation(
        const DrawableResourceAndroidBitmap(_kAndroidBanner),
        contentTitle: title ?? (isReminder ? _kStudyTitle : 'HazırOl'),
        summaryText: body ?? (isReminder ? _kStudyBody : ''),
        hideExpandedLargeIcon: true,
      ),
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(
          primary.id,
          primary.label,
          showsUserInterface: true,
        ),
        if (secondary != null) secondary,
      ],
    ),
  );
}

/// Initializes FCM permissions, Duo-İzi channels/categories, foreground
/// presentation, scheduled reminders, and token syncing with [ApiAuthRepository].
class PushNotificationCoordinator {
  PushNotificationCoordinator(
    this._auth, {
    KeyValueStore? store,
    FlutterLocalNotificationsPlugin? localPlugin,
    MethodChannel? nativeChannel,
    bool? isAndroidOverride,
    bool? isIOSOverride,
  })  : _store = store,
        _local = localPlugin ?? FlutterLocalNotificationsPlugin(),
        _nativeChannel = nativeChannel ?? _defaultNativeChannel,
        _isAndroidOverride = isAndroidOverride,
        _isIOSOverride = isIOSOverride;

  static const onboardingTimeKey = 'pending_onboarding_reminder_time';
  static final reminderTimeVersion = StudyPreferences.reminderTimeVersion;

  static ({int hour, int minute}) readReminderTime(
      KeyValueStore? store, String? userId) {
    final time = userId == null
        ? null
        : store?.read<Map>(StudyPreferences.key(userId))?['reminderTime'];
    if (time is String && StudyPreferences.validTime(time)) {
      return (
        hour: int.parse(time.substring(0, 2)),
        minute: int.parse(time.substring(3))
      );
    }
    return (hour: 20, minute: 0);
  }

  static String formatReminderTime(int hour, int minute) {
    final h = hour.clamp(0, 23).toString().padLeft(2, '0');
    final m = minute.clamp(0, 59).toString().padLeft(2, '0');
    return '$h:$m';
  }

  static final weeklyRequested = ValueNotifier(false);
  static String weeklyKey(String id) => ApiAuthRepository.studyPushKey(id);

  Future<void> setWeekly(String id, bool enabled) async {
    final auth = _auth;
    if (auth.currentUser?.id != id) return;
    if (auth is ApiAuthRepository) {
      await auth.updateStudyPush(enabled);
      if (enabled) unawaited(auth.syncPushToken());
    } else {
      await _store?.write(weeklyKey(id), enabled);
    }
    reminderTimeVersion.value++;
  }

  // Retire both alternating slots from builds with device-side scheduling.
  Future<void> _retireWeeklyAlarms() async {
    for (final id in [20003, 20004]) {
      try {
        await _local.cancel(id);
      } catch (error) {
        if (kDebugMode) debugPrint('Weekly alarm cleanup failed: $error');
      }
    }
  }

  final AuthRepository _auth;
  final KeyValueStore? _store;

  // Keep cold-start taps pending until the app shell / navigator is mounted.
  static final studyRequested = ValueNotifier(false);
  static final routeRequested = ValueNotifier<NotificationRoute?>(null);
  static final pendingPost =
      ValueNotifier<({String postId, bool openComments})?>(null);

  /// Optional callback registered by the app shell to accept a friend streak
  /// invite directly from an actionable notification button.
  Future<bool> Function(String streakId)? onAcceptFriendStreak;

  void _openStudy(Object? payload, {String? actionId}) {
    final decoded = NotificationRoute.decodePayload(payload);
    if (actionId == _kActionOpenWeekly) {
      weeklyRequested.value = true;
      return;
    }
    if (actionId == _kActionPractice &&
        decoded?.target != NotificationTarget.streakFriends &&
        decoded?.target != NotificationTarget.friendStreakInvite) {
      studyRequested.value = true;
      return;
    }
    if (actionId == _kActionOpenFriendStreaks) {
      routeRequested.value = const NotificationRoute(
        target: NotificationTarget.streakFriends,
        rawScreen: 'streak_friends',
      );
      return;
    }
    if (actionId == _kActionOpenLeaderboard) {
      routeRequested.value = const NotificationRoute(
        target: NotificationTarget.leaderboard,
        rawScreen: 'leaderboard',
      );
      return;
    }
    if (actionId == _kActionOpenEnergy) {
      routeRequested.value = const NotificationRoute(
        target: NotificationTarget.energy,
        rawScreen: 'energy',
      );
      return;
    }
    if (actionId == _kActionOpenStore) {
      routeRequested.value = const NotificationRoute(
        target: NotificationTarget.store,
        rawScreen: 'store',
      );
      return;
    }
    if (actionId == _kActionOpenSupport) {
      routeRequested.value = const NotificationRoute(
        target: NotificationTarget.support,
        rawScreen: 'support',
      );
      return;
    }
    if (actionId == _kActionOpenPost || actionId == _kActionOpenComments) {
      if (decoded != null) {
        routeRequested.value = NotificationRoute(
          target: decoded.postId != null
              ? NotificationTarget.post
              : NotificationTarget.feed,
          rawScreen: decoded.rawScreen,
          campaign: decoded.campaign,
          postId: decoded.postId,
          openComments: actionId == _kActionOpenComments || decoded.openComments,
        );
      } else {
        routeRequested.value = const NotificationRoute(
          target: NotificationTarget.feed,
          rawScreen: 'feed',
        );
      }
      return;
    }
    if (decoded == null) return;
    if (decoded.target == NotificationTarget.weeklyReport) {
      weeklyRequested.value = true;
      return;
    }
    if (decoded.target == NotificationTarget.dailyStudy &&
        decoded.subjectId == null &&
        decoded.topicId == null) {
      studyRequested.value = true;
      return;
    }
    routeRequested.value = decoded;
  }

  final FlutterLocalNotificationsPlugin _local;
  final MethodChannel _nativeChannel;
  final bool? _isAndroidOverride;
  final bool? _isIOSOverride;
  bool _initialized = false;

  static const MethodChannel _defaultNativeChannel =
      MethodChannel('hazirol/notifications');

  bool get _isAndroid => _isAndroidOverride ?? (!kIsWeb && Platform.isAndroid);
  bool get _isIOS => _isIOSOverride ?? (!kIsWeb && Platform.isIOS);

  static const _energyFullId = 20010;
  static const _friendStreakRiskId = 20011;
  DateTime? _scheduledEnergyFullAt;
  int? _scheduledFriendStreakDay;
  String? _scheduledExtrasAccount;

  Future<void> init() async {
    if (_initialized || kIsWeb || !(_isAndroid || _isIOS)) {
      return;
    }
    _initialized = true;

    try {
      _ready = _initLocalNotifications();
      active = this;
      await _ready;
      data.initializeTimeZones();
      _auth.changes.addListener(_updateSchedule);
      reminderTimeVersion.addListener(_updateSchedule);
      await _retireWeeklyAlarms();
      _updateSchedule();
      if (_isAndroid) {
        _listenNativeCallbacks();
        await _consumeAndroidLaunchPayload();
      }
      {
        final launch = await _local.getNotificationAppLaunchDetails();
        final response = launch?.notificationResponse;
        if (launch?.didNotificationLaunchApp == true && response != null) {
          await _onLocalNotificationResponse(response);
        }
      }
      if (_auth is! ApiAuthRepository) return;
      if (Firebase.apps.isEmpty || !_auth.syncPostLoginWithServer) return;
      FirebaseMessaging.onBackgroundMessage(hazirolFirebaseBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      _registeredUser = _auth.isAuthenticated ? _auth.currentUser?.id : null;
      _auth.changes.addListener(_syncSessionToken);
      FirebaseMessaging.onMessage.listen(_showForegroundNotification);
      FirebaseMessaging.onMessageOpenedApp.listen(_onNotificationOpened);
      messaging.onTokenRefresh.listen(_auth.syncPushTokenValue);

      if (_isIOS) {
        AppLifecycleListener(onResume: _auth.syncPushToken);
      }
      unawaited(_auth.syncPushToken());

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        _onNotificationOpened(initialMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Push notification init skipped: $e');
      }
    }
  }

  String? _registeredUser;

  void _syncSessionToken() {
    final auth = _auth;
    if (auth is! ApiAuthRepository || !auth.syncPostLoginWithServer) return;
    final user = auth.currentUser?.id;
    if (!auth.isAuthenticated) {
      _registeredUser = null;
      return;
    }
    if (user == _registeredUser) return;
    _registeredUser = user;
    unawaited(auth.syncPushToken());
  }

  static PushNotificationCoordinator? active;
  late final Future<void> _ready;
  static const _studyId = 20001;
  static const _snoozeId = 20002;
  bool? _enabled;
  int? _scheduledHour;
  int? _scheduledMinute;
  String? _scheduledAccount;
  Future<void> _pending = Future.value();

  ({int hour, int minute}) get reminderTime =>
      readReminderTime(_store, _auth.currentUser?.id);

  Future<bool> allowStudy({bool request = true}) async {
    try {
      await _ready;
      if (_isIOS) {
        final ios = _local.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        if (request) {
          final granted = await ios?.requestPermissions(
                  alert: true, badge: true, sound: true) ??
              false;
          final auth = _auth;
          if (granted && auth is ApiAuthRepository) {
            unawaited(auth.syncPushToken());
          }
          return granted;
        }
        return (await ios?.checkPermissions())?.isEnabled ?? false;
      }
      final android = _local.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return (request
              ? await android?.requestNotificationsPermission()
              : await android?.areNotificationsEnabled()) ??
          false;
    } catch (_) {
      return false;
    }
  }

  void _updateSchedule() {
    final enabled = _auth.currentUser?.remindersEnabled ?? false;
    syncReminderSchedule(enabled);
  }

  Future<bool> get reminderReady async {
    await _pending;
    return _enabled == true && _auth.currentUser?.remindersEnabled == true;
  }

  @visibleForTesting
  Future<void> syncReminderSchedule(
    bool enabled, {
    int? hour,
    int? minute,
    bool skipPermissionCheck = false,
  }) {
    final account = _auth.currentUser?.id;
    final switched = _scheduledAccount != null && _scheduledAccount != account;
    _scheduledAccount = account;
    final current = reminderTime;
    final targetHour = (hour ?? current.hour).clamp(0, 23);
    final targetMinute = (minute ?? current.minute).clamp(0, 59);
    if (!switched &&
        enabled == _enabled &&
        (!enabled ||
            (targetHour == _scheduledHour &&
                targetMinute == _scheduledMinute))) {
      return _pending;
    }
    _enabled = enabled;
    _scheduledHour = enabled ? targetHour : null;
    _scheduledMinute = enabled ? targetMinute : null;
    _pending = _pending.then((_) async {
      if (!enabled) {
        await _cancelAllStudyReminders();
        return;
      }
      if (switched) await _cancelAllStudyReminders();
      if (_auth.currentUser?.id != account) return;
      if (!skipPermissionCheck && !await allowStudy(request: false)) {
        throw StateError('No permission');
      }
      if (_isAndroid) {
        await _local.cancel(_studyId);
        await _nativeChannel.invokeMethod<void>('scheduleDailyReminder', {
          'title': _kStudyTitle,
          'body': _kStudyBody,
          'hour': targetHour,
          'minute': targetMinute,
          'timezone': 'Asia/Baku',
        });
        return;
      }
      final baku = tz.getLocation('Asia/Baku');
      final now = tz.TZDateTime.now(baku);
      final today = tz.TZDateTime(
        baku,
        now.year,
        now.month,
        now.day,
        targetHour,
        targetMinute,
      );
      final details = await _buildIosDetails(isReminder: true);
      await _local.zonedSchedule(
        _studyId,
        _kStudyTitle,
        _kStudyBody,
        today.isAfter(now) ? today : today.add(const Duration(days: 1)),
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'daily_study',
      );
    }).catchError((Object error) async {
      if (kDebugMode) debugPrint('Reminder: $error');
      if (enabled &&
          _enabled == true &&
          _auth.currentUser?.id == account &&
          _scheduledHour == targetHour &&
          _scheduledMinute == targetMinute) {
        await _auth.updateRemindersEnabled(false);
      }
    });
    return _pending;
  }

  Future<void> _cancelAllStudyReminders() async {
    await _local.cancel(_studyId);
    await _local.cancel(_snoozeId);
    if (_isAndroid) {
      try {
        await _nativeChannel.invokeMethod<void>('cancelDailyReminder');
      } on MissingPluginException {
        // Ignore in headless/test environments.
      }
    }
  }

  /// Schedules (or cancels) a local notification for when energy finishes
  /// regenerating (`rewards_energy_v1`). Automatically shifts out of quiet hours.
  Future<void> syncEnergyFullReminder({
    required String? userId,
    required DateTime? fullAt,
    required bool isFull,
    bool skipPermissionCheck = false,
  }) async {
    if (kIsWeb || !(_isAndroid || _isIOS)) return;
    if (userId != _scheduledExtrasAccount) {
      _scheduledExtrasAccount = userId;
      _scheduledEnergyFullAt = null;
      _scheduledFriendStreakDay = null;
    }
    final enabled = userId != null &&
        NotificationPreferencesStore.isCategoryEnabled(
          _store,
          userId,
          NotificationCategory.energyAndRewards,
        );
    if (!enabled || isFull || fullAt == null) {
      if (_scheduledEnergyFullAt != null) {
        _scheduledEnergyFullAt = null;
        try {
          await _local.cancel(_energyFullId);
        } catch (_) {}
      }
      return;
    }
    final shifted = NotificationPreferencesStore.nextAllowedInstant(
      _store,
      userId,
      fullAt,
    );
    if (!shifted.isAfter(DateTime.now().add(const Duration(minutes: 2)))) {
      return;
    }
    if (_scheduledEnergyFullAt != null &&
        shifted.difference(_scheduledEnergyFullAt!).abs() <
            const Duration(minutes: 3)) {
      return;
    }
    try {
      await _ready;
      if (!skipPermissionCheck && !await allowStudy(request: false)) return;
      data.initializeTimeZones();
      final baku = tz.getLocation('Asia/Baku');
      final when = tz.TZDateTime.from(shifted.toUtc(), baku);
      final route = const NotificationRoute(
        target: NotificationTarget.energy,
        rawScreen: 'energy',
        campaign: 'ENERGY_FULL',
      );
      final details = _isAndroid
          ? _buildAndroidFallbackDetails(
              isReminder: false,
              channel: NotificationChannelSpec.rewardsEnergy,
              route: route,
              title: 'Enerjin tam doldu! ⚡',
              body: 'Məşqə qayıtmaq üçün əla vaxtdır.',
            )
          : await _buildIosDetails(
              isReminder: false,
              channel: NotificationChannelSpec.rewardsEnergy,
              route: route,
            );
      await _local.zonedSchedule(
        _energyFullId,
        'Enerjin tam doldu! ⚡',
        'Məşqə qayıtmaq üçün əla vaxtdır.',
        when,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: route.encodePayload(),
      );
      _scheduledEnergyFullAt = shifted;
    } catch (e) {
      if (kDebugMode) debugPrint('Energy reminder skipped: $e');
    }
  }

  /// Schedules a single gentle evening alert for active friend streaks where
  /// the partner has finished today (or the shared streak is at risk).
  Future<void> syncFriendStreakRiskReminder({
    required String? userId,
    required int dayOrdinal,
    required List<String> pendingPartnerNames,
    required bool anyPartnerDoneToday,
    bool skipPermissionCheck = false,
  }) async {
    if (kIsWeb || !(_isAndroid || _isIOS)) return;
    if (userId != _scheduledExtrasAccount) {
      _scheduledExtrasAccount = userId;
      _scheduledEnergyFullAt = null;
      _scheduledFriendStreakDay = null;
    }
    final enabled = userId != null &&
        NotificationPreferencesStore.isCategoryEnabled(
          _store,
          userId,
          NotificationCategory.friendStreaks,
        );
    if (!enabled || pendingPartnerNames.isEmpty) {
      if (_scheduledFriendStreakDay != null) {
        _scheduledFriendStreakDay = null;
        try {
          await _local.cancel(_friendStreakRiskId);
        } catch (_) {}
      }
      return;
    }
    if (_scheduledFriendStreakDay == dayOrdinal) return;
    try {
      await _ready;
      if (!skipPermissionCheck && !await allowStudy(request: false)) return;
      data.initializeTimeZones();
      final baku = tz.getLocation('Asia/Baku');
      final now = tz.TZDateTime.now(baku);
      final target = tz.TZDateTime(baku, now.year, now.month, now.day, 21, 0);
      if (!target.isAfter(now.add(const Duration(minutes: 5)))) return;
      final utcTarget = target.toUtc();
      if (NotificationPreferencesStore.isQuietAt(_store, userId, utcTarget)) {
        return;
      }
      final first = pendingPartnerNames.first;
      final extra = pendingPartnerNames.length - 1;
      final title = anyPartnerDoneToday
          ? (extra > 0
              ? '$first və $extra dostun bu gün məşq etdi 🔥'
              : '$first bu gün məşq etdi — növbə səndədir!')
          : 'Ortaq seriyanız təhlükədədir 🔥';
      final body = extra > 0
          ? 'Ortaq seriyaları qorumaq üçün bu gün qısa bir test et.'
          : '$first ilə ortaq seriyanı qorumaq üçün bir test et.';
      final route = const NotificationRoute(
        target: NotificationTarget.streakFriends,
        rawScreen: 'streak_friends',
        campaign: 'FRIEND_STREAK_RISK',
      );
      final details = _isAndroid
          ? _buildAndroidFallbackDetails(
              isReminder: false,
              channel: NotificationChannelSpec.friendStreaks,
              route: route,
              title: title,
              body: body,
            )
          : await _buildIosDetails(
              isReminder: false,
              channel: NotificationChannelSpec.friendStreaks,
              route: route,
            );
      await _local.zonedSchedule(
        _friendStreakRiskId,
        title,
        body,
        target,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: route.encodePayload(),
      );
      _scheduledFriendStreakDay = dayOrdinal;
    } catch (e) {
      if (kDebugMode) debugPrint('Friend streak reminder skipped: $e');
    }
  }

  /// Cancels scheduled extra local notifications (energy full & friend streak risk).
  Future<void> cancelScheduledExtras() async {
    _scheduledEnergyFullAt = null;
    _scheduledFriendStreakDay = null;
    try {
      await _local.cancel(_energyFullId);
      await _local.cancel(_friendStreakRiskId);
    } catch (_) {}
  }

  Future<void> _initLocalNotifications() async {
    const androidInit = AndroidInitializationSettings(_kAndroidSmallIcon);
    final iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: <DarwinNotificationCategory>[
        DarwinNotificationCategory(
          NotificationChannelSpec.dailyStudy.iosCategory,
          actions: <DarwinNotificationAction>[
            DarwinNotificationAction.plain(
              _kActionPractice,
              'Məşqə başla',
              options: <DarwinNotificationActionOption>{
                DarwinNotificationActionOption.foreground,
              },
            ),
            DarwinNotificationAction.plain(
              _kActionSnooze,
              'Sonra xatırlat',
            ),
          ],
        ),
        DarwinNotificationCategory(
          NotificationChannelSpec.pushDefault.iosCategory,
          actions: <DarwinNotificationAction>[
            DarwinNotificationAction.plain(
              _kActionPractice,
              'Məşqə başla',
              options: <DarwinNotificationActionOption>{
                DarwinNotificationActionOption.foreground,
              },
            ),
          ],
        ),
        DarwinNotificationCategory(
          NotificationChannelSpec.friendStreaks.iosCategory,
          actions: <DarwinNotificationAction>[
            DarwinNotificationAction.plain(
              _kActionAcceptFriendStreak,
              'Qəbul et',
              options: <DarwinNotificationActionOption>{
                DarwinNotificationActionOption.foreground,
              },
            ),
            DarwinNotificationAction.plain(
              _kActionOpenFriendStreaks,
              'Bax',
              options: <DarwinNotificationActionOption>{
                DarwinNotificationActionOption.foreground,
              },
            ),
            DarwinNotificationAction.plain(
              _kActionPractice,
              'Məşqə başla',
              options: <DarwinNotificationActionOption>{
                DarwinNotificationActionOption.foreground,
              },
            ),
          ],
        ),
        DarwinNotificationCategory(
          NotificationChannelSpec.social.iosCategory,
          actions: <DarwinNotificationAction>[
            DarwinNotificationAction.plain(
              _kActionOpenPost,
              'Paylaşıma bax',
              options: <DarwinNotificationActionOption>{
                DarwinNotificationActionOption.foreground,
              },
            ),
            DarwinNotificationAction.plain(
              _kActionOpenComments,
              'Cavabla',
              options: <DarwinNotificationActionOption>{
                DarwinNotificationActionOption.foreground,
              },
            ),
          ],
        ),
        DarwinNotificationCategory(
          NotificationChannelSpec.leagues.iosCategory,
          actions: <DarwinNotificationAction>[
            DarwinNotificationAction.plain(
              _kActionOpenLeaderboard,
              'Reytinqə bax',
              options: <DarwinNotificationActionOption>{
                DarwinNotificationActionOption.foreground,
              },
            ),
          ],
        ),
        DarwinNotificationCategory(
          NotificationChannelSpec.examsStudy.iosCategory,
          actions: <DarwinNotificationAction>[
            DarwinNotificationAction.plain(
              _kActionPractice,
              'Davam et',
              options: <DarwinNotificationActionOption>{
                DarwinNotificationActionOption.foreground,
              },
            ),
          ],
        ),
        DarwinNotificationCategory(
          NotificationChannelSpec.rewardsEnergy.iosCategory,
          actions: <DarwinNotificationAction>[
            DarwinNotificationAction.plain(
              _kActionOpenEnergy,
              'Bax',
              options: <DarwinNotificationActionOption>{
                DarwinNotificationActionOption.foreground,
              },
            ),
          ],
        ),
        DarwinNotificationCategory(
          NotificationChannelSpec.offers.iosCategory,
          actions: <DarwinNotificationAction>[
            DarwinNotificationAction.plain(
              _kActionOpenStore,
              'Ətraflı',
              options: <DarwinNotificationActionOption>{
                DarwinNotificationActionOption.foreground,
              },
            ),
          ],
        ),
        DarwinNotificationCategory(
          NotificationChannelSpec.system.iosCategory,
          actions: <DarwinNotificationAction>[
            DarwinNotificationAction.plain(
              _kActionOpenSupport,
              'Bax',
              options: <DarwinNotificationActionOption>{
                DarwinNotificationActionOption.foreground,
              },
            ),
          ],
        ),
      ],
    );
    await _local.initialize(
      InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: _onLocalNotificationResponse,
    );

    if (_isAndroid) {
      try {
        await _nativeChannel.invokeMethod<void>('initChannels');
      } on MissingPluginException {
        final android = _local.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        for (final spec in NotificationChannelSpec.all) {
          await android?.createNotificationChannel(
            AndroidNotificationChannel(
              spec.androidId,
              spec.androidName,
              description: spec.androidDescription,
              importance: Importance.high,
              sound: const RawResourceAndroidNotificationSound(_kAndroidRawSound),
              ledColor: AppColors.iziOrange,
            ),
          );
        }
      }
    }
  }

  void _listenNativeCallbacks() {
    _nativeChannel.setMethodCallHandler((call) async {
      if (call.method == 'onNotificationOpened') {
        final args = call.arguments;
        if (args is Map) {
          _openStudy(args['payload'], actionId: args['action']?.toString());
        }
        if (kDebugMode) {
          debugPrint('Notification opened: ${call.arguments}');
        }
      }
    });
  }

  Future<void> _consumeAndroidLaunchPayload() async {
    try {
      final payload = await _nativeChannel
          .invokeMapMethod<String, dynamic>('consumeLaunchPayload');
      _openStudy(payload?['payload'], actionId: payload?['action']?.toString());
      if (payload != null && kDebugMode) {
        debugPrint('Initial notification launch: $payload');
      }
    } on MissingPluginException {
      // Ignore in test/unsupported environments.
    }
  }

  Future<void> _onLocalNotificationResponse(
      NotificationResponse response) async {
    if (response.actionId == _kActionSnooze) {
      try {
        data.initializeTimeZones();
        final baku = tz.getLocation('Asia/Baku');
        final snoozeAt = tz.TZDateTime.now(baku).add(const Duration(hours: 1));
        if (_auth.currentUser?.remindersEnabled != true) return;
        final details = _isAndroid
            ? _buildAndroidFallbackDetails(isReminder: true)
            : await _buildIosDetails(isReminder: true);
        await _local.zonedSchedule(
          _snoozeId,
          _kStudyTitle,
          _kStudyBody,
          snoozeAt,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: 'daily_study_snooze',
        );
      } catch (e) {
        if (kDebugMode) debugPrint('Local snooze failed: $e');
      }
      return;
    }
    if (response.actionId == _kActionAcceptFriendStreak) {
      final route = NotificationRoute.decodePayload(response.payload);
      final streakId = route?.streakId;
      final accept = onAcceptFriendStreak;
      if (streakId != null && streakId.isNotEmpty && accept != null) {
        final accepted = await accept(streakId);
        if (accepted) {
          routeRequested.value = const NotificationRoute(
            target: NotificationTarget.streakFriends,
            rawScreen: 'streak_friends',
            campaign: 'FRIEND_STREAK_ACCEPTED',
          );
          return;
        }
      }
      _openStudy(response.payload, actionId: _kActionOpenFriendStreaks);
      return;
    }
    _openStudy(response.payload, actionId: response.actionId);
    if (kDebugMode) {
      debugPrint(
          'Notification tapped id=${response.id} action=${response.actionId} payload=${response.payload}');
    }
  }

  void _onNotificationOpened(RemoteMessage message) {
    final route = NotificationRoute.fromMessageData(message.data);
    if (route != null) {
      _openStudy(route.encodePayload());
    } else {
      _openStudy(_screen(message));
    }
    if (kDebugMode) {
      debugPrint('Push opened screen=${message.data['screen']}');
    }
  }

  @visibleForTesting
  Future<void> handleForegroundMessage(RemoteMessage message) =>
      _showForegroundNotification(message);

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    // iOS presents remote notifications itself through the foreground options.
    if (_isIOS && message.notification != null) return;
    final notification = message.notification;
    final title = notification?.title ?? message.data['title']?.toString();
    final body = notification?.body ?? message.data['body']?.toString();
    if (title == null && body == null) return;

    final route = NotificationRoute.fromMessageData(message.data);
    final userId = _auth.currentUser?.id;
    final category = route?.category ?? NotificationCategory.studyProgress;
    if (!category.isTransactional &&
        NotificationPreferencesStore.isQuietAt(
          _store,
          userId,
          DateTime.now(),
        )) {
      return;
    }
    if (userId != null &&
        !category.isTransactional &&
        category != NotificationCategory.reminders &&
        category != NotificationCategory.streak &&
        category != NotificationCategory.offers &&
        !NotificationPreferencesStore.isCategoryEnabled(
          _store,
          userId,
          category,
        )) {
      return;
    }

    final isReminder = message.data['kind'] == 'PRACTICE_REMINDER' ||
        route?.campaign == 'DAILY_REMINDER' ||
        route?.campaign == 'PRACTICE_REMINDER';
    final channel = _resolveChannelSpec(
      route: route,
      isReminder: isReminder,
      explicitChannelId: message.data['channel']?.toString(),
    );

    await presentStyledNotification(
      id: notification?.hashCode ?? message.hashCode,
      title: title ?? 'HazırOl',
      body: body ?? '',
      payload: route?.encodePayload() ?? _screen(message),
      isReminder: isReminder,
      channel: channel,
      route: route,
    );
  }

  /// Displays a Duo-İzi styled debug notification immediately for device QA.
  Future<void> showDebugPreviewNotification() {
    return presentStyledNotification(
      id: _studyId,
      title: _kStudyTitle,
      body: _kStudyBody,
      payload: 'debug_preview',
      isReminder: true,
    );
  }

  @visibleForTesting
  Future<void> presentStyledNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    required bool isReminder,
    NotificationChannelSpec? channel,
    NotificationRoute? route,
  }) async {
    final decodedRoute = route ?? NotificationRoute.decodePayload(payload);
    final spec = channel ??
        (isReminder
            ? NotificationChannelSpec.dailyStudy
            : decodedRoute != null &&
                    decodedRoute.target != NotificationTarget.home
                ? decodedRoute.channel
                : NotificationChannelSpec.pushDefault);
    final weekly = decodedRoute?.target == NotificationTarget.weeklyReport;
    if (weekly) {
      final details = _isAndroid
          ? _buildAndroidFallbackDetails(
              isReminder: false,
              weekly: true,
              channel: NotificationChannelSpec.examsStudy,
              route: decodedRoute,
              title: title,
              body: body,
            )
          : await _buildIosDetails(
              isReminder: false,
              weekly: true,
              channel: NotificationChannelSpec.examsStudy,
              route: decodedRoute,
            );
      await _local.show(id, title, body, details, payload: payload);
      return;
    }
    if (_isAndroid) {
      final primary =
          _primaryActionFor(spec, weekly: false, route: decodedRoute);
      final hasFriendInviteActions =
          decodedRoute?.target == NotificationTarget.friendStreakInvite &&
              decodedRoute?.streakId != null;
      try {
        await _nativeChannel.invokeMethod<void>('showPushNotification', {
          'id': id,
          'title': title,
          'body': body,
          'payload': payload,
          'isReminder': isReminder,
          'channelId': spec.androidId,
          'subText': spec.subText,
          'ctaLabel': primary.label,
          'actionId': primary.id,
          if (hasFriendInviteActions) ...{
            'secondaryActionId': _kActionOpenFriendStreaks,
            'secondaryActionLabel': 'Bax',
          },
        });
        return;
      } on MissingPluginException {
        await _local.show(
          id,
          title,
          body,
          _buildAndroidFallbackDetails(
            isReminder: isReminder,
            channel: spec,
            route: decodedRoute,
            title: title,
            body: body,
          ),
          payload: payload,
        );
        return;
      }
    }

    final details = await _buildIosDetails(
      isReminder: isReminder,
      channel: spec,
      route: decodedRoute,
    );
    await _local.show(id, title, body, details, payload: payload);
  }

  Future<NotificationDetails> _buildIosDetails({
    required bool isReminder,
    bool weekly = false,
    NotificationChannelSpec? channel,
    NotificationRoute? route,
  }) async {
    final spec = channel ??
        (isReminder
            ? NotificationChannelSpec.dailyStudy
            : route?.channel ?? NotificationChannelSpec.pushDefault);
    String? bannerPath;
    if (_isIOS) {
      try {
        bannerPath = await _nativeChannel
            .invokeMethod<String>('stageNotificationBanner');
      } on MissingPluginException {
        bannerPath = null;
      } on PlatformException {
        bannerPath = null;
      }
    }

    return NotificationDetails(
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentList: true,
        presentBadge: true,
        presentSound: true,
        sound: _kIosSound,
        subtitle: spec.subText,
        categoryIdentifier: weekly ? null : spec.iosCategory,
        attachments: bannerPath != null && bannerPath.isNotEmpty
            ? <DarwinNotificationAttachment>[
                DarwinNotificationAttachment(
                  bannerPath,
                  identifier: 'izi_banner',
                ),
              ]
            : null,
      ),
    );
  }
}
