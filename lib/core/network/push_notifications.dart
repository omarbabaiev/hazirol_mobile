import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/firebase_options.dart';
import 'package:timezone/data/latest.dart' as data;
import 'package:timezone/timezone.dart' as tz;

const String _kPushChannelId = 'hazirol_push_v2';
const String _kPushChannelName = 'Hazır Ol bildirişləri';
const String _kPushChannelDesc = 'Hazır Ol tədris və sınaq bildirişləri';

const String _kStudyChannelId = 'daily_study_v2';
const String _kStudyChannelName = 'Gündəlik məşq';
const String _kStudyChannelDesc = 'İzi ilə gündəlik məşq xatırlatmaları';

const String _kStudyTitle = 'İzi ilə məşq vaxtıdır';
const String _kStudyBody = 'Bir az vaxtın var? Gəl, bir sualdan başlayaq.';

const String _kIosReminderCategory = 'izi_reminder';
const String _kIosPushCategory = 'izi_push';
const String _kActionPractice = 'start_practice';
const String _kActionSnooze = 'remind_later';
const String _kIosSound = 'izi_notif.caf';
const String _kAndroidSmallIcon = 'izi_notif_small';
const String _kAndroidAvatar = 'izi_notif_avatar';
const String _kAndroidBanner = 'izi_notif_banner';
const String _kAndroidRawSound = 'izi_notif';

@pragma('vm:entry-point')
Future<void> hazirolFirebaseBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {}

  // Only render a fallback Duo-İzi card on Android for data-only background
  // pushes; FCM `notification` payloads are already rendered by the OS using
  // AndroidManifest defaults and `hazirol_push_v2`.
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
    await local.show(
      message.hashCode,
      title ?? 'Hazır Ol',
      body ?? '',
      _buildAndroidFallbackDetails(isReminder: false, title: title, body: body),
      payload: message.data['screen']?.toString(),
    );
  } catch (e) {
    if (kDebugMode) {
      debugPrint('Background notification fallback skipped: $e');
    }
  }
}

