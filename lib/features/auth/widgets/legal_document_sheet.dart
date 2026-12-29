import 'package:flutter/material.dart';
import 'package:hazirol_mobile/data/api/api_extras_repository.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the published legal document on the website, falling back to
/// `GET /api/v1/public/support/legal/{type}` when external launch is unavailable.
Future<void> showLegalDocumentSheet(
  BuildContext context, {
  required String type,
  required String title,
  ApiExtrasRepository? extras,
}) async {
  final path = switch (type) {
    'TERMS' => '/terms-and-conditions',
    'PRIVACY' => '/privacy-policy',
    _ => throw ArgumentError.value(type, 'type', 'Unknown legal document'),
  };
  try {
    final opened = await launchUrl(
      Uri.https('hazirol.az', path),
      mode: LaunchMode.externalApplication,
    );
    if (opened) return;
  } catch (_) {
    // Fall back to the API legal document endpoint when the platform cannot open a URL.
  }
  if (extras != null && context.mounted) {
    try {
      final page = await extras.fetchLegalPage(type);
      final content = page?['content']?.toString().trim() ?? '';
      if (content.isNotEmpty && context.mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            scrollable: true,
            title: Text(page?['title']?.toString().trim().isNotEmpty == true
                ? page!['title'].toString().trim()
                : title),
            content: Text(content),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Bağla'),
              ),
            ],
          ),
        );
        return;
      }
    } catch (_) {
      // Show the standard error message below if API fallback also fails.
    }
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$title açıla bilmədi. Yenidən cəhd et.')),
    );
  }
}
