import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_panel_skeletons.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import 'settings_widgets.dart';

class ActiveDevicesScreen extends StatefulWidget {
  const ActiveDevicesScreen({super.key});

  @override
  State<ActiveDevicesScreen> createState() => _ActiveDevicesScreenState();
}

class _ActiveDevicesScreenState extends State<ActiveDevicesScreen> {
  DevicesSnapshot? _snapshot;
  bool _loading = true;
  String? _removingId;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final auth = AppScope.of(context).authRepository;
    if (auth is! ApiAuthRepository) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final snap = await auth.fetchDevicesSnapshot();
      if (!mounted) return;
      setState(() => _snapshot = snap ?? const DevicesSnapshot());
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Cihazlar yüklənmədi. İnterneti yoxla.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _remove(RegisteredDevice device) async {
    final auth = AppScope.of(context).authRepository;
    if (auth is! ApiAuthRepository || _removingId != null) return;
    final confirmed = await confirmRemoval(
      context,
      title: 'Cihazı çıxaraq?',
      message: device.current
          ? 'Bu cihazdan hesabın bağlanacaq və yenidən daxil olmalısan.'
          : '“${_deviceTitle(device)}” cihazının sessiyası sonlandırılacaq.',
      action: 'Çıxar',
    );
    if (confirmed != true || !mounted) return;
    setState(() => _removingId = device.id);
    try {
      final result = await auth.removeDevice(device.id);
      if (!mounted) return;
      if (device.current) {
        await auth.logout();
        return;
      }
      if (result != null) {
        setState(() => _snapshot = DevicesSnapshot.fromJson(result));
      } else {
        await _load();
      }
      if (mounted) showIziNotice(context, 'Cihaz sessiyası bağlandı.');
    } on ApiException catch (e) {
      if (mounted) showIziNotice(context, e.message);
    } catch (_) {
      if (mounted) showIziNotice(context, 'Cihazı çıxarmaq alınmadı.');
    } finally {
      if (mounted) setState(() => _removingId = null);
    }
  }

  String _deviceTitle(RegisteredDevice device) {
    if (device.name.trim().isNotEmpty) return device.name.trim();
    return switch (device.platform) {
      'IOS' => 'iOS cihazı',
      'ANDROID' => 'Android cihazı',
      'WEB' => 'Veb brauzer',
      _ => 'Cihaz',
    };
  }

  IconData _deviceIcon(RegisteredDevice device) => switch (device.platform) {
        'IOS' || 'ANDROID' => PhosphorIconsDuotone.deviceMobile,
        'WEB' => PhosphorIconsDuotone.desktop,
        _ => PhosphorIconsDuotone.devices,
      };

  String _formatLastSeen(DateTime? dt) {
    if (dt == null) return 'Aktiv';
    final local = dt.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return 'Son giriş: $d.$m.${local.year} · $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final devices = _snapshot?.devices ?? const <RegisteredDevice>[];
    final otherCount = devices.where((d) => !d.current).length;

    return SettingsPage(title: 'Aktiv cihazlar', children: [
      const SettingsHeading('TƏHLÜKƏSİZLİK', first: true),
      if (_loading)
        const IziFaqSkeleton()
      else if (_error != null) ...[
        Text(_error!, style: text.bodyMedium),
        const SizedBox(height: 12),
        TactileButton(
          label: 'Yenidən cəhd et',
          height: 48,
          onPressed: _load,
        ),
      ] else ...[
        if (otherCount > 0) ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: p.errorTint,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: p.error.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                Icon(PhosphorIconsBold.warning, color: p.error, size: 20),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Hesabında $otherCount başqa aktiv cihaz var. Tanımadığın cihazları dərhal çıxar.',
                    style: text.bodySmall?.copyWith(color: p.ink),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (_snapshot?.limit != null || _snapshot?.removalsLeft != null) ...[
          Text(
            [
              if (_snapshot?.limit != null)
                'Cihaz limiti: ${_snapshot!.limit}',
              if (_snapshot?.removalsLeft != null)
                'Bu ay qalan çıxarma: ${_snapshot!.removalsLeft}',
            ].join(' · '),
            style: text.bodySmall?.copyWith(color: p.muted),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (devices.isEmpty)
          Text(
            'Qeydiyyatda olan aktiv cihaz tapılmadı.',
            style: text.bodyMedium?.copyWith(color: p.muted),
          )
        else
          for (final device in devices)
            Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: device.current ? settingsControl(context) : p.border,
                  width: device.current ? 1.8 : 1.2,
                ),
              ),
              child: Row(
                children: [
                  PhosphorIcon(
                    _deviceIcon(device),
                    size: 26,
                    color: device.current ? settingsControl(context) : p.ink,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                _deviceTitle(device),
                                style: settingsLabel(context)
                                    .copyWith(fontSize: 16),
                              ),
                            ),
                            if (device.current) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: settingsControl(context)
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'Bu cihaz',
                                  style: text.labelSmall?.copyWith(
                                    color: settingsActionInk(context),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatLastSeen(
                            device.lastSeenAt ?? device.registeredAt,
                          ),
                          style: text.bodySmall?.copyWith(color: p.muted),
                        ),
                      ],
                    ),
                  ),
                  if (device.id.isNotEmpty && !device.current)
                    TextButton(
                      onPressed:
                          _removingId != null ? null : () => _remove(device),
                      child: Text(
                        _removingId == device.id ? '...' : 'Çıxar',
                        style: TextStyle(color: p.error),
                      ),
                    ),
                ],
              ),
            ),
      ],
    ]);
  }
}
