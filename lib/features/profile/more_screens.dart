import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/sounds.dart';

class PreferencesScreen extends StatelessWidget {
  const PreferencesScreen({super.key, this.notifications = false});
  final bool notifications;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final deps = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
        appBar: AppBar(
            centerTitle: true,
            title: Text(notifications ? 'Bildirişlər' : 'Ayarlar')),
        backgroundColor: p.canvas,
        body: SafeArea(
            child: Column(children: [
          Divider(color: p.border, thickness: 2, height: 20),
          Expanded(
              child: ListView(padding: const EdgeInsets.all(20), children: [
            Text(notifications ? 'XATIRLATMALAR' : 'TƏLİM VƏ GÖRÜNÜŞ',
                style: text.labelLarge
                    ?.copyWith(color: p.muted, letterSpacing: 1)),
            const SizedBox(height: 16),
            if (notifications)
              ListenableBuilder(
                  listenable: deps.authRepository.changes,
                  builder: (context, child) => SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('Gündəlik xatırlatmalar',
                            style: text.titleMedium),
                        subtitle: const Text(
                            'Günün məşqini və ardıcıl gün seriyanı unutma.'),
                        value:
                            deps.authRepository.currentUser?.remindersEnabled ??
                                false,
                        onChanged: deps.authRepository.updateRemindersEnabled,
                      ))
            else ...[
              ValueListenableBuilder(
                  valueListenable: Sfx.enabled,
                  builder: (_, enabled, child) => SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Səs effektləri', style: text.titleMedium),
                      value: enabled,
                      onChanged: Sfx.toggle)),
              ValueListenableBuilder(
                  valueListenable: AppHaptics.enabled,
                  builder: (_, enabled, child) => SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Titrəmə', style: text.titleMedium),
                      value: enabled,
                      onChanged: AppHaptics.toggle)),
              SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Tünd tema', style: text.titleMedium),
                  value: p.brightness == Brightness.dark,
                  onChanged: (_) => deps.themeController.toggle(p.brightness)),
            ],
          ])),
        ])));
  }
}
