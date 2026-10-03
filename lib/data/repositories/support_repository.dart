import 'package:hazirol_mobile/core/constants/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/data/models/json_read.dart';
import 'package:hazirol_mobile/data/models/support_models.dart';

/// Support, notifications and devices.
class SupportRepository {
  SupportRepository(this._client);

  final ApiClient _client;

  Future<List<FaqItem>> getFaqs({String? category}) async {
    final list = await _client.getList(
      ApiConstants.faqs,
      query: {if (category != null) 'category': category},
    );
    return jList(list, FaqItem.fromJson)
      ..sort((a, b) => a.ordinal.compareTo(b.ordinal));
  }

  /// [type]: TERMS | PRIVACY
  Future<LegalPage?> getLegal(String type) async {
    final json = await _client.get(ApiConstants.legal(type));
    return json == null ? null : LegalPage.fromJson(json);
  }

  Future<List<SupportMessage>> getMyMessages() async {
    final list =
        await _client.getList(ApiConstants.supportMessages, auth: true);
    return jList(list, SupportMessage.fromJson);
  }

  Future<void> sendMessage({
    required String message,
    String? subject,
    String? name,
    String? email,
  }) async {
    await _client.post(
      ApiConstants.supportMessages,
      auth: true,
      body: {
        'message': message,
        if (subject != null) 'subject': subject,
        if (name != null) 'name': name,
        if (email != null) 'email': email,
      },
    );
  }

  Future<void> contactUs({
    required String message,
    String? subject,
    String? name,
    String? email,
  }) async {
    await _client.post(
      ApiConstants.contactUs,
      body: {
        'message': message,
        if (subject != null) 'subject': subject,
        if (name != null) 'name': name,
        if (email != null) 'email': email,
      },
    );
  }

  Future<List<InboxNotification>> getNotifications({
    int page = 0,
    int size = 50,
  }) async {
    final list = await _client.getList(
      ApiConstants.notifications,
      auth: true,
      query: {'page': '$page', 'size': '$size'},
    );
    return jList(list, InboxNotification.fromJson);
  }

  Future<NotificationPreferences> getNotificationPreferences() async {
    final json =
        await _client.get(ApiConstants.notificationPreferences, auth: true);
    return json == null
        ? const NotificationPreferences()
        : NotificationPreferences.fromJson(json);
  }

  Future<NotificationPreferences> updateNotificationPreferences(
    NotificationPreferences prefs,
  ) async {
    final json = await _client.put(
      ApiConstants.notificationPreferences,
      auth: true,
      body: prefs.toJson(),
    );
    return json == null ? prefs : NotificationPreferences.fromJson(json);
  }

  /// [platform]: IOS | ANDROID
  Future<void> registerPushToken({
    required String token,
    required String platform,
    String? locale,
  }) async {
    await _client.post(
      ApiConstants.pushTokens,
      auth: true,
      body: {
        'token': token,
        'platform': platform,
        if (locale != null) 'locale': locale,
      },
    );
  }

  Future<void> removePushToken(String token) async {
    await _client.delete(
      ApiConstants.pushTokens,
      auth: true,
      query: {'token': token},
    );
  }

  Future<UserDevices> getDevices({String? currentDeviceId}) async {
    final json = await _client.get(
      ApiConstants.devices,
      auth: true,
      headers: {if (currentDeviceId != null) 'X-Device-Id': currentDeviceId},
    );
    return json == null ? const UserDevices() : UserDevices.fromJson(json);
  }

  /// [platform]: ANDROID | IOS | WEB
  Future<UserDevices> registerDevice({
    required String deviceId,
    String? platform,
    String? name,
  }) async {
    final json = await _client.post(
      ApiConstants.devices,
      auth: true,
      body: {
        'deviceId': deviceId,
        if (platform != null) 'platform': platform,
        if (name != null) 'name': name,
      },
    );
    return json == null ? const UserDevices() : UserDevices.fromJson(json);
  }

  Future<UserDevices> removeDevice(String id, {String? currentDeviceId}) async {
    final json = await _client.delete(
      ApiConstants.device(id),
      auth: true,
      headers: {if (currentDeviceId != null) 'X-Device-Id': currentDeviceId},
    );
    return json == null ? const UserDevices() : UserDevices.fromJson(json);
  }
}
