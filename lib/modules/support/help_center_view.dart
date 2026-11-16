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
import 'package:hazirol_mobile/data/models/support_models.dart';
import 'package:hazirol_mobile/modules/support/help_center_controller.dart';
import 'package:hazirol_mobile/modules/support/widgets/new_support_message_sheet.dart';

class HelpCenterView extends GetView<HelpCenterController> {
  const HelpCenterView({super.key});

  static final _placeholders = List.generate(
    4,
    (i) => SupportMessage(
      id: 'skeleton_$i',
      subject: 'Mövzu yüklənir',
      message: 'Müraciət mətni burada göstəriləcək, bir az gözləyin.',
      status: 'NEW',
      receivedAt: DateTime.now(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('settings_help_center'.tr),
        leading: AppBackButton(onPressed: Get.back),
        actions: [
          IconButton(
            tooltip: 'help_new_message_title'.tr,
            icon: const Icon(AppIcons.add),
            onPressed: showNewSupportMessageSheet,
          ),
        ],
      ),
      body: AppRefreshIndicator(
        onRefresh: controller.loadMessages,
        child: Obx(() {
          final loading =
              controller.messagesLoading.value && controller.messages.isEmpty;
          final items =
              loading ? _placeholders : controller.messages.toList();

          if (!loading && items.isEmpty) {
            final error = controller.messagesError.value;
            return AppEmptyState(
              icon: AppIcons.help,
              title: error == null
                  ? 'help_my_messages_empty_title'.tr
                  : 'error_generic'.tr,
              message: error ?? 'help_my_messages_empty'.tr,
              actionLabel:
                  error == null ? 'help_new_message_title'.tr : 'retry'.tr,
              onAction: error == null
                  ? showNewSupportMessageSheet
                  : controller.loadMessages,
            );
          }

          return AppSkeletonizer(
            enabled: loading,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
                AppSpacing.screenHorizontal,
                AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
              ),
              itemCount: items.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.sm),
              itemBuilder: (_, i) => _MessageCard(message: items[i]),
            ),
          );
        }),
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.message});

  final SupportMessage message;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final secondary = AppColors.textSecondary(isDark);
    final answer = message.answer?.trim() ?? '';
    final (statusLabel, statusColor) = switch (message.status) {
      'ANSWERED' => ('help_status_answered'.tr, AppColors.primary),
      'CLOSED' => ('help_status_closed'.tr, secondary),
      _ => ('help_status_new'.tr, AppColors.secondaryDark),
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(
          color: AppColors.border(isDark).withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  message.subject?.isNotEmpty == true
                      ? message.subject!
                      : 'help_message_no_subject'.tr,
                  style: textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusLabel,
                  style: textTheme.labelSmall?.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            message.message,
            style: textTheme.bodyMedium?.copyWith(height: 1.4),
          ),
          if (message.receivedAt != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              RelativeTime.format(message.receivedAt!),
              style: textTheme.labelSmall?.copyWith(color: secondary),
            ),
          ],
          if (answer.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm + 4),
              decoration: BoxDecoration(
                color:
                    AppColors.primary.withValues(alpha: isDark ? 0.14 : 0.07),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'help_message_answer'.tr,
                    style: textTheme.labelLarge?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  SelectableText(
                    answer,
                    style: textTheme.bodyMedium?.copyWith(height: 1.4),
                  ),
                  if (message.answeredAt != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      RelativeTime.format(message.answeredAt!),
                      style: textTheme.labelSmall?.copyWith(color: secondary),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
