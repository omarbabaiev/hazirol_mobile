import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/widgets/app_bottom_sheet.dart';
import 'package:hazirol_mobile/modules/tracks/track_switch_sheet.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:hazirol_mobile/app/routes/auth_navigation.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/core/utils/xp_level.dart';
import 'package:hazirol_mobile/core/widgets/soft_dialog.dart';
import 'package:hazirol_mobile/data/models/home_models.dart';
import 'package:hazirol_mobile/data/models/profile_models.dart';
import 'package:hazirol_mobile/data/models/support_models.dart';
import 'package:hazirol_mobile/data/repositories/gamification_repository.dart';
import 'package:hazirol_mobile/data/repositories/support_repository.dart';
import 'package:hazirol_mobile/data/models/user_progress_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/streak_claim_sheet.dart';
import 'package:hazirol_mobile/modules/main/main_controller.dart';
import 'package:hazirol_mobile/modules/profile/profile_edit_view.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/modules/notifications/widgets/notification_preferences_sheet.dart';
import 'package:hazirol_mobile/modules/profile/widgets/change_password_sheet.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_photo_detail_view.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/avatar_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:hazirol_mobile/services/me_sync_service.dart';
import 'package:hazirol_mobile/services/storage_service.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

class ProfileController extends GetxController {
  final AuthService _auth = Get.find<AuthService>();
  final StorageService _storage = Get.find<StorageService>();
  final UserProgressService _progress = Get.find<UserProgressService>();
  final AvatarService _avatar = Get.find<AvatarService>();

  final isRefreshing = false.obs;
  final notificationsEnabled = true.obs;

  /// Bumped after a profile update so name-bound widgets rebuild.
  final userVersion = 0.obs;

  NotificationPreferences _notificationPrefs = const NotificationPreferences();

  String get userName => _auth.currentUser?.name ?? '';
  String get userEmail => _auth.currentUser?.email ?? '';
  final isUploadingAvatar = false.obs;

  /// Reactive inside `Obx` (tracks [AvatarService.myPhotoVersion]).
  String? get photoFileId => _avatar.myPhotoFileId;
  String get username => _auth.username ?? '';

  bool get hasAccount => _auth.hasAccount;

  /// Backend has no phone field; only a locally stored value is shown.
  String get userPhone => _storage.read<String>(StorageKeys.userPhone) ?? '';

  String get userInitial {
    final name = userName.trim();
    if (name.isEmpty) return '?';
    return name[0].toUpperCase();
  }

  bool get hasProfile => userName.isNotEmpty;

  Rx<UserProgressState> get progressRx => _progress.progress;

  int get energyPoints =>
      _progress.profile.value?.totalXp ?? _progress.energyPoints;

  int get levelNumber => XpLevel.levelFor(energyPoints);

  /// Yearly leaderboard place. Null until it loads or when the user has none.
  final leaderboardPosition = RxnInt();

  /// Backend rank (e.g. "Silver II"); falls back to the local tier label.
  String get rankLabel {
    final remote = _progress.rankLabel;
    if (remote.isNotEmpty) return remote;
    return XpLevel.tierFor(energyPoints).labelKey.tr;
  }

  /// BRONZE | SILVER | GOLD | PLATINUM | DIAMOND. Empty when the profile
  /// has not synced yet — callers fall back to the local XP tier.
  String get rankTier => _progress.profile.value?.rankTier ?? '';

  int? get nextXpThreshold => _progress.profile.value?.nextThreshold;

  int get xpToNextRank {
    final next = nextXpThreshold;
    if (next == null) return 0;
    final left = next - energyPoints;
    return left < 0 ? 0 : left;
  }

  double get rankProgress {
    final next = nextXpThreshold;
    if (next == null || next <= 0) return energyPoints > 0 ? 1 : 0;
    return (energyPoints / next).clamp(0.0, 1.0);
  }

  int get streakDays =>
      _progress.profile.value?.currentStreak ?? _progress.streakDays;

  int get longestStreak =>
      _progress.profile.value?.longestStreak ?? streakDays;

