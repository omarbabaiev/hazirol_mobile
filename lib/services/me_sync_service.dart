import 'package:get/get.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/avatar_service.dart';
import 'package:hazirol_mobile/services/catalog_service.dart';
import 'package:hazirol_mobile/services/home_service.dart';
import 'package:hazirol_mobile/services/mistakes_service.dart';
import 'package:hazirol_mobile/services/notifications_service.dart';
import 'package:hazirol_mobile/services/prep_profile_service.dart';
import 'package:hazirol_mobile/services/push_notification_service.dart';
import 'package:hazirol_mobile/services/saved_service.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';
import 'package:hazirol_mobile/services/track_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

/// Pulls account state after login / cold start (guest skipped).
class MeSyncService extends GetxService {
  MeSyncService(this._auth);

  final AuthService _auth;

  Future<void> syncAll() async {
    if (!_auth.hasAccount) return;

    try {
      await Get.find<TrackService>().refresh();
    } catch (_) {}

    final progress = Get.find<UserProgressService>();
    await progress.checkIn();

    await Future.wait([
      Get.find<CatalogService>().loadSubjects().then((_) {}, onError: (_) {}),
      Get.find<PrepProfileService>().syncRemote(),
      progress.syncRemote(),
      Get.find<SubscriptionService>().syncRemote(),
      Get.find<MistakesService>().syncRemote(),
      Get.find<HomeService>().refreshHome(),
      Get.find<SavedService>().syncIds(),
      Get.find<NotificationsService>().refreshBadge(),
      if (Get.isRegistered<PushNotificationService>())
        Get.find<PushNotificationService>().syncToken(),
    ]);
  }

  /// Clears cached remote state on logout.
  Future<void> clearAll() async {
    Get.find<TrackService>().clear();
    Get.find<CatalogService>().clear();
    await Get.find<UserProgressService>().reset();
    await Get.find<SubscriptionService>().reset();
    await Get.find<MistakesService>().clear();
    Get.find<HomeService>().clear();
    Get.find<SavedService>().clear();
    await Get.find<NotificationsService>().clear();
    Get.find<AvatarService>().clearCache();
  }
}

MeSyncService createMeSyncService() {
  return MeSyncService(Get.find<AuthService>());
}
