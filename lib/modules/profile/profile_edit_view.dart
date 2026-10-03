import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/validators.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_text_field.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_avatar.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_setting_tile.dart';

class ProfileEditView extends StatefulWidget {
  const ProfileEditView({super.key});

  @override
  State<ProfileEditView> createState() => _ProfileEditViewState();
}

class _ProfileEditViewState extends State<ProfileEditView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _surnameController;
  late final TextEditingController _usernameController;
  bool _isSubmitting = false;

  ProfileController get _controller => Get.find<ProfileController>();

  @override
  void initState() {
    super.initState();
    final parts = _controller.nameParts;
    _nameController = TextEditingController(text: parts.name);
    _surnameController = TextEditingController(text: parts.surname);
    _usernameController = TextEditingController(text: _controller.username);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _surnameController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final ok = await _controller.updateProfile(
        name: _nameController.text,
        surname: _surnameController.text,
        username: _usernameController.text,
      );
      if (ok && mounted) Get.back();
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('profile_edit_title'.tr),
        leading: AppBackButton(onPressed: Get.back),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.lg,
          AppSpacing.screenHorizontal,
          AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: _EditableAvatar(isDark: isDark)),
              const SizedBox(height: AppSpacing.xl),
              AppTextField(
                controller: _nameController,
                label: 'first_name'.tr,
                textInputAction: TextInputAction.next,
                validator: Validators.required,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _surnameController,
                label: 'surname'.tr,
                textInputAction: TextInputAction.next,
                validator: Validators.required,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _usernameController,
                label: 'username'.tr,
                textInputAction: TextInputAction.done,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? null
                    : Validators.username(value),
              ),
              const SizedBox(height: AppSpacing.lg),
              ProfileSettingsGroup(
                children: [
                  ProfileSettingTile(
                    icon: AppIcons.phone,
                    iconBackground: AppColors.sky.withValues(alpha: 0.85),
                    iconColor: AppColors.primaryDark,
                    title: 'profile_phone'.tr,
                    subtitle: _controller.userPhone.isEmpty
                        ? '—'
                        : _controller.userPhone,
                  ),
                  const ProfileSettingsDivider(),
                  ProfileSettingTile(
                    icon: AppIcons.mail,
                    iconBackground: AppColors.sage.withValues(alpha: 0.85),
                    iconColor: AppColors.primaryDark,
                    title: 'profile_email'.tr,
                    subtitle: _controller.userEmail.isEmpty
                        ? '—'
                        : _controller.userEmail,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'save'.tr,
                isLoading: _isSubmitting,
                onPressed: _isSubmitting ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditableAvatar extends GetView<ProfileController> {
  final bool isDark;

  const _EditableAvatar({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      controller.progressRx.value;
      return ScalePress(
        onTap: () {
          HapticHelper.light();
          controller.onEditAvatar();
        },
        child: SizedBox(
          width: 120,
          height: 120,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const Center(child: ProfileAvatar(size: 112)),
              Positioned(
                right: 4,
                bottom: 4,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark ? AppColors.darkBackground : Colors.white,
                      width: 2.5,
                    ),
                  ),
                  child: const Icon(
                    AppIcons.camera,
                    size: 15,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