  int get streakDaysPreview {
    if (isActiveToday) {
      return streakDays == 0 ? 1 : streakDays;
    }
    final last = progressRx.value.lastActiveDate;
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final yesterdayIso = '${yesterday.year.toString().padLeft(4, '0')}-'
        '${yesterday.month.toString().padLeft(2, '0')}-'
        '${yesterday.day.toString().padLeft(2, '0')}';
    if (last == yesterdayIso) return streakDays + 1;
    return 1;
  }

  bool get isActiveToday =>
      _progress.profile.value?.activeToday ?? progressRx.value.isActiveToday;

  int get streakRewardXp => UserProgressService.streakRewardXp;

  bool get streakRewardClaimedToday => _progress.streakRewardClaimedToday;

  List<StreakDayModel> get weekStreak {
    final streak = streakDays;
    final filled = streak.clamp(0, 7);
    final activeToday = isActiveToday;

    return List.generate(7, (index) {
      final completed = index < filled;
      final isToday = activeToday && filled > 0 && index == filled - 1;
      return StreakDayModel(
        label: '${index + 1}',
        completed: completed,
        isToday: isToday,
      );
    });
  }

  ProfileStatsModel get stats => _progress.profileStats;

  List<AchievementModel> get achievements => _progress.achievements;

  int get unlockedAchievementCount =>
      achievements.where((a) => a.unlocked).length;

  @override
  void onInit() {
    super.onInit();
    notificationsEnabled.value =
        _storage.read<bool>(StorageKeys.notificationsEnabled) ?? true;
    _loadNotificationPreferences();
    _loadLeaderboardPosition();
  }

  Future<void> refreshProfile() async {
    if (!_auth.hasAccount) return;
    isRefreshing.value = true;
    try {
      // Profile UI only needs gamification profile + yearly place.
      await Future.wait([
        _progress.syncProfileRemote(),
        _loadLeaderboardPosition(),
      ]);
    } finally {
      isRefreshing.value = false;
    }
  }

  Future<void> _loadLeaderboardPosition() async {
    if (!_auth.hasAccount || !Get.isRegistered<GamificationRepository>()) {
      return;
    }
    try {
      final board =
          await Get.find<GamificationRepository>().getYearlyLeaderboard();
      final me = board.me;
      leaderboardPosition.value =
          me != null && me.eligible ? me.position : null;
    } catch (_) {
      // Keep the last known place.
    }
  }

  Future<void> _loadNotificationPreferences() async {
    if (!_auth.hasAccount || !Get.isRegistered<SupportRepository>()) return;
    try {
      final prefs =
          await Get.find<SupportRepository>().getNotificationPreferences();
      _notificationPrefs = prefs;
      notificationsEnabled.value = prefs.anyEnabled;
      _storage.write(StorageKeys.notificationsEnabled, prefs.anyEnabled);
    } catch (_) {
      // Keep the locally stored value.
    }
  }

  Future<void> onStreakCardTap() async {
    if (!_auth.hasAccount) {
      SnackbarHelper.showInfo('home_streak_title'.tr, 'feature_coming_soon'.tr);
      return;
    }
    if (streakRewardClaimedToday) {
      SnackbarHelper.showInfo(
        'home_streak_title'.tr,
        'home_streak_reward_already'.tr,
      );
      return;
    }

    final context = Get.context;
    if (context == null) return;
    await showStreakClaimSheet(context);
  }

  Future<int> claimStreakFromSheet() async {
    if (streakRewardClaimedToday) return 0;
    try {
      return await _progress.claimStreakReward();
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
      return 0;
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
      return 0;
    }
  }

  void applyNotificationPreferences(NotificationPreferences prefs) {
    _notificationPrefs = prefs;
    notificationsEnabled.value = prefs.anyEnabled;
    _storage.write(StorageKeys.notificationsEnabled, prefs.anyEnabled);
  }

