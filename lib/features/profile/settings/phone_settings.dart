import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';

import 'settings_widgets.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

class PhoneSettings extends StatefulWidget {
  const PhoneSettings({super.key, required this.social});
  final ApiSocialRepository social;

  @override
  State<PhoneSettings> createState() => _PhoneSettingsState();
}

class _PhoneSettingsState extends State<PhoneSettings> {
  PhoneStatus? _status;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final status = await widget.social.getPhoneStatus();
      if (!mounted) return;
      setState(() {
        _status = status;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Telefon statusu yüklənmədi.';
        _loading = false;
      });
    }
  }

  Future<void> _toggleDiscoverable(bool value) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final updated = await widget.social.setPhoneDiscoverable(value);
      if (mounted) setState(() => _status = updated);
    } on ApiException catch (e) {
      if (mounted) showIziNotice(context, e.message);
    } catch (_) {
      if (mounted) showIziNotice(context, 'Ayar yenilənmədi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _unlink() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Telefon nömrəsini ayıraq?'),
        content: const Text(
          'Nömrəni ayırdıqdan sonra dostların səni telefon kontaktları ilə tapa bilməyəcək.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Ləğv et'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ayır'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final updated = await widget.social.unlinkPhone();
      if (!mounted) return;
      setState(() => _status = updated);
      showIziNotice(context, 'Telefon nömrəsi hesabdan ayrıldı.', success: true);
    } on ApiException catch (e) {
      if (mounted) showIziNotice(context, e.message);
    } catch (_) {
      if (mounted) showIziNotice(context, 'Nömrəni ayırmaq alınmadı.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final status = _status;
    return SettingsPage(
      title: 'Telefon nömrəsi',
      children: [
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null) ...[
          Text(_error!, style: TextStyle(color: p.muted)),
          const SizedBox(height: 12),
          TactileButton(label: 'Yenidən yoxla', onPressed: _load),
        ] else if (status != null) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border, width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  status.verified
                      ? 'Təsdiqlənib (${status.maskedLast4 ?? "••••"})'
                      : 'Nömrə bağlanmayıb',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'Xam telefon nömrən serverdə saxlanmır. Kontakt uyğunluğu yalnız şifrələnmiş hash ilə yoxlanılır.',
                  style: TextStyle(color: p.muted, fontSize: AppFontSize.sm),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Kontaktlarla məni tapsınlar'),
            subtitle: Text(
              'Təsdiqlənmiş nömrəsi olan istifadəçilər kontakt uyğunluğunda görünür.',
              style: TextStyle(color: p.muted, fontSize: AppFontSize.sm),
            ),
            value: status.contactDiscoverable,
            onChanged: _busy ? null : _toggleDiscoverable,
          ),
          if (status.verified) ...[
            const SizedBox(height: 16),
            TactileButton(
              label: 'Nömrəni hesabdan ayır',
              variant: TactileButtonVariant.neutral,
              onPressed: _busy ? null : _unlink,
            ),
          ],
        ],
      ],
    );
  }
}
