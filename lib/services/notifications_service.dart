import 'package:get/get.dart';
import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/data/models/support_models.dart';
import 'package:hazirol_mobile/data/repositories/support_repository.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/storage_service.dart';

/// Inbox (`/notifications`), unread badge and notification preferences.
///
/// `InboxItemView` has no read flag, so "unread" means the newest item is
/// newer than the locally stored last-seen timestamp.
class NotificationsService extends GetxService {
  NotificationsService(this._storage, this._auth, this._support);

  final StorageService _storage;
  final AuthService _auth;
  final SupportRepository _support;

  final hasUnread = false.obs;
  final preferences = Rxn<NotificationPreferences>();

  bool get canUseRemote => _auth.hasAccount;

  DateTime? get _lastSeenAt {
    final raw = _storage.read<String>(StorageKeys.notificationsLastSeenAt);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  Future<List<InboxNotification>> load({int page = 0, int size = 20}) async {
    if (!canUseRemote) return const [];
    return _support.getNotifications(page: page, size: size);
  }

  /// Cheap unread check: fetches only the newest item.
  Future<void> refreshBadge() async {
    if (!canUseRemote) {
      hasUnread.value = false;
      return;
    }
    try {
      final latest = await _support.getNotifications(page: 0, size: 1);
      _applyNewest(latest.isEmpty ? null : latest.first.sentAt);
    } catch (_) {
      // Keep the current badge state.
    }
  }

  void _applyNewest(DateTime? newest) {
    final seen = _lastSeenAt;
    hasUnread.value = newest != null && (seen == null || newest.isAfter(seen));
  }

  Future<void> markSeen(DateTime? newest) async {
    hasUnread.value = false;
    final seen = _lastSeenAt;
    final value = newest ?? DateTime.now();
    if (seen != null && !value.isAfter(seen)) return;
    await _storage.write(
      StorageKeys.notificationsLastSeenAt,
      value.toUtc().toIso8601String(),
    );
  }

  Future<NotificationPreferences> loadPreferences() async {
    final prefs = await _support.getNotificationPreferences();
    _setPreferences(prefs);
    return prefs;
  }

  /// Optimistic update; reverts and rethrows on failure.
  Future<NotificationPreferences> updatePreferences(
    NotificationPreferences next,
  ) async {
    final previous = preferences.value;
    preferences.value = next;
    try {
      final saved = await _support.updateNotificationPreferences(next);
      _setPreferences(saved);
      return saved;
    } catch (_) {
      preferences.value = previous;
      rethrow;
    }
  }

  void _setPreferences(NotificationPreferences prefs) {
    preferences.value = prefs;
    _storage.write(StorageKeys.notificationsEnabled, prefs.anyEnabled);
  }

  Future<void> clear() async {
    hasUnread.value = false;
    preferences.value = null;
    await _storage.remove(StorageKeys.notificationsLastSeenAt);
  }
}