  Future<void> toggleNotifications(bool value) async {
    final previous = notificationsEnabled.value;
    notificationsEnabled.value = value;
    _storage.write(StorageKeys.notificationsEnabled, value);

    if (!_auth.hasAccount || !Get.isRegistered<SupportRepository>()) return;
    try {
      _notificationPrefs =
          await Get.find<SupportRepository>().updateNotificationPreferences(
        _notificationPrefs.copyWith(
          streak: value,
          study: value,
          offers: value,
        ),
      );
    } on ApiException catch (e) {
      notificationsEnabled.value = previous;
      _storage.write(StorageKeys.notificationsEnabled, previous);
      SnackbarHelper.showError(e.message);
    } catch (_) {
      notificationsEnabled.value = previous;
      _storage.write(StorageKeys.notificationsEnabled, previous);
      SnackbarHelper.showError('error_generic'.tr);
    }
  }

  /// Splits the display name into first name / surname for the edit form.
  ({String name, String surname}) get nameParts {
    final parts = userName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return (name: '', surname: '');
    return (
      name: parts.first,
      surname: parts.length > 1 ? parts.sublist(1).join(' ') : '',
    );
  }

  /// `PUT /users/update`.
  Future<bool> updateProfile({
    required String name,
    required String surname,
    String? username,
  }) async {
    try {
      final trimmedUsername = username?.trim().toLowerCase();
      await _auth.updateProfile(
        name: name.trim(),
        surname: surname.trim(),
        username: trimmedUsername == null ||
                trimmedUsername.isEmpty ||
                trimmedUsername == this.username
            ? null
            : trimmedUsername,
      );
      userVersion.value++;
      SnackbarHelper.showSuccess('profile_updated'.tr);
      return true;
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
      return false;
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
      return false;
    }
  }

  void openHelpCenter() => Get.toNamed(AppRoutes.helpCenter);

  /// [type]: TERMS | PRIVACY
  void openLegal(String type) => Get.toNamed(AppRoutes.legal, arguments: type);

  void openReferral() => _openForAccount(AppRoutes.referral);

  void openXpHistory() => _openForAccount(AppRoutes.xpHistory);

  void openTrackSheet() {
    if (!hasAccount) return;
    HapticHelper.selection();
    showAppSheet<void>(builder: (_) => const TrackSwitchSheet());
  }

  void openPayments() => _openForAccount(AppRoutes.payments);

  void _openForAccount(String route) {
    if (!_auth.hasAccount) {
      AuthNavigation.toLogin();
      return;
    }
    Get.toNamed(route);
  }

  void onSavedTap() => Get.toNamed(AppRoutes.saved);

  void onPurchasesTap() => Get.toNamed(AppRoutes.store);

  void onSubscriptionTap() {
    if (!_auth.hasAccount) {
      AuthNavigation.toLogin();
      return;
    }
    if (!Get.isRegistered<SubscriptionService>()) {
      Get.toNamed(AppRoutes.subscription);
      return;
    }
    final sub = Get.find<SubscriptionService>();
    if (sub.plan == SubscriptionPlan.full) {
      Get.toNamed(AppRoutes.vip);
    } else if (sub.plan == SubscriptionPlan.free) {
      Get.toNamed(AppRoutes.store);
    } else {
      Get.toNamed(AppRoutes.subscription);
    }
  }

  void openNotificationPreferences() {
    if (!_auth.hasAccount) {
      AuthNavigation.toLogin();
      return;
    }
    showNotificationPreferencesSheet();
  }

  void onPromoCodesTap() => Get.toNamed(AppRoutes.promo);

  void openSettings() => Get.toNamed(AppRoutes.settings);

  void openProfileEdit() {
    if (!_auth.hasAccount) {
      AuthNavigation.toLogin();
      return;
    }
    Get.to(() => const ProfileEditView());
  }

  void openChangePassword() {
    if (!_auth.hasAccount) {
      AuthNavigation.toLogin();
      return;
    }
    final context = Get.context;
    if (context == null) return;
    showChangePasswordSheet(context);
  }

  void openPhotoDetail() {
    if (!_auth.hasAccount) {
      AuthNavigation.toLogin();
      return;
    }
    final context = Get.context;
    if (context == null) return;
    showProfilePhotoDetail(
      context,
      fileId: photoFileId,
      initial: userInitial,
      xp: energyPoints,
      onEditPhoto: onEditAvatar,
    );
  }

