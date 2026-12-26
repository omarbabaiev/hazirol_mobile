import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/firebase_options.dart';

@pragma('vm:entry-point')
Future<void> hazirolFirebaseBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {}
}

/// Initializes FCM permissions, Android `hazirol_push` channel, foreground
/// presentation, and token refresh syncing with [ApiAuthRepository].
class PushNotificationCoordinator {
  PushNotificationCoordinator(this._auth);

  final ApiAuthRepository _auth;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const _androidChannel = AndroidNotificationChannel(
    'hazirol_push_v2',
    'Hazırol bildirişlər',
    description: 'Hazırol tədris və sınaq bildirişləri',
    importance: Importance.high,
  );

  Future<void> init() async {
    if (_initialized || kIsWeb || Firebase.apps.isEmpty) return;
    _initialized = true;

    try {
      FirebaseMessaging.onBackgroundMessage(hazirolFirebaseBackgroundHandler);

      await _initLocalNotifications();

      final messaging = FirebaseMessaging.instance;
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        return;
      }

      _auth.changes.addListener(_syncSessionToken);
      FirebaseMessaging.onMessage.listen(_showForegroundNotification);
      FirebaseMessaging.onMessageOpenedApp.listen(_onNotificationOpened);
      messaging.onTokenRefresh.listen(_auth.syncPushTokenValue);

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        _onNotificationOpened(initialMessage);
      }

      if (_auth.isAuthenticated) {
        final token = await messaging.getToken();
        if (token != null && token.isNotEmpty) {
          await _auth.syncPushTokenValue(token);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Push notification init skipped: $e');
      }
    }
  }

  String? _registeredUser;
  void _syncSessionToken() {
    final user = _auth.currentUser?.id;
    if (!_auth.isAuthenticated) { _registeredUser = null; return; }
    if (user == _registeredUser) return;
    _registeredUser = user;
    FirebaseMessaging.instance.getToken().then((token) async {
      if (token != null && _auth.currentUser?.id == user) {
        await _auth.syncPushTokenValue(token);
      }
    }).catchError((Object _) { _registeredUser = null; });
  }

  Future<void> _initLocalNotifications() async {
    const androidInit = AndroidInitializationSettings('izi_mono');
    const iosInit = DarwinInitializationSettings();
    await _local.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
    );

    if (!kIsWeb && Platform.isAndroid) {
      final android = _local.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(_androidChannel);
      await android?.createNotificationChannel(const AndroidNotificationChannel(
        'daily_study_v2', 'Məşq xatırlatmaları', importance: Importance.high));
      await android?.requestNotificationsPermission();
    }
  }

  void _onNotificationOpened(RemoteMessage message) {
    if (kDebugMode) {
      debugPrint('Push opened screen=${message.data['screen']}');
    }
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    // iOS presents remote notifications itself through the foreground options.
    if (Platform.isIOS && message.notification != null) return;
    final notification = message.notification;
    final title = notification?.title ?? message.data['title']?.toString();
    final body = notification?.body ?? message.data['body']?.toString();
    if (title == null && body == null) return;

    await _local.show(
      notification?.hashCode ?? message.hashCode,
      title ?? 'Hazır Ol',
      body ?? '',
      NotificationDetails(
        android: AndroidNotificationDetails(
          message.data['kind'] == 'PRACTICE_REMINDER' ? 'daily_study_v2' : _androidChannel.id,
          _androidChannel.name,
          channelDescription: _androidChannel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: 'izi_mono',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }
}
