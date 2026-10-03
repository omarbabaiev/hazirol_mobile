import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/relative_time.dart';
import 'package:hazirol_mobile/core/utils/validators.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/core/widgets/app_text_field.dart';
import 'package:hazirol_mobile/data/models/support_models.dart';
import 'package:hazirol_mobile/modules/support/help_center_controller.dart';

class HelpCenterView extends GetView<HelpCenterController> {
  const HelpCenterView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('settings_help_center'.tr),
        leading: AppBackButton(onPressed: Get.back),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: AppRefreshIndicator(
          onRefresh: controller.refreshAll,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.sm,
              AppSpacing.screenHorizontal,
              AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              _SectionTitle(text: 'help_faq_title'.tr),
              const _FaqSection(),
              const SizedBox(height: AppSpacing.lg),
              _SectionTitle(text: 'help_contact_title'.tr),
              Text(
                controller.isGuest
                    ? 'help_contact_subtitle_guest'.tr
                    : 'help_contact_subtitle'.tr,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary(
                        Theme.of(context).brightness == Brightness.dark,
                      ),
                    ),
              ),
              const SizedBox(height: AppSpacing.md),
              const _ContactForm(),
              if (!controller.isGuest) ...[
                const SizedBox(height: AppSpacing.lg),
                _SectionTitle(text: 'help_my_messages_title'.tr),
                const _MyMessages(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        text,
        style: Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _FaqSection extends GetView<HelpCenterController> {
  const _FaqSection();

  static final _placeholders = List.generate(
    4,
    (i) => FaqItem(
      id: 'skeleton_$i',
      category: 'GENERAL',
      question: 'Sual mətni burada göstəriləcək?',
      answer: '',
      ordinal: i,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      final loading = controller.faqsLoading.value && controller.faqs.isEmpty;
      if (loading) {
        return AppSkeletonizer(
          enabled: true,
          child: Column(
            children: [for (final item in _placeholders) _FaqTile(item: item)],
          ),
        );
      }
      if (controller.faqs.isEmpty) {
        final error = controller.faqsError.value;
        return AppEmptyState(
          scrollable: false,
          icon: AppIcons.help,
          title: error == null ? 'help_faq_empty'.tr : 'error_generic'.tr,
          message: error ?? 'help_faq_empty_message'.tr,
          actionLabel: error == null ? null : 'retry'.tr,
          onAction: error == null ? null : controller.loadFaqs,
        );
      }

      final groups = controller.groupedFaqs;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final entry in groups.entries) ...[
            if (groups.length > 1)
              Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.sm,
                  bottom: AppSpacing.xs,
                ),
                child: Text(
                  _categoryLabel(entry.key),
                  style: textTheme.labelLarge?.copyWith(
                    color: AppColors.textSecondary(isDark),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            for (final item in entry.value) _FaqTile(item: item),
          ],
        ],
      );
    });
  }

  String _categoryLabel(String category) {
    final key = 'help_faq_category_${category.toLowerCase()}';
    final label = key.tr;
    return label == key ? category : label;
  }
}

class _FaqTile extends StatelessWidget {
  const _FaqTile({required this.item});

  final FaqItem item;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(
          color: AppColors.border(isDark).withValues(alpha: 0.6),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          childrenPadding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          expandedAlignment: Alignment.centerLeft,
          iconColor: AppColors.primary,
          title: Text(
            item.question,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          children: [
            SelectableText(
              item.answer,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary(isDark),
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactForm extends GetView<HelpCenterController> {
  const _ContactForm();

  @override
  Widget build(BuildContext context) {
    return Form(
      key: controller.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (controller.isGuest) ...[
            AppTextField(
              controller: controller.nameController,
              label: 'help_contact_name'.tr,
              validator: Validators.required,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: controller.emailController,
              label: 'email'.tr,
              validator: Validators.email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          TextFormField(
            controller: controller.subjectController,
            maxLength: HelpCenterController.subjectMaxLength,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'help_contact_subject'.tr,
              counterText: '',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: controller.messageController,
            validator: Validators.required,
            maxLength: HelpCenterController.messageMaxLength,
            minLines: 4,
            maxLines: 8,
            keyboardType: TextInputType.multiline,
            decoration: InputDecoration(
              labelText: 'help_contact_message'.tr,
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Obx(
            () => AppButton(
              label: 'help_contact_send'.tr,
              isLoading: controller.isSending.value,
              onPressed: controller.send,
            ),
          ),
        ],
      ),
    );
  }
}

class _MyMessages extends GetView<HelpCenterController> {
  const _MyMessages();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      final items = controller.messages;
      if (items.isEmpty) {
        if (controller.messagesLoading.value) {
          return const Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: Center(child: CircularProgressIndicator.adaptive()),
          );
        }
        return Text(
          'help_my_messages_empty'.tr,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: AppColors.textSecondary(isDark)),
        );
      }
      return Column(
        children: [for (final m in items) _MessageCard(message: m)],
      );
    });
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
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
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
