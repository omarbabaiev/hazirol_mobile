import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/core/utils/xp_level.dart';
import 'package:hazirol_mobile/core/widgets/soft_dialog.dart';
import 'package:hazirol_mobile/data/models/profile_models.dart';
import 'package:hazirol_mobile/data/models/user_progress_models.dart';
import 'package:hazirol_mobile/modules/main/main_controller.dart';
import 'package:hazirol_mobile/modules/profile/widgets/change_password_sheet.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_details_sheet.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_settings_sheet.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/storage_service.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

class ProfileController extends GetxController {
  final AuthService _auth = Get.find<AuthService>();
  final StorageService _storage = Get.find<StorageService>();
  final UserProgressService _progress = Get.find<UserProgressService>();
  final SubscriptionService _subscription = Get.find<SubscriptionService>();

  final isRefreshing = false.obs;
  final notificationsEnabled = true.obs;
  final showInLeaderboard = true.obs;

  String get userName => _auth.currentUser?.name ?? '';
  String get userEmail => _auth.currentUser?.email ?? '';
  String? get avatarUrl => _auth.currentUser?.avatarUrl;

  /// Demo telefon — API bağlananda real dəyərlə əvəz olunacaq.
  String get userPhone =>
      _storage.read<String>(StorageKeys.userPhone) ?? '+994 50 123 45 67';

  String get userInitial {
    final name = userName.trim();
    if (name.isEmpty) return '?';
    return name[0].toUpperCase();
  }

  bool get hasProfile => userName.isNotEmpty;

  Rx<UserProgressState> get progressRx => _progress.progress;

  int get energyPoints => _progress.energyPoints;

  int get xpLevel => XpLevel.levelFor(energyPoints);

  int get xpIntoLevel => XpLevel.xpIntoLevel(energyPoints);

  int get xpPerLevel => XpLevel.xpPerLevel;

  double get xpLevelProgress => XpLevel.progress(energyPoints);

  int get streakDays => _progress.streakDays;

  ProfileStatsModel get stats => _progress.profileStats;

  List<AchievementModel> get achievements => _progress.achievements;

  int get unlockedAchievementCount =>
      achievements.where((a) => a.unlocked).length;

  @override
  void onInit() {
    super.onInit();
    notificationsEnabled.value =
        _storage.read<bool>(StorageKeys.notificationsEnabled) ?? true;
    showInLeaderboard.value =
        _storage.read<bool>(StorageKeys.showInLeaderboard) ?? true;
  }

  Future<void> refreshProfile() async {
    isRefreshing.value = true;
    await Future<void>.delayed(const Duration(milliseconds: 800));
    isRefreshing.value = false;
  }

  void toggleNotifications(bool value) {
    notificationsEnabled.value = value;
    _storage.write(StorageKeys.notificationsEnabled, value);
  }

  void toggleShowInLeaderboard(bool value) {
    showInLeaderboard.value = value;
    _storage.write(StorageKeys.showInLeaderboard, value);
  }

  void onEditName() {
    SnackbarHelper.showInfo('coming_soon'.tr, 'feature_coming_soon'.tr);
  }

  void onNotificationsTap() {
    SnackbarHelper.showInfo('notifications'.tr, 'feature_coming_soon'.tr);
  }

  void onSavedTap() => Get.toNamed(AppRoutes.saved);

  void onPurchasesTap() => Get.toNamed(AppRoutes.store);

  void onSubscriptionTap() => Get.toNamed(AppRoutes.subscription);

  void onPromoCodesTap() => Get.toNamed(AppRoutes.promo);

  void openSettings() {
    final context = Get.context;
    if (context == null) return;
    showProfileSettingsSheet(context);
  }

  void openProfileDetails() {
    final context = Get.context;
    if (context == null) return;
    showProfileDetailsSheet(context);
  }

  void onEditAvatar() {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Get.theme.colorScheme.surface,
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusLg)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'edit_avatar'.tr,
                style: Get.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(AppIcons.camera),
                title: Text('take_photo'.tr),
                onTap: () {
                  Get.back();
                  SnackbarHelper.showInfo(
                    'coming_soon'.tr,
                    'feature_coming_soon'.tr,
                  );
                },
              ),
              ListTile(
                leading: const Icon(AppIcons.gallery),
                title: Text('choose_from_gallery'.tr),
                onTap: () {
                  Get.back();
                  SnackbarHelper.showInfo(
                    'coming_soon'.tr,
                    'feature_coming_soon'.tr,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void onResetProgress() {
    Get.dialog(
      AlertDialog(
        title: Text('reset_progress_title'.tr),
        content: Text('reset_progress_message'.tr),
        actions: [
          TextButton(
            onPressed: Get.back,
            child: Text('cancel'.tr),
          ),
          TextButton(
            onPressed: () async {
              Get.back();
              await _progress.reset();
              await _subscription.reset();
              SnackbarHelper.showSuccess(
                'reset_progress_done'.tr,
                title: 'reset_progress_title'.tr,
              );
            },
            child: Text(
              'reset_progress_confirm'.tr,
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  void goToHome() => Get.find<MainController>().goToHome();

  void goToStats() => Get.toNamed(AppRoutes.stats);

  void goToAchievements() => Get.toNamed(AppRoutes.achievements);

  void goToLeaderboard() => Get.find<MainController>().goToLeaderboard();

  void goToMistakes() => Get.toNamed(AppRoutes.mistakes);

  void goToMockExam() => Get.toNamed(AppRoutes.mockExam);

  void onAccountTap() {
    Get.dialog(
      AlertDialog(
        title: Text('account'.tr),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(userEmail, style: Get.textTheme.bodyMedium),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(AppIcons.lock),
              title: Text('change_password'.tr),
              onTap: () {
                Get.back();
                final context = Get.context;
                if (context != null) {
                  showChangePasswordSheet(context);
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: Get.back, child: Text('close'.tr)),
        ],
      ),
    );
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    try {
      await _auth.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );
      SnackbarHelper.showSuccess('password_changed'.tr);
      return true;
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
      return false;
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
      return false;
    }
  }

  void onAboutTap() {
    Get.dialog(
      AlertDialog(
        title: Text('about'.tr),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('app_name'.tr, style: Get.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('about_version'.trParams({'version': '0.2.0'})),
            const SizedBox(height: 12),
            Text(
              'about_desc'.tr,
              style: Get.textTheme.bodyMedium?.copyWith(
                color: AppColors.lightTextSecondary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: Get.back, child: Text('close'.tr)),
        ],
      ),
    );
  }

  void onLanguageTap() {
    SnackbarHelper.showInfo('language'.tr, 'language_only_az'.tr);
  }

  void confirmLogout() {
    SoftDialog.show(
      title: 'logout_title'.tr,
      message: 'logout_message'.tr,
      icon: AppIcons.logout,
      iconBackground: AppColors.rose.withValues(alpha: 0.9),
      iconColor: AppColors.error,
      cancelLabel: 'cancel'.tr,
      confirmLabel: 'logout'.tr,
      confirmBackground: AppColors.rose,
      confirmForeground: AppColors.error,
      onConfirm: () {
        Get.back();
        logout();
      },
    );
  }

  Future<void> logout() async {
    await _auth.logout();
    Get.offAllNamed(AppRoutes.login);
  }
}
