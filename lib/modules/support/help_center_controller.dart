import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/support_models.dart';
import 'package:hazirol_mobile/data/repositories/support_repository.dart';
import 'package:hazirol_mobile/app/routes/auth_navigation.dart';
import 'package:hazirol_mobile/services/auth_service.dart';

class HelpCenterController extends GetxController {
  static const subjectMaxLength = 200;
  static const messageMaxLength = 5000;

  final SupportRepository _support = Get.find<SupportRepository>();
  final AuthService _auth = Get.find<AuthService>();

  final formKey = GlobalKey<FormState>();
  final subjectController = TextEditingController();
  final messageController = TextEditingController();

  final messages = <SupportMessage>[].obs;
  final messagesLoading = true.obs;
  final messagesError = RxnString();
  final isSending = false.obs;

  @override
  void onInit() {
    super.onInit();
    if (!_auth.hasAccount) {
      messagesLoading.value = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Get.back();
        AuthNavigation.toLogin();
      });
      return;
    }
    loadMessages();
  }

  @override
  void onClose() {
    subjectController.dispose();
    messageController.dispose();
    super.onClose();
  }

  Future<void> loadMessages() async {
    if (!_auth.hasAccount) return;
    messagesLoading.value = true;
    messagesError.value = null;
    try {
      final list = await _support.getMyMessages();
      list.sort((a, b) {
        final at = a.receivedAt, bt = b.receivedAt;
        if (at == null || bt == null) return 0;
        return bt.compareTo(at);
      });
      messages.assignAll(list);
    } on ApiException catch (e) {
      messagesError.value = e.message;
    } catch (_) {
      messagesError.value = 'error_generic'.tr;
    } finally {
      messagesLoading.value = false;
    }
  }

  Future<bool> send() async {
    if (!_auth.hasAccount || isSending.value) return false;
    if (!(formKey.currentState?.validate() ?? false)) return false;

    final subject = subjectController.text.trim();
    final message = messageController.text.trim();
    isSending.value = true;
    try {
      await _support.sendMessage(
        subject: subject.isEmpty ? null : subject,
        message: message,
      );
      subjectController.clear();
      messageController.clear();
      SnackbarHelper.showSuccess('help_contact_sent'.tr);
      await loadMessages();
      return true;
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
      return false;
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
      return false;
    } finally {
      isSending.value = false;
    }
  }
}
