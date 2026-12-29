import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:url_launcher/url_launcher.dart';

Uri subscriptionUri(String? raw, TargetPlatform platform) {
  final apple = Uri.https('apps.apple.com', '/account/subscriptions');
  final google = Uri.https('play.google.com', '/store/account/subscriptions');
  final uri = Uri.tryParse(raw ?? '');
  if (uri != null &&
      uri.scheme == 'https' &&
      uri.userInfo.isEmpty &&
      !uri.hasPort &&
      !uri.hasFragment &&
      ((uri.host == apple.host && uri.path == apple.path) ||
          (uri.host == google.host && uri.path == google.path))) {
    return uri;
  }
  return platform == TargetPlatform.android ? google : apple;
}

Future<void> showSubscriptionNotice(
    BuildContext context, String message, String? url) {
  final uri = subscriptionUri(url, Theme.of(context).platform);
  return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
            scrollable: true,
            title: const Text('Abunəliyi idarə et'),
            content: Text(message),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Bağla')),
              TextButton(
                child: Text(uri.host == 'play.google.com'
                    ? 'Google Play'
                    : 'App Store'),
                onPressed: () async {
                  try {
                    if (await launchUrl(uri,
                        mode: LaunchMode.externalApplication)) {
                      return;
                    }
                  } catch (_) {}
                  if (ctx.mounted) {
                    showIziNotice(ctx,
                        'Mağazanı açmaq alınmadı. Abunəliklər bölməsini yoxla.');
                  }
                },
              ),
            ],
          ));
}
