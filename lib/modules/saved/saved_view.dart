import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/widgets/app_bottom_sheet.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_loading_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_segmented_tabs.dart';
import 'package:hazirol_mobile/data/models/content_models.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/saved/saved_controller.dart';
import 'package:hazirol_mobile/modules/saved/saved_models.dart';
import 'package:hazirol_mobile/modules/store/paywall_sheet.dart';
import 'package:hazirol_mobile/modules/subjects/widgets/subjects_login_prompt.dart';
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
      body: controller.requiresLogin
          ? SubjectsLoginPrompt(onLogin: controller.openLogin)
          : Column(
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
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusMd),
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
                        .map((category) =>
                            _SavedCategoryPage(category: category))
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
        if (controller.isLoading.value) {
          return const Center(child: AppLoadingIndicator());
        }
        return AppRefreshIndicator(
          onRefresh: controller.loadSaved,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                height: constraints.maxHeight,
                child: _EmptyState(isDark: isDark),
              ),
            ),
          ),
        );
      }

      return AppRefreshIndicator(
        onRefresh: controller.loadSaved,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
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
              category: category,
              subtitle: controller.subtitleFor(item),
              onTap: () => item.type == SavedTypes.question
                  ? _showQuestionSheet(item)
                  : controller.startQuiz(item),
              onUnsave: () => controller.unsave(item),
            );
          },
        ),
      );
    });
  }

  void _showQuestionSheet(ContentSavedItem item) {
    showAppSheet<void>(builder: (_) => _SavedQuestionSheet(item: item));
  }
}

class _SavedQuestionSheet extends StatelessWidget {
  final ContentSavedItem item;

  const _SavedQuestionSheet({required this.item});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final explanation = item.explanation?.trim() ?? '';

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusXl),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.md,
            AppSpacing.screenHorizontal,
            AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border(isDark),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                item.title,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final option in item.options)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _OptionRow(
                    label: option.label,
                    text: option.text,
                    correct: option.label == item.correctLabel,
                    isDark: isDark,
                  ),
                ),
              if (item.correctLabel != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'saved_correct_answer'.trParams({
                    'label': item.correctLabel!,
                  }),
                  style: textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
              if (explanation.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  'saved_explanation'.tr,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  explanation,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary(isDark),
                    height: 1.4,
                  ),
                ),
              ] else if (item.paywall != null && !item.paywall!.allowed) ...[
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  onPressed: () {
                    Get.back();
                    showPaywallSheet(
                      reason: PaywallReason.explanationLocked,
                      decision: item.paywall,
                    );
                  },
                  icon: const Icon(AppIcons.lock, size: 18),
                  label: Text('saved_explanation_locked'.tr),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: Get.back,
                child: Text('close'.tr),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  final String label;
  final String text;
  final bool correct;
  final bool isDark;

  const _OptionRow({
    required this.label,
    required this.text,
    required this.correct,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      decoration: BoxDecoration(
        color: correct
            ? AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.1)
            : AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(
          color: correct ? AppColors.primary : AppColors.border(isDark),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label.',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: correct ? AppColors.primary : null,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(text)),
          if (correct)
            const Icon(AppIcons.check, size: 18, color: AppColors.primary),
        ],
      ),
    );
  }
}

class _SavedItemCard extends StatelessWidget {
  final ContentSavedItem item;
  final SavedCategory category;
  final String subtitle;
  final VoidCallback onTap;
  final VoidCallback onUnsave;

  const _SavedItemCard({
    required this.item,
    required this.category,
    required this.subtitle,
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
              color: AppColors.accentFillStrong(category.accent, isDark),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Icon(
              category.icon,
              color: _iconColor(category.accent),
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
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary(isDark),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          IconButton(
            onPressed: onUnsave,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              AppIcons.bookmarkFilled,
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