NotificationDetails _buildAndroidFallbackDetails({
  required bool isReminder,
  String? title,
  String? body,
}) {
  return NotificationDetails(
    android: AndroidNotificationDetails(
      isReminder ? _kStudyChannelId : _kPushChannelId,
      isReminder ? _kStudyChannelName : _kPushChannelName,
      channelDescription: isReminder ? _kStudyChannelDesc : _kPushChannelDesc,
      importance: Importance.high,
      priority: Priority.high,
      icon: _kAndroidSmallIcon,
      color: AppColors.iziOrange,
      largeIcon: const DrawableResourceAndroidBitmap(_kAndroidAvatar),
      subText: isReminder ? 'İzi • Gündəlik məşq' : 'İzi',
      sound: const RawResourceAndroidNotificationSound(_kAndroidRawSound),
      styleInformation: BigPictureStyleInformation(
        const DrawableResourceAndroidBitmap(_kAndroidBanner),
        contentTitle: title ?? (isReminder ? _kStudyTitle : 'Hazır Ol'),
        summaryText: body ?? (isReminder ? _kStudyBody : ''),
        hideExpandedLargeIcon: true,
      ),
      actions: <AndroidNotificationAction>[
        const AndroidNotificationAction(
          _kActionPractice,
          'Məşqə başla',
          showsUserInterface: true,
        ),
        if (isReminder)
          const AndroidNotificationAction(
            _kActionSnooze,
            'Sonra',
            showsUserInterface: true,
          ),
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

  static const reminderTimeKey = 'daily_reminder_time_v1';
  static const defaultReminderHour = 20;
  static const defaultReminderMinute = 0;
  static final reminderTimeVersion = ValueNotifier<int>(0);

  static ({int hour, int minute}) readReminderTime(KeyValueStore? store) {
    final raw = store?.read<Map>(reminderTimeKey);
    final hour = raw?['hour'];
    final minute = raw?['minute'];
    if (hour is int &&
        hour >= 0 &&
        hour < 24 &&
        minute is int &&
        minute >= 0 &&
        minute < 60) {
      return (hour: hour, minute: minute);
    }
    return (hour: defaultReminderHour, minute: defaultReminderMinute);
  }

  static Future<void> writeReminderTime(
    KeyValueStore store,
    int hour,
    int minute,
  ) async {
    await store.write(reminderTimeKey, {
      'hour': hour.clamp(0, 23),
      'minute': minute.clamp(0, 59),
    });
    reminderTimeVersion.value++;
  }

  static String formatReminderTime(int hour, int minute) {
    final h = hour.clamp(0, 23).toString().padLeft(2, '0');
    final m = minute.clamp(0, 59).toString().padLeft(2, '0');
    return '$h:$m';
  }

  final AuthRepository _auth;
  final KeyValueStore? _store;

  // Keep cold-start taps pending until the local path is mounted.
  static final studyRequested = ValueNotifier(false);
  void _openStudy(Object? payload) {
    if (payload == 'daily_study' || payload == 'daily_study_snooze') {
      studyRequested.value = true;
    }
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

  static const _androidPushChannel = AndroidNotificationChannel(
    _kPushChannelId,
    _kPushChannelName,
    description: _kPushChannelDesc,
    importance: Importance.high,
    sound: RawResourceAndroidNotificationSound(_kAndroidRawSound),
    ledColor: AppColors.iziOrange,
  );

  static const _androidStudyChannel = AndroidNotificationChannel(
    _kStudyChannelId,
    _kStudyChannelName,
    description: _kStudyChannelDesc,
    importance: Importance.high,
    sound: RawResourceAndroidNotificationSound(_kAndroidRawSound),
    ledColor: AppColors.iziOrange,
  );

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
      _updateSchedule();
      if (_isAndroid) {
        _listenNativeCallbacks();
        await _consumeAndroidLaunchPayload();
      }
      if (_auth is! ApiAuthRepository) {
        final launch = await _local.getNotificationAppLaunchDetails();
        final response = launch?.notificationResponse;
        if (launch?.didNotificationLaunchApp == true && response != null) {
          await _onLocalNotificationResponse(response);
        }
        return;
      }
      if (Firebase.apps.isEmpty || !_auth.syncPostLoginWithServer) return;
      FirebaseMessaging.onBackgroundMessage(hazirolFirebaseBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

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

  static PushNotificationCoordinator? active;
  late final Future<void> _ready;
  static const _studyId = 20001;
  static const _snoozeId = 20002;
  bool? _enabled;
  int? _scheduledHour;
  int? _scheduledMinute;
  int? _overrideHour;
  int? _overrideMinute;
  Future<void> _pending = Future.value();

  ({int hour, int minute}) get reminderTime {
    if (_overrideHour != null && _overrideMinute != null) {
      return (hour: _overrideHour!, minute: _overrideMinute!);
    }
    return readReminderTime(_store);
  }

  Future<void> setReminderTime(
    int hour,
    int minute, {
    KeyValueStore? store,
    bool skipPermissionCheck = false,
  }) async {
    final h = hour.clamp(0, 23);
    final m = minute.clamp(0, 59);
    _overrideHour = h;
    _overrideMinute = m;
    final targetStore = store ?? _store;
    if (targetStore != null) {
      await writeReminderTime(targetStore, h, m);
    }
    if (_auth.currentUser?.remindersEnabled == true) {
      await syncReminderSchedule(
        true,
        hour: h,
        minute: m,
        skipPermissionCheck: skipPermissionCheck,
      );
    }
  }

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
    final current = reminderTime;
    final targetHour = (hour ?? current.hour).clamp(0, 23);
    final targetMinute = (minute ?? current.minute).clamp(0, 59);
    if (enabled == _enabled &&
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
      if (enabled && _enabled == true) {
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

  Future<void> _initLocalNotifications() async {
    const androidInit = AndroidInitializationSettings(_kAndroidSmallIcon);
    final iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: <DarwinNotificationCategory>[
        DarwinNotificationCategory(
          _kIosReminderCategory,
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
          _kIosPushCategory,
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
        await android?.createNotificationChannel(_androidPushChannel);
        await android?.createNotificationChannel(_androidStudyChannel);
      }
    }
  }

  void _listenNativeCallbacks() {
    _nativeChannel.setMethodCallHandler((call) async {
      if (call.method == 'onNotificationOpened') {
        final args = call.arguments;
        if (args is Map) _openStudy(args['payload']);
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
      _openStudy(payload?['payload']);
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
    _openStudy(response.payload);
    if (kDebugMode) {
      debugPrint(
          'Notification tapped id=${response.id} action=${response.actionId} payload=${response.payload}');
    }
  }

  void _onNotificationOpened(RemoteMessage message) {
    if (kDebugMode) {
      debugPrint('Push opened screen=${message.data['screen']}');
    }
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    final title = notification?.title ?? message.data['title']?.toString();
    final body = notification?.body ?? message.data['body']?.toString();
    if (title == null && body == null) return;

    await presentStyledNotification(
      id: notification?.hashCode ?? message.hashCode,
      title: title ?? 'Hazır Ol',
      body: body ?? '',
      payload: message.data['screen']?.toString(),
      isReminder: false,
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
  }) async {
    if (_isAndroid) {
      try {
        await _nativeChannel.invokeMethod<void>('showPushNotification', {
          'id': id,
          'title': title,
          'body': body,
          'payload': payload,
          'isReminder': isReminder,
        });
        return;
      } on MissingPluginException {
        await _local.show(
          id,
          title,
          body,
          _buildAndroidFallbackDetails(
            isReminder: isReminder,
            title: title,
            body: body,
          ),
          payload: payload,
        );
        return;
      }
    }

    final details = await _buildIosDetails(isReminder: isReminder);
    await _local.show(id, title, body, details, payload: payload);
  }

  Future<NotificationDetails> _buildIosDetails(
      {required bool isReminder}) async {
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
        subtitle: isReminder ? 'İzi • Gündəlik məşq' : 'İzi',
        categoryIdentifier:
            isReminder ? _kIosReminderCategory : _kIosPushCategory,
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
