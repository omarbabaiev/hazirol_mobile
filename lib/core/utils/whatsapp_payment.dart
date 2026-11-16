import 'package:get/get.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:url_launcher/url_launcher.dart';

/// Temporary checkout via WhatsApp until App Store / Play Billing ships.
abstract class WhatsAppPayment {
  static const phoneE164 = '994553485137';

  static Future<void> openPurchase({
    required String productLabel,
    String? priceLabel,
  }) async {
    final user = Get.isRegistered<AuthService>()
        ? Get.find<AuthService>().currentUser
        : null;
    final name = user?.name.trim();
    final email = user?.email.trim();

    final buffer = StringBuffer('Salam! Hazırol abunəlik almaq istəyirəm.\n');
    buffer.writeln('Plan: $productLabel');
    if (priceLabel != null && priceLabel.trim().isNotEmpty) {
      buffer.writeln('Qiymət: ${priceLabel.trim()}');
    }
    if (name != null && name.isNotEmpty) {
      buffer.writeln('Ad: $name');
    }
    if (email != null && email.isNotEmpty) {
      buffer.writeln('Email: $email');
    }

    final uri = Uri.https('wa.me', '/$phoneE164', {
      'text': buffer.toString().trim(),
    });

    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) {
        SnackbarHelper.showError('store_whatsapp_error'.tr);
      }
    } catch (_) {
      SnackbarHelper.showError('store_whatsapp_error'.tr);
    }
  }
}
