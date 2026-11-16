import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_loading_indicator.dart';
import 'package:hazirol_mobile/core/widgets/soft_dialog.dart';
import 'package:hazirol_mobile/data/models/catalog_models.dart';
import 'package:hazirol_mobile/data/models/gamification_models.dart';
import 'package:hazirol_mobile/data/models/progress_api_models.dart';
import 'package:hazirol_mobile/data/repositories/gamification_repository.dart';
import 'package:hazirol_mobile/data/repositories/progress_repository.dart';
import 'package:hazirol_mobile/modules/tracks/widgets/track_option_card.dart';
import 'package:hazirol_mobile/services/me_sync_service.dart';
import 'package:hazirol_mobile/services/track_service.dart';

class TrackSwitchSheet extends StatefulWidget {
  const TrackSwitchSheet({super.key});

  @override
  State<TrackSwitchSheet> createState() => _TrackSwitchSheetState();
}

class _TrackSwitchSheetState extends State<TrackSwitchSheet> {
  final TrackService _tracks = Get.find<TrackService>();
  final GamificationRepository _gamification =
      Get.find<GamificationRepository>();
  final ProgressRepository _progress = Get.find<ProgressRepository>();
  var _busy = false;
  final Map<String, TrackCardStats> _stats = {};

  @override
  void initState() {
    super.initState();
    _tracks.loadCatalog();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final mine = List.of(_tracks.enrollments);
    if (mine.isEmpty) return;
    await Future.wait(
      mine.map((item) async {
        try {
          final results = await Future.wait([
            _gamification.getProfile(trackId: item.trackId),
            _progress.getOverview(trackId: item.trackId),
          ]);
          final profile = results[0] as GamificationProfile;
          final overview = results[1] as ProgressOverview;
          final total = overview.totalTopics;
          final done = overview.completedTopics;
          final prep = total <= 0 ? 0 : (done * 100 ~/ total).clamp(0, 100);
          if (!mounted) return;
          setState(() {
            _stats[item.trackId] = TrackCardStats(
              xp: profile.totalXp,
              prepPercent: prep,
            );
          });
        } catch (_) {
          if (!mounted) return;
          setState(() {
            _stats.putIfAbsent(item.trackId, () => const TrackCardStats());
          });
        }
      }),
    );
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

  void _confirmLeave(TrackEnrollment item, List<TrackEnrollment> mine) {
    SoftDialog.show(
      title: 'track_leave_title'.tr,
      message: 'track_leave_message'.trParams({'name': item.name}),
      icon: AppIcons.logout,
      iconBackground: AppColors.rose.withValues(alpha: 0.9),
      iconColor: AppColors.error,
      cancelLabel: 'cancel'.tr,
      confirmLabel: 'track_leave_confirm'.tr,
      confirmBackground: AppColors.rose,
      confirmForeground: AppColors.error,
      onConfirm: () {
        Get.back();
        HapticHelper.selection();
        _run(() async {
          if (item.active) {
            final other = mine.firstWhere((e) => e.trackId != item.trackId);
            await _tracks.setActive(other.trackId);
          }
          await _tracks.leave(item.trackId);
        });
      },
    );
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
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Obx(() {
          final mine = _tracks.enrollments;
          final extra = _tracks.availableToAdd;

          return AbsorbPointer(
            absorbing: _busy,
            child: Stack(
              children: [
                ListView(
                  shrinkWrap: true,
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontal,
                    AppSpacing.md,
                    AppSpacing.screenHorizontal,
                    AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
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
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    for (final item in mine) ...[
                      TrackOptionCard(
                        title: item.name,
                        code: item.code,
                        selected: false,
                        enabled: !_busy,
                        style: TrackCardStyle.row,
                        showStats: true,
                        stats: _stats[item.trackId] ?? const TrackCardStats(),
                        onTap: item.active || _busy
                            ? () {}
                            : () {
                                HapticHelper.selection();
                                _run(() => _tracks.setActive(item.trackId));
                              },
                        badge: mine.length > 1
                            ? IconButton(
                                tooltip: 'track_leave_title'.tr,
                                visualDensity: VisualDensity.compact,
                                onPressed: _busy
                                    ? null
                                    : () {
                                        HapticHelper.selection();
                                        _confirmLeave(item, mine);
                                      },
                                icon: Icon(
                                  AppIcons.logout,
                                  size: 20,
                                  color: AppColors.textSecondary(isDark),
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (extra.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'track_add_profile'.tr,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      for (final track in extra) ...[
                        TrackOptionCard(
                          title: track.name,
                          code: track.code,
                          selected: false,
                          enabled: !_busy,
                          style: TrackCardStyle.row,
                          onTap: _busy
                              ? () {}
                              : () {
                                  HapticHelper.selection();
                                  _run(() => _tracks.enroll(track.id));
                                },
                          badge: Icon(
                            AppIcons.add,
                            size: 20,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                    ],
                  ],
                ),
                if (_busy)
                  Positioned.fill(
                    child: ColoredBox(
                      color: (isDark
                              ? AppColors.darkSurface
                              : AppColors.lightSurface)
                          .withValues(alpha: 0.55),
                      child: const Center(
                        child: AppLoadingIndicator(size: 28),
                      ),
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
