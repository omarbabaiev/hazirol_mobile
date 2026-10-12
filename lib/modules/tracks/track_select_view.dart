import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/modules/onboarding/widgets/onboarding_option_tile.dart';
import 'package:hazirol_mobile/services/me_sync_service.dart';
import 'package:hazirol_mobile/services/track_service.dart';

class TrackSelectController extends GetxController {
  final TrackService tracks = Get.find<TrackService>();

  final selectedId = RxnString();
  final isLoading = true.obs;
  final isSaving = false.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    try {
      await tracks.loadCatalog();
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isLoading.value = false;
    }
  }

  void select(String id) {
    HapticHelper.selection();
    selectedId.value = id;
  }

  Future<void> confirm() async {
    final id = selectedId.value;
    if (id == null || isSaving.value) return;
    isSaving.value = true;
    try {
      await tracks.enroll(id);
      try {
        await Get.find<MeSyncService>().syncAll();
      } catch (_) {}
      Get.offAllNamed(AppRoutes.home);
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isSaving.value = false;
    }
  }
}

class TrackSelectView extends GetView<TrackSelectController> {
  const TrackSelectView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: SafeArea(
        child: Obx(() {
          final options = controller.tracks.catalog;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  AppSpacing.lg,
                  AppSpacing.screenHorizontal,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'track_select_title'.tr,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'track_select_subtitle'.tr,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary(isDark),
                            height: 1.4,
                          ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: controller.isLoading.value
                    ? const Center(child: CircularProgressIndicator())
                    : options.isEmpty
                        ? AppEmptyState(
                            icon: AppIcons.teacher,
                            title: 'track_empty'.tr,
                            message: 'track_empty_desc'.tr,
                            actionLabel: 'retry'.tr,
                            onAction: controller.load,
                            scrollable: false,
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.screenHorizontal,
                            ),
                            itemCount: options.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: AppSpacing.sm),
                            itemBuilder: (_, index) {
                              final track = options[index];
                              return OnboardingOptionTile(
                                title: track.name,
                                subtitle: track.code,
                                selected: controller.selectedId.value == track.id,
                                onTap: () => controller.select(track.id),
                              );
                            },
                          ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  AppSpacing.md,
                  AppSpacing.screenHorizontal,
                  AppSpacing.lg,
                ),
                child: AppButton(
                  label: 'track_select_continue'.tr,
                  isLoading: controller.isSaving.value,
                  onPressed: controller.selectedId.value == null
                      ? null
                      : controller.confirm,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
