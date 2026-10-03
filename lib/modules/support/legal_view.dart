import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/relative_time.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/modules/support/legal_controller.dart';

class LegalView extends GetView<LegalController> {
  const LegalView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(controller.fallbackTitle),
        leading: AppBackButton(onPressed: Get.back),
      ),
      body: AppRefreshIndicator(
        onRefresh: controller.load,
        child: Obx(() {
          final page = controller.page.value;
          if (controller.isLoading.value && page == null) {
            return const _LegalSkeleton();
          }
          if (controller.notFound.value || page == null) {
            final error = controller.error.value;
            return AppEmptyState(
              icon: AppIcons.document,
              title:
                  error == null ? 'legal_not_published'.tr : 'error_generic'.tr,
              message: error ?? 'legal_not_published_message'.tr,
              actionLabel: error == null ? null : 'retry'.tr,
              onAction: error == null ? null : controller.load,
            );
          }
          return _LegalContent(
            title: page.title.trim().isEmpty
                ? controller.fallbackTitle
                : page.title.trim(),
            content: page.content,
            publishedAt: page.publishedAt,
          );
        }),
      ),
    );
  }
}

class _LegalSkeleton extends StatelessWidget {
  const _LegalSkeleton();

  @override
  Widget build(BuildContext context) {
    return AppSkeletonizer(
      enabled: true,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
        children: [
          Text(
            'İstifadə qaydaları başlığı',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < 8; i++)
            const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(
                'Sənədin mətni yüklənir, zəhmət olmasa bir az gözləyin. '
                'Bu sətir yalnız yer tutucudur.',
              ),
            ),
        ],
      ),
    );
  }
}

class _LegalContent extends StatelessWidget {
  const _LegalContent({
    required this.title,
    required this.content,
    this.publishedAt,
  });

  final String title;
  final String content;
  final DateTime? publishedAt;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final body = textTheme.bodyMedium?.copyWith(height: 1.55);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.sm,
        AppSpacing.screenHorizontal,
        AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        SelectableText(
          title,
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        if (publishedAt != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'legal_updated_at'
                .trParams({'date': RelativeTime.date(publishedAt!)}),
            style: textTheme.bodySmall
                ?.copyWith(color: AppColors.textSecondary(isDark)),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        SelectableText.rich(
          TextSpan(style: body, children: _spans(content, textTheme)),
        ),
      ],
    );
  }

  /// Light markdown / HTML cleanup: headings become bold, lists get bullets,
  /// tags and emphasis markers are stripped.
  static List<TextSpan> _spans(String raw, TextTheme textTheme) {
    var text = raw.replaceAll('\r\n', '\n');
    text = text
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</(p|div|h[1-6])>', caseSensitive: false), '\n\n')
        .replaceAllMapped(
          RegExp(r'<h([1-6])[^>]*>', caseSensitive: false),
          (m) => '${'#' * int.parse(m[1]!)} ',
        )
        .replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '\n- ')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'");

    final spans = <TextSpan>[];
    var blankRun = 0;
    for (final rawLine in text.split('\n')) {
      var line = rawLine.trimRight();
      if (line.trim().isEmpty) {
        blankRun++;
        if (blankRun == 1 && spans.isNotEmpty) {
          spans.add(const TextSpan(text: '\n'));
        }
        continue;
      }
      blankRun = 0;

      final heading = RegExp(r'^\s*(#{1,6})\s+(.*)$').firstMatch(line);
      if (heading != null) {
        final level = heading[1]!.length;
        spans.add(TextSpan(
          text: '${_stripInline(heading[2]!)}\n',
          style: (level <= 2 ? textTheme.titleMedium : textTheme.titleSmall)
              ?.copyWith(fontWeight: FontWeight.w800, height: 1.6),
        ));
        continue;
      }

      final bullet = RegExp(r'^\s*[-*+]\s+(.*)$').firstMatch(line);
      if (bullet != null) line = '•  ${bullet[1]}';
      spans.add(TextSpan(text: '${_stripInline(line)}\n'));
    }
    return spans;
  }

  static String _stripInline(String line) => line
      .replaceAllMapped(RegExp(r'\*\*(.+?)\*\*'), (m) => m[1]!)
      .replaceAllMapped(RegExp(r'__(.+?)__'), (m) => m[1]!)
      .replaceAllMapped(
          RegExp(r'\[([^\]]+)\]\(([^)]+)\)'), (m) => '${m[1]} (${m[2]})')
      .replaceAll('`', '');
}
