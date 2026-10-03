import 'package:get/get.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/support_models.dart';
import 'package:hazirol_mobile/data/repositories/support_repository.dart';

class LegalController extends GetxController {
  final SupportRepository _support = Get.find<SupportRepository>();

  /// TERMS | PRIVACY
  late final String type;

  final page = Rxn<LegalPage>();
  final isLoading = true.obs;
  final notFound = false.obs;
  final error = RxnString();

  String get fallbackTitle =>
      type == 'PRIVACY' ? 'settings_privacy_policy'.tr : 'settings_terms'.tr;

  @override
  void onInit() {
    super.onInit();
    final arg = Get.arguments;
    type = arg == 'PRIVACY' ? 'PRIVACY' : 'TERMS';
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    error.value = null;
    notFound.value = false;
    try {
      final result = await _support.getLegal(type);
      page.value = result;
      notFound.value = result == null || result.content.trim().isEmpty;
    } on ApiException catch (e) {
      if (e.status == 404) {
        notFound.value = true;
      } else {
        error.value = e.message;
      }
    } catch (_) {
      error.value = 'error_generic'.tr;
    } finally {
      isLoading.value = false;
    }
  }
}