  void onEditAvatar() {
    if (!_auth.hasAccount) {
      AuthNavigation.toLogin();
      return;
    }
    if (isUploadingAvatar.value) return;
    showAppSheet<void>(
      isScrollControlled: false,
      builder: (_) => Material(
        color: Get.theme.colorScheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusLg)),
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(24),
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
                  leading: const Icon(AppIcons.gallery),
                  title: Text('choose_from_gallery'.tr),
                  onTap: () {
                    Get.back();
                    _pickAndUploadAvatar(ImageSource.gallery);
                  },
                ),
                ListTile(
                  leading: const Icon(AppIcons.camera),
                  title: Text('avatar_take_camera'.tr),
                  onTap: () {
                    Get.back();
                    _pickAndUploadAvatar(ImageSource.camera);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickAndUploadAvatar(ImageSource source) async {
    final XFile? picked;
    try {
      picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1024,
        maxHeight: 1024,
        requestFullMetadata: false,
      );
    } on PlatformException catch (e) {
      debugPrint('ImagePicker error: ${e.code} ${e.message}');
      final message = switch (e.code) {
        'photo_access_denied' ||
        'camera_access_denied' =>
          'avatar_permission_denied'.tr,
        'no_available_camera' => 'avatar_no_camera'.tr,
        _ => 'avatar_pick_failed'.tr,
      };
      SnackbarHelper.showError(message);
      return;
    }
    if (picked == null) return;

    isUploadingAvatar.value = true;
    try {
      final bytes = await picked.readAsBytes();
      await _avatar.uploadProfilePhoto(bytes: bytes, filename: picked.name);
      userVersion.value++;
      SnackbarHelper.showSuccess('avatar_updated'.tr);
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('avatar_upload_failed'.tr);
    } finally {
      isUploadingAvatar.value = false;
    }
  }

  void goToHome() => Get.find<MainController>().goToHome();

  void goToStats() => Get.toNamed(AppRoutes.stats);

  void goToAchievements() => Get.toNamed(AppRoutes.achievements);

  void openRankMap() => Get.toNamed(AppRoutes.rankMap);

  void goToLeaderboard() => Get.find<MainController>().goToLeaderboard();

  void goToMistakes() => Get.toNamed(AppRoutes.mistakes);

  void goToMockExam() => Get.toNamed(AppRoutes.mockExam);

  void onAccountTap() => openChangePassword();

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

  Future<void> onAboutTap() async {
    final info = await PackageInfo.fromPlatform();
    Get.dialog(
      AlertDialog(
        title: Text('about'.tr),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('app_name'.tr, style: Get.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('about_version'.trParams({
              'version': '${info.version} (${info.buildNumber})',
            })),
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

  /// No delete endpoint in the API: the request goes to support
  /// (`POST /support/messages`) and the user is signed out.
  void confirmDeleteAccount() {
    if (!_auth.hasAccount) return;
    SoftDialog.show(
      title: 'delete_account_title'.tr,
      message: 'delete_account_message'.tr,
      icon: AppIcons.trash,
      iconBackground: AppColors.rose.withValues(alpha: 0.9),
      iconColor: AppColors.error,
      cancelLabel: 'cancel'.tr,
      confirmLabel: 'delete_account_confirm'.tr,
      confirmBackground: AppColors.rose,
      confirmForeground: AppColors.error,
      onConfirm: () {
        Get.back();
        _requestAccountDeletion();
      },
    );
  }

  Future<void> _requestAccountDeletion() async {
    final user = _auth.currentUser;
    try {
      await Get.find<SupportRepository>().sendMessage(
        subject: 'delete_account_request_subject'.tr,
        message: 'delete_account_request_body'.trParams({
          'id': user?.id ?? '',
          'email': user?.email ?? '',
          'username': _auth.username ?? '',
        }),
        name: user?.name,
        email: (user?.email.isNotEmpty ?? false) ? user!.email : null,
      );
      SnackbarHelper.showSuccess('delete_account_requested'.tr);
      await logout();
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    }
  }

  Future<void> logout() async {
    await _auth.logout();
    if (Get.isRegistered<MeSyncService>()) {
      await Get.find<MeSyncService>().clearAll();
    }
    AuthNavigation.toLogin(clearStack: true);
  }
}
