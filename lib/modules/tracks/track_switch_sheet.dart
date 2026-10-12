import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/services/me_sync_service.dart';
import 'package:hazirol_mobile/services/track_service.dart';

class TrackSwitchSheet extends StatefulWidget {
  const TrackSwitchSheet({super.key});

  @override
  State<TrackSwitchSheet> createState() => _TrackSwitchSheetState();
}

class _TrackSwitchSheetState extends State<TrackSwitchSheet> {
  final TrackService _tracks = Get.find<TrackService>();
  var _busy = false;

  @override
  void initState() {
    super.initState();
    _tracks.loadCatalog();
  }

  Future<void> _run(Future<void> Function() body) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await body();
      try {
        await Get.find<MeSyncService>().syncAll();
      } catch (_) {}
      if (mounted) Get.back();
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusXl),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Obx(() {
          final mine = _tracks.enrollments;
          final extra = _tracks.availableToAdd;
          return ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.md,
              AppSpacing.screenHorizontal,
              AppSpacing.lg,
            ),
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
                'track_switch_title'.tr,
                style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final item in mine)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  enabled: !_busy,
                  title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(item.code),
                  trailing: item.active
                      ? Text(
                          'track_active'.tr,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      : mine.length > 1
                          ? IconButton(
                              icon: const Icon(AppIcons.close),
                              onPressed: _busy
                                  ? null
                                  : () {
                                      HapticHelper.selection();
                                      _run(() async {
                                        if (item.active) {
                                          final other = mine.firstWhere(
                                            (e) => e.trackId != item.trackId,
                                          );
                                          await _tracks.setActive(other.trackId);
                                        }
                                        await _tracks.leave(item.trackId);
                                      });
                                    },
                            )
                          : null,
                  onTap: item.active || _busy
                      ? null
                      : () {
                          HapticHelper.selection();
                          _run(() => _tracks.setActive(item.trackId));
                        },
                ),
              if (extra.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  'track_add'.tr,
                  style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                for (final track in extra)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    enabled: !_busy,
                    leading: const Icon(AppIcons.add, color: AppColors.primary),
                    title: Text(track.name),
                    onTap: _busy
                        ? null
                        : () {
                            HapticHelper.selection();
                            _run(() => _tracks.enroll(track.id));
                          },
                  ),
              ],
            ],
          );
        }),
      ),
    );
  }
}
