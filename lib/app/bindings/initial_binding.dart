import 'package:get/get.dart';
import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/theme/theme_controller.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/mistakes_service.dart';
import 'package:hazirol_mobile/services/prep_profile_service.dart';
import 'package:hazirol_mobile/services/storage_service.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(StorageService(), permanent: true);

    final storage = Get.find<StorageService>();
    final apiClient = ApiClient(
      tokenProvider: () => storage.read<String>(StorageKeys.authToken),
    );
    Get.put(apiClient, permanent: true);
    Get.put(AuthRepository(apiClient), permanent: true);
    Get.put(
      AuthService(storage, Get.find<AuthRepository>()),
      permanent: true,
    );
    Get.put(
      UserProgressService(Get.find<StorageService>()),
      permanent: true,
    );
    Get.put(
      PrepProfileService(Get.find<StorageService>()),
      permanent: true,
    );
    Get.put(
      SubscriptionService(Get.find<StorageService>()),
      permanent: true,
    );
    Get.put(
      MistakesService(Get.find<StorageService>()),
      permanent: true,
    );
    Get.put(ThemeController(), permanent: true);
  }
}
