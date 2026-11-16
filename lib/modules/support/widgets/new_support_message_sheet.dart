import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/validators.dart';
import 'package:hazirol_mobile/core/widgets/app_bottom_sheet.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/modules/support/help_center_controller.dart';

Future<void> showNewSupportMessageSheet() async {
  final context = Get.context;
  if (context == null) return;
  await showAppSheet<void>(
    context: context,
    builder: (_) => const NewSupportMessageSheet(),
  );
}

class NewSupportMessageSheet extends GetView<HelpCenterController> {
  const NewSupportMessageSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.md,
          AppSpacing.screenHorizontal,
          AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
        ),
        child: Form(
          key: controller.formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.lightTextSecondary.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'help_new_message_title'.tr,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'help_new_message_desc'.tr,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary(isDark),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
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
              const SizedBox(height: AppSpacing.lg),
              Obx(
                () => AppButton(
                  label: 'help_contact_send'.tr,
                  isLoading: controller.isSending.value,
                  onPressed: controller.isSending.value
                      ? null
                      : () async {
                          final ok = await controller.send();
                          if (ok && context.mounted) {
                            Navigator.of(context).pop();
                          }
                        },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
