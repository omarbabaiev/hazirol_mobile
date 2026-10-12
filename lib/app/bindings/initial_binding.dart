import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/auth_navigation.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/theme/theme_controller.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/billing_repository.dart';
import 'package:hazirol_mobile/data/repositories/catalog_repository.dart';
import 'package:hazirol_mobile/data/repositories/content_repository.dart';
import 'package:hazirol_mobile/data/repositories/exam_repository.dart';
import 'package:hazirol_mobile/data/repositories/gamification_repository.dart';
import 'package:hazirol_mobile/data/repositories/mobile_repository.dart';
import 'package:hazirol_mobile/data/repositories/progress_repository.dart';
import 'package:hazirol_mobile/data/repositories/support_repository.dart';
import 'package:hazirol_mobile/data/repositories/track_repository.dart';
import 'package:hazirol_mobile/data/repositories/file_storage_repository.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/avatar_service.dart';
import 'package:hazirol_mobile/services/catalog_service.dart';
import 'package:hazirol_mobile/services/home_service.dart';
import 'package:hazirol_mobile/services/me_sync_service.dart';
import 'package:hazirol_mobile/services/mistakes_service.dart';
import 'package:hazirol_mobile/services/notifications_service.dart';
import 'package:hazirol_mobile/services/prep_profile_service.dart';
import 'package:hazirol_mobile/services/push_notification_service.dart';
import 'package:hazirol_mobile/services/saved_service.dart';
import 'package:hazirol_mobile/services/storage_service.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';
import 'package:hazirol_mobile/services/track_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    final storage = Get.put(StorageService(), permanent: true);

    final apiClient = Get.put(
      ApiClient(
        tokenProvider: () => storage.read<String>(StorageKeys.authToken),
        trackIdProvider: () => storage.read<String>(StorageKeys.activeTrackId),
      ),
      permanent: true,
    );

    final authRepo = Get.put(AuthRepository(apiClient), permanent: true);
    final catalogRepo = Get.put(CatalogRepository(apiClient), permanent: true);
    final examRepo = Get.put(ExamRepository(apiClient), permanent: true);
    final progressRepo =
        Get.put(ProgressRepository(apiClient), permanent: true);
    final gamificationRepo =
        Get.put(GamificationRepository(apiClient), permanent: true);
    final billingRepo = Get.put(BillingRepository(apiClient), permanent: true);
    final contentRepo = Get.put(ContentRepository(apiClient), permanent: true);
    final mobileRepo = Get.put(MobileRepository(apiClient), permanent: true);
    Get.put(SupportRepository(apiClient), permanent: true);

    final auth = Get.put(AuthService(storage, authRepo), permanent: true);
    final fileRepo = Get.put(FileStorageRepository(apiClient), permanent: true);
    Get.put(AvatarService(auth, fileRepo), permanent: true);

    apiClient.tokenRefresher = () async {
      try {
        await auth.refreshAccessToken();
        return true;
      } on ApiException catch (e) {
        if (e.status == null) rethrow;
        return false;
      }
    };
    apiClient.onSessionExpired = () {
      auth.clearLocalSession();
      if (Get.currentRoute != AppRoutes.login) {
        AuthNavigation.toLogin(clearStack: true);
      }
    };
    apiClient.onSessionReplaced = () {
      auth.clearLocalSession();
      if (Get.currentRoute != AppRoutes.login) {
        AuthNavigation.toLogin(clearStack: true);
      }
      SnackbarHelper.showError('session_replaced'.tr);
    };

    Get.put(CatalogService(catalogRepo, auth), permanent: true);
    Get.put(
      TrackService(
        storage,
        auth,
        Get.put(TrackRepository(apiClient), permanent: true),
        catalogRepo,
      ),
      permanent: true,
    );
    Get.put(
      UserProgressService(
        storage,
        auth,
        gamificationRepo,
        progressRepo,
        examRepo,
      ),
      permanent: true,
    );
    Get.put(PrepProfileService(storage, auth, progressRepo), permanent: true);
    Get.put(SubscriptionService(auth, billingRepo), permanent: true);
    Get.put(MistakesService(auth, examRepo), permanent: true);
    Get.put(HomeService(auth, mobileRepo, progressRepo), permanent: true);
    Get.put(SavedService(auth, contentRepo), permanent: true);
    Get.put(
      NotificationsService(storage, auth, Get.find<SupportRepository>()),
      permanent: true,
    );
    Get.put(
      PushNotificationService(auth, storage, Get.find<SupportRepository>()),
      permanent: true,
    );
    Get.put(createMeSyncService(), permanent: true);
    Get.put(ThemeController(), permanent: true);
  }
}
