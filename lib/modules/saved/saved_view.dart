import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_bottom_sheet.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_segmented_tabs.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/data/models/content_models.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/saved/saved_controller.dart';
import 'package:hazirol_mobile/modules/saved/saved_models.dart';
import 'package:hazirol_mobile/modules/store/paywall_sheet.dart';
import 'package:hazirol_mobile/modules/subjects/widgets/subjects_login_prompt.dart';

class SavedView extends GetView<SavedController> {
  const SavedView({super.key});

  static final _placeholders = List.generate(
    5,
    (i) => ContentSavedItem(
      type: SavedTypes.question,
      targetId: 'placeholder_$i',
      title: 'Placeholder sual başlığı üçün nümunə mətn',
      subjectId: null,
      topicId: null,
      savedAt: DateTime(2026, 1, 12),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text('saved_title'.tr),
        leading: AppBackButton(onPressed: Get.back),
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontal,
                    AppSpacing.xs,
                    AppSpacing.screenHorizontal,
                    AppSpacing.sm,
                  ),
                  child: Obx(() {
                    final selected = controller.selectedCategoryIndex.value;
                    final counts = {
                      for (final c in SavedCategory.values)
                        c: controller.countFor(c),
                    };
                    return AppSegmentedTabs(
                      labels: controller.tabLabels,
                      selectedIndex: selected,
                      onChanged: controller.setCategoryIndex,
                      trailing: [
                        for (final category in SavedCategory.values)
                          _CountBadge(
                            count: counts[category] ?? 0,
                            selected: selected == category.index,
                            isDark: isDark,
                          ),
                      ],
                    );
                  }),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: Obx(() {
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
                          fillColor: isDark
                              ? AppColors.darkInput
                              : AppColors.lightInput,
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
                ),
                Expanded(
                  child: PageView(
                    controller: controller.pageController,
                    onPageChanged: controller.onPageChanged,
                    children: SavedCategory.values
                        .map(
                          (category) => _SavedCategoryPage(
                            category: category,
                            placeholders: _placeholders,
                          ),
                        )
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
  final List<ContentSavedItem> placeholders;

  const _SavedCategoryPage({
    required this.category,
    required this.placeholders,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      controller.searchQuery.value;
      final filtered = controller.itemsFor(category);
      final loading = controller.isLoading.value &&
          (controller.items[category.apiType] ?? const []).isEmpty;
      final searching = controller.hasSearchQuery;

      if (!loading && filtered.isEmpty) {
        return AppRefreshIndicator(
          onRefresh: controller.loadSaved,
          child: AppEmptyState(
            icon: searching ? AppIcons.search : AppIcons.bookmarkOutline,
            title: searching
                ? 'saved_empty_search_title'.tr
                : 'saved_empty_title'.tr,
            message: searching
                ? 'saved_empty_search_desc'.tr
                : 'saved_empty_category_desc'.tr,
          ),
        );
      }

      final list = loading ? placeholders : filtered;

      return AppRefreshIndicator(
        onRefresh: controller.loadSaved,
        child: AppSkeletonizer(
          enabled: loading,
          child: ListView.separated(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              0,
              AppSpacing.screenHorizontal,
              AppSpacing.xxl,
            ),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final item = list[index];
              return _SavedItemCard(
                item: item,
                category: category,
                subject: controller.subjectNameFor(item),
                topic: controller.topicNameFor(item),
                dateLabel: controller.dateLabelFor(item),
                onTap: loading
                    ? () {}
                    : () => item.type == SavedTypes.question
                        ? _showQuestionSheet(item)
                        : controller.startQuiz(item),
                onUnsave:
                    loading ? () {} : () => controller.unsave(item),
              );
            },
          ),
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
        color: AppColors.surface(isDark),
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
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.primary.withValues(alpha: 0.18)
                        : AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        AppIcons.help,
                        size: 14,
                        color: isDark
                            ? AppColors.primaryLight
                            : AppColors.primaryDark,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'saved_tab_questions'.tr,
                        style: textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? AppColors.primaryLight
                              : AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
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
                    color: isDark ? AppColors.primaryLight : AppColors.primary,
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
              AppButton(
                label: 'close'.tr,
                onPressed: Get.back,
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
              color: correct
                  ? (isDark ? AppColors.primaryLight : AppColors.primary)
                  : null,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(text)),
          if (correct)
            Icon(
              AppIcons.check,
              size: 18,
              color: isDark ? AppColors.primaryLight : AppColors.primary,
            ),
        ],
      ),
    );
  }
}

class _SavedItemCard extends StatelessWidget {
  final ContentSavedItem item;
  final SavedCategory category;
  final String? subject;
  final String? topic;
  final String? dateLabel;
  final VoidCallback onTap;
  final VoidCallback onUnsave;

  const _SavedItemCard({
    required this.item,
    required this.category,
    required this.subject,
    required this.topic,
    required this.dateLabel,
    required this.onTap,
    required this.onUnsave,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final accent = category.accent;
    final chipLabel = topic ?? subject;
    final showSubjectBesideTopic =
        topic != null && subject != null && topic != subject;

    return PremiumCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.accentFillStrong(accent, isDark),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Icon(
              category.icon,
              color: _iconColor(accent, isDark),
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
                  maxLines: category.titleMaxLines,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    height: 1.3,
                  ),
                ),
                if (chipLabel != null || dateLabel != null) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (chipLabel != null)
                        _MetaChip(
                          label: chipLabel,
                          isDark: isDark,
                        ),
                      if (showSubjectBesideTopic)
                        _MetaChip(
                          label: subject!,
                          isDark: isDark,
                          muted: true,
                        ),
                      if (dateLabel != null)
                        Text(
                          dateLabel!,
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.textSecondary(isDark),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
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
}

class _MetaChip extends StatelessWidget {
  final String label;
  final bool isDark;
  final bool muted;

  const _MetaChip({
    required this.label,
    required this.isDark,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 140),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: muted
            ? (isDark ? AppColors.darkInput : AppColors.lightInput)
            : (isDark
                ? AppColors.primary.withValues(alpha: 0.18)
                : AppColors.primary.withValues(alpha: 0.1)),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: muted
                  ? AppColors.textSecondary(isDark)
                  : (isDark ? AppColors.primaryLight : AppColors.primaryDark),
            ),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  final int count;
  final bool selected;
  final bool isDark;

  const _CountBadge({
    required this.count,
    required this.selected,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: selected
            ? Colors.white.withValues(alpha: 0.22)
            : (isDark ? AppColors.darkSurface : AppColors.lightSurface),
        borderRadius: BorderRadius.circular(99),
      ),
      alignment: Alignment.center,
      child: Text(
        '$count',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: selected
              ? Colors.white
              : (isDark ? AppColors.darkTextSecondary : AppColors.primaryDark),
        ),
      ),
    );
  }
}

Color _iconColor(Color accent, bool isDark) {
  if (accent == AppColors.sage || accent == AppColors.sky) {
    return isDark ? AppColors.primaryLight : AppColors.primaryDark;
  }
  if (accent == AppColors.sand || accent == AppColors.peach) {
    return isDark ? AppColors.secondary : AppColors.secondaryDark;
  }
  if (accent == AppColors.lavender) {
    return isDark ? const Color(0xFFB8AEFF) : const Color(0xFF6B5CE0);
  }
  if (accent == AppColors.rose) return AppColors.error;
  return isDark ? AppColors.primaryLight : AppColors.primary;
}
