import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_segmented_tabs.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/saved/saved_controller.dart';
import 'package:hazirol_mobile/modules/saved/saved_models.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';

class SavedView extends GetView<SavedController> {
  const SavedView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('saved_title'.tr),
        leading: AppBackButton(
              onPressed: Get.back,
            ),
        actions: [
          Obx(
            () => IconButton(
              icon: Icon(
                controller.isSearchOpen.value
                    ? AppIcons.close
                    : AppIcons.search,
              ),
              onPressed: controller.toggleSearch,
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Obx(() {
            if (!controller.isSearchOpen.value) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                0,
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
              ),
              child: TextField(
                autofocus: true,
                onChanged: controller.onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'saved_search_hint'.tr,
                  prefixIcon: const Icon(AppIcons.search),
                  filled: true,
                  fillColor:
                      isDark ? AppColors.darkInput : AppColors.lightInput,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                ),
              ),
            );
          }),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.xs,
              AppSpacing.screenHorizontal,
              AppSpacing.md,
            ),
            child: Obx(
              () => AppSegmentedTabs(
                labels: controller.tabLabels,
                selectedIndex: controller.selectedCategoryIndex.value,
                onChanged: controller.setCategoryIndex,
              ),
            ),
          ),
          Expanded(
            child: PageView(
              controller: controller.pageController,
              onPageChanged: controller.onPageChanged,
              children: SavedCategory.values
                  .map((category) => _SavedCategoryPage(category: category))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _SavedCategoryPage extends GetView<SavedController> {
  final SavedCategory category;

  const _SavedCategoryPage({required this.category});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      controller.searchQuery.value;
      final filtered = controller.itemsFor(category);

      if (filtered.isEmpty) {
        return _EmptyState(isDark: isDark);
      }

      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          0,
          AppSpacing.screenHorizontal,
          AppSpacing.xxl,
        ),
        itemCount: filtered.length,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          final item = filtered[index];
          return _SavedItemCard(
            item: item,
            onTap: () => controller.onItemTap(item),
            onUnsave: () => controller.unsave(item),
          );
        },
      );
    });
  }
}

class _SavedItemCard extends StatelessWidget {
  final SavedItem item;
  final VoidCallback onTap;
  final VoidCallback onUnsave;

  const _SavedItemCard({
    required this.item,
    required this.onTap,
    required this.onUnsave,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return PremiumCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.accentFillStrong(item.accent, isDark),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Icon(
              item.icon,
              color: _iconColor(item.accent),
              size: 24,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary(isDark),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          IconButton(
            onPressed: onUnsave,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              AppIcons.bookmark,
              color: isDark ? AppColors.primaryLight : AppColors.primaryDark,
            ),
            tooltip: 'saved_unsave'.tr,
          ),
        ],
      ),
    );
  }

  Color _iconColor(Color accent) {
    if (accent == AppColors.sage || accent == AppColors.sky) {
      return AppColors.primaryDark;
    }
    if (accent == AppColors.peach) return AppColors.secondaryDark;
    if (accent == AppColors.lavender) return const Color(0xFF6B5CE0);
    if (accent == AppColors.rose) return AppColors.error;
    return AppColors.primary;
  }
}

class _EmptyState extends StatelessWidget {
  final bool isDark;

  const _EmptyState({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              AppIcons.bookmarkOutline,
              size: 56,
              color: AppColors.primary.withValues(alpha: 0.75),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'saved_empty_title'.tr,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'saved_empty_desc'.tr,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary(isDark)),
            ),
          ],
        ),
      ),
    );
  }
}
