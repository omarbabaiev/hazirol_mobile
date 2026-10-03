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
import 'package:hazirol_mobile/modules/notifications/notifications_controller.dart';
import 'package:hazirol_mobile/modules/notifications/widgets/notification_preferences_sheet.dart';

class NotificationsView extends GetView<NotificationsController> {
  const NotificationsView({super.key});

  static final _placeholders = List.generate(
    6,
    (i) => InboxNotification(
      id: 'skeleton_$i',
      title: 'Bildiriş başlığı yüklənir',
      body: 'Bildirişin mətni burada göstəriləcək, bir az gözləyin.',
      sentAt: DateTime.now(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('notifications'.tr),
        leading: AppBackButton(onPressed: Get.back),
        actions: [
          IconButton(
            tooltip: 'notif_prefs_title'.tr,
            icon: const Icon(AppIcons.settings),
            onPressed: showNotificationPreferencesSheet,
          ),
        ],
      ),
      body: AppRefreshIndicator(
        onRefresh: controller.refreshList,
        child: Obx(() {
          final loading =
              controller.isLoading.value && controller.items.isEmpty;
          final items = loading ? _placeholders : controller.items.toList();

          if (!loading && items.isEmpty) {
            final error = controller.error.value;
            return AppEmptyState(
              icon: AppIcons.notification,
              title:
                  error == null ? 'notif_empty_title'.tr : 'error_generic'.tr,
              message: error ?? 'notif_empty_message'.tr,
              actionLabel: error == null ? null : 'retry'.tr,
              onAction: error == null ? null : controller.refreshList,
            );
          }

          return AppSkeletonizer(
            enabled: loading,
            child: ListView.separated(
              controller: controller.scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
                AppSpacing.screenHorizontal,
                AppSpacing.xxl,
              ),
              itemCount: items.length + 1,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.sm),
              itemBuilder: (_, i) {
                if (i == items.length) {
                  return Obx(
                    () => controller.isLoadingMore.value
                        ? const Padding(
                            padding: EdgeInsets.all(AppSpacing.md),
                            child: Center(
                              child: CircularProgressIndicator.adaptive(),
                            ),
                          )
                        : const SizedBox.shrink(),
                  );
                }
                return _NotificationCard(item: items[i]);
              },
            ),
          );
        }),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item});

  final InboxNotification item;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final sentAt = item.sentAt;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border:
            Border.all(color: AppColors.border(isDark).withValues(alpha: 0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: isDark ? 0.16 : 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              AppIcons.notification,
              size: 20,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (item.body.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    item.body,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary(isDark),
                      height: 1.4,
                    ),
                  ),
                ],
                if (sentAt != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    RelativeTime.format(sentAt),
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.textSecondary(isDark),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
