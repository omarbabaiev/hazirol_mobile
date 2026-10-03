import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/support_models.dart';
import 'package:hazirol_mobile/data/repositories/support_repository.dart';
import 'package:hazirol_mobile/services/auth_service.dart';

class HelpCenterController extends GetxController {
  static const subjectMaxLength = 200;
  static const messageMaxLength = 5000;

  final SupportRepository _support = Get.find<SupportRepository>();
  final AuthService _auth = Get.find<AuthService>();

  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final subjectController = TextEditingController();
  final messageController = TextEditingController();

  final faqs = <FaqItem>[].obs;
  final faqsLoading = true.obs;
  final faqsError = RxnString();

  final messages = <SupportMessage>[].obs;
  final messagesLoading = false.obs;

  final isSending = false.obs;

  bool get isGuest => !_auth.hasAccount;

  /// FAQ items grouped by `category`, keeping backend ordinal order.
  Map<String, List<FaqItem>> get groupedFaqs {
    final map = <String, List<FaqItem>>{};
    for (final item in faqs) {
      map.putIfAbsent(item.category, () => []).add(item);
    }
    return map;
  }

  @override
  void onInit() {
    super.onInit();
    refreshAll();
  }

  @override
  void onClose() {
    nameController.dispose();
    emailController.dispose();
    subjectController.dispose();
    messageController.dispose();
    super.onClose();
  }

  Future<void> refreshAll() => Future.wait([loadFaqs(), loadMessages()]);

  Future<void> loadFaqs() async {
    faqsLoading.value = true;
    faqsError.value = null;
    try {
      faqs.assignAll(await _support.getFaqs());
    } on ApiException catch (e) {
      faqsError.value = e.message;
    } catch (_) {
      faqsError.value = 'error_generic'.tr;
    } finally {
      faqsLoading.value = false;
    }
  }

  Future<void> loadMessages() async {
    if (isGuest) return;
    messagesLoading.value = true;
    try {
      final list = await _support.getMyMessages();
      list.sort((a, b) {
        final at = a.receivedAt, bt = b.receivedAt;
        if (at == null || bt == null) return 0;
        return bt.compareTo(at);
      });
      messages.assignAll(list);
    } catch (_) {
      // Keep the last loaded list.
    } finally {
      messagesLoading.value = false;
    }
  }

  Future<void> send() async {
    if (isSending.value) return;
    if (!(formKey.currentState?.validate() ?? false)) return;

    final subject = subjectController.text.trim();
    final message = messageController.text.trim();
    isSending.value = true;
    try {
      if (isGuest) {
        await _support.contactUs(
          name: nameController.text.trim(),
          email: emailController.text.trim(),
          subject: subject.isEmpty ? null : subject,
          message: message,
        );
      } else {
        await _support.sendMessage(
          subject: subject.isEmpty ? null : subject,
          message: message,
        );
      }
      subjectController.clear();
      messageController.clear();
      SnackbarHelper.showSuccess('help_contact_sent'.tr);
      await loadMessages();
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isSending.value = false;
    }
  }
}
