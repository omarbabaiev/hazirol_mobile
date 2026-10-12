import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/data/repositories/support_repository.dart';
import 'package:hazirol_mobile/firebase_options.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/storage_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
}

/// Registers FCM tokens with the backend and surfaces push notifications.
class PushNotificationService extends GetxService {
  PushNotificationService(this._auth, this._storage, this._support);

  final AuthService _auth;
  final StorageService _storage;
  final SupportRepository _support;

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  static const _androidChannel = AndroidNotificationChannel(
    'hazirol_push',
    'Hazırol bildirişlər',
    description: 'Backend push bildirişləri',
    importance: Importance.high,
  );

  bool _initialized = false;

  Future<PushNotificationService> init() async {
    if (_initialized || kIsWeb) return this;
    _initialized = true;

    await _initLocalNotifications();
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      return this;
    }

    FirebaseMessaging.onMessage.listen(_showForeground);
    FirebaseMessaging.onMessageOpenedApp.listen(_onOpened);
    _messaging.onTokenRefresh.listen((token) {
      _persistAndRegister(token);
    });

    final initial = await _messaging.getInitialMessage();
    if (initial != null) _onOpened(initial);

    if (_auth.hasAccount) {
      await syncToken();
    }
    return this;
  }

  Future<void> syncToken() async {
    if (!_auth.hasAccount || kIsWeb) return;
    try {
      final token = await _messaging.getToken();
      if (token == null || token.isEmpty) return;
      await _persistAndRegister(token);
    } catch (_) {}
  }

  Future<void> unregister() async {
    if (kIsWeb) return;
    final token = _storage.read<String>(StorageKeys.fcmToken);
    if (token == null || token.isEmpty) return;
    try {
      if (_auth.hasAccount || _auth.token != null) {
        await _support.removePushToken(token);
      }
    } catch (_) {}
    await _storage.remove(StorageKeys.fcmToken);
  }

  Future<void> _persistAndRegister(String token) async {
    if (!_auth.hasAccount) return;
    final previous = _storage.read<String>(StorageKeys.fcmToken);
    await _storage.write(StorageKeys.fcmToken, token);
    try {
      await _support.registerPushToken(
        token: token,
        platform: Platform.isIOS ? 'IOS' : 'ANDROID',
        locale: 'az',
      );
    } catch (_) {
      if (previous != null) {
        await _storage.write(StorageKeys.fcmToken, previous);
      } else {
        await _storage.remove(StorageKeys.fcmToken);
      }
    }
  }

  Future<void> _initLocalNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    await _local.initialize(
      settings: const InitializationSettings(android: androidInit, iOS: iosInit),
    );

    if (Platform.isAndroid) {
      final android = _local.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(_androidChannel);
      await android?.requestNotificationsPermission();
    }
  }

  Future<void> _showForeground(RemoteMessage message) async {
    final notification = message.notification;
    final title = notification?.title ?? message.data['title'] as String?;
    final body = notification?.body ?? message.data['body'] as String?;
    if (title == null && body == null) return;

    await _local.show(
      id: notification?.hashCode ?? message.hashCode,
      title: title ?? 'Hazırol',
      body: body ?? '',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _androidChannel.id,
          _androidChannel.name,
          channelDescription: _androidChannel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: message.data['type']?.toString(),
    );
  }

  void _onOpened(RemoteMessage message) {
    // Deep-link hooks can use message.data later.
  }
}
