import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/routes/auth_navigation.dart';
import 'package:hazirol_mobile/core/widgets/app_bottom_sheet.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/support_models.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/device_service.dart';
import 'package:hazirol_mobile/services/me_sync_service.dart';

enum DevicesSheetResult { continued, loggedOut }

/// Active devices (`GET/DELETE /users/devices`). With [limitReached] the
/// current device is re-registered after a removal.
Future<DevicesSheetResult?> showDevicesSheet(
    {bool limitReached = false}) async {
  final context = Get.overlayContext ?? Get.context;
  if (context == null || !context.mounted) return null;
  return showAppSheet<DevicesSheetResult>(
    context: context,
    isDismissible: !limitReached,
    enableDrag: !limitReached,
    builder: (_) => DevicesSheet(limitReached: limitReached),
  );
}

class DevicesSheet extends StatefulWidget {
  const DevicesSheet({super.key, this.limitReached = false});

  final bool limitReached;

  @override
  State<DevicesSheet> createState() => _DevicesSheetState();
}

class _DevicesSheetState extends State<DevicesSheet> {
  final DeviceService _service = Get.find<DeviceService>();
  String? _removingId;
  String? _error;
  bool _continuing = false;
  bool _loggingOut = false;

  bool get _busy => _removingId != null || _continuing || _loggingOut;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      await _service.load();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'error_generic'.tr);
    }
  }

  Future<void> _remove(UserDevice device) async {
    setState(() => _removingId = device.id);
    try {
      await _service.remove(device);
      if (!mounted) return;
      if (widget.limitReached) {
        await _continue();
        return;
      }
      SnackbarHelper.showSuccess('devices_removed'.tr);
    } on ApiException catch (e) {
      SnackbarHelper.showError(
        e.status == 429 ? 'devices_removal_limit'.tr : e.message,
      );
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      if (mounted) setState(() => _removingId = null);
    }
  }

  Future<void> _continue() async {
    setState(() => _continuing = true);
    try {
      final result = await _service.register();
      if (!mounted) return;
      if (result == DeviceRegistration.ok) {
        SnackbarHelper.showSuccess('devices_registered'.tr);
        Navigator.of(context, rootNavigator: true)
            .pop(DevicesSheetResult.continued);
        return;
      }
      SnackbarHelper.showError(
        result == DeviceRegistration.limitReached
            ? 'devices_limit_reached'.tr
            : 'error_generic'.tr,
      );
    } finally {
      if (mounted) setState(() => _continuing = false);
    }
  }

  Future<void> _logout() async {
    setState(() => _loggingOut = true);
    try {
      await Get.find<AuthService>().logout();
      if (Get.isRegistered<MeSyncService>()) {
        await Get.find<MeSyncService>().clearAll();
      }
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true)
        .pop(DevicesSheetResult.loggedOut);
    AuthNavigation.toLogin(clearStack: true);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final secondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return PopScope(
      canPop: !widget.limitReached,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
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
              'devices_title'.tr,
              style:
                  textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.xs),
            Obx(() {
              final data = _service.devices.value;
              final summary = data == null
                  ? ''
                  : 'devices_summary'.trParams({
                      'count': '${data.devices.length}',
                      'limit': '${data.limit}',
                      'left': '${data.removalsLeft}',
                    });
              final text = [
                if (widget.limitReached) 'devices_limit_reached'.tr,
                if (summary.isNotEmpty) summary,
              ].join('\n');
              if (text.isEmpty) return const SizedBox.shrink();
              return Text(
                text,
                style: textTheme.bodyMedium?.copyWith(color: secondary),
              );
            }),
            const SizedBox(height: AppSpacing.md),
            Flexible(
              child: Obx(() {
                final data = _service.devices.value;
                if (_service.isLoading.value && data == null) {
                  return const Padding(
                    padding: EdgeInsets.all(AppSpacing.xl),
                    child: Center(child: CircularProgressIndicator.adaptive()),
                  );
                }
                if (_error != null && data == null) {
                  return Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                    child: Column(
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        TextButton(onPressed: _load, child: Text('retry'.tr)),
                      ],
                    ),
                  );
                }
                final items = data?.devices ?? const <UserDevice>[];
                if (items.isEmpty) {
                  return Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                    child: Text(
                      'devices_empty'.tr,
                      style: textTheme.bodyMedium?.copyWith(color: secondary),
                    ),
                  );
                }
                return ListView.separated(
                  shrinkWrap: true,
                  itemCount: items.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (_, i) => _DeviceTile(
                    device: items[i],
                    isCurrent: items[i].current ||
                        items[i].deviceId == _service.deviceId,
                    isRemoving: _removingId == items[i].id,
                    onRemove: _busy ? null : () => _remove(items[i]),
                  ),
                );
              }),
            ),
            if (widget.limitReached) ...[
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                child: AppButton(
                  label: 'devices_continue'.tr,
                  isLoading: _continuing,
                  onPressed: _busy ? null : _continue,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: AppButton(
                  label: 'logout'.tr,
                  isOutlined: true,
                  isLoading: _loggingOut,
                  onPressed: _busy ? null : _logout,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({
    required this.device,
    required this.isCurrent,
    required this.isRemoving,
    required this.onRemove,
  });

  final UserDevice device;
  final bool isCurrent;
  final bool isRemoving;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final secondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final lastSeen = device.lastSeenAt;
    final subtitle = [
      if (device.platform != null) device.platform!,
      if (lastSeen != null)
        'devices_last_seen'.trParams({
          'date': '${lastSeen.day.toString().padLeft(2, '0')}.'
              '${lastSeen.month.toString().padLeft(2, '0')}.${lastSeen.year}',
        }),
    ].join(' · ');

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.04)
            : AppColors.sky.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(AppIcons.mobile, color: AppColors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  device.name?.isNotEmpty == true
                      ? device.name!
                      : 'devices_unknown'.tr,
                  style: textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    style: textTheme.bodySmall?.copyWith(color: secondary),
                  ),
              ],
            ),
          ),
          if (isCurrent)
            Text(
              'devices_current'.tr,
              style: textTheme.labelMedium?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            )
          else if (isRemoving)
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator.adaptive(strokeWidth: 2),
            )
          else
            IconButton(
              onPressed: onRemove,
              icon: const Icon(AppIcons.trash, color: AppColors.error),
            ),
        ],
      ),
    );
  }
}
