import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_time_picker.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:hazirol_mobile/core/network/push_notifications.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_notification_preview.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/data/models/study_preferences.dart';
import 'settings_widgets.dart';

class NotificationSettings extends StatelessWidget {
  const NotificationSettings({super.key});
  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final prefs = deps.studyPreferences;
    return ListenableBuilder(
        listenable: Listenable.merge([
          deps.authRepository.changes,
          prefs,
          PushNotificationCoordinator.reminderTimeVersion,
        ]),
        builder: (_, __) {
          final user = deps.authRepository.currentUser;
          if (user == null) return const SizedBox.shrink();
          final time = PushNotificationCoordinator.readReminderTime(
            deps.profileStore,
          );
          final timeLabel = PushNotificationCoordinator.formatReminderTime(
            time.hour,
            time.minute,
          );
          return SettingsPage(title: 'Bildirişlər', children: [
            SettingsRow('Xatırlatmalar',
                description:
                    'İzi hər gün saat $timeLabel-da məşqi xatırlatsın.',
                status: user.remindersEnabled ? null : 'Xatırlatma söndürülüb',
                onTap: () => openSettings(context, const _Reminders())),
            const SettingsHeading('TƏTBİQDƏ'),
            for (final entry in const [
              (
                'Reytinq',
                'Həftəlik sıralamada irəliləyəndə və yeni liqaya keçəndə xəbər ver.',
                StudyOption.rankings
              ),
              (
                'Seriya',
                'Günün ilk testindən sonra seriyamı göstər.',
                StudyOption.streak
              ),
              (
                'Kurslar',
                'Testi və ya mövzunu tamamlayanda irəliləyişimi göstər.',
                StudyOption.courseProgress
              ),
            ])
              SettingsRow(entry.$1,
                  description: entry.$2,
                  status: !prefs.enabled(entry.$3)
                      ? 'Söndürülüb'
                      : entry.$3 != StudyOption.rankings &&
                              !prefs.enabled(StudyOption.results)
                          ? 'Qısa icmal söndürülüb'
                          : null,
                  onTap: () => openSettings(context,
                      _InAppNotification(entry.$1, entry.$2, entry.$3))),
          ]);
        });
  }
}

class _InAppNotification extends StatelessWidget {
  const _InAppNotification(this.title, this.description, this.option);
  final String title, description;
  final StudyOption option;
  @override
  Widget build(BuildContext context) {
    final prefs = AppScope.of(context).studyPreferences;
    return ListenableBuilder(
        listenable: prefs,
        builder: (_, __) => SettingsPage(title: title, children: [
              const SettingsHeading('TƏTBİQDƏ', first: true),
              StudyToggle('Bildirişi göstər', option),
              Text(description),
              if (option != StudyOption.rankings &&
                  !prefs.enabled(StudyOption.results)) ...[
                const SizedBox(height: 20),
                Text('Bu bildiriş testdən sonrakı qısa icmalda görünür.',
                    style: TextStyle(color: context.palette.muted)),
                const StudyToggle(
                    'Testdən sonra qısa icmal', StudyOption.results),
              ],
            ]));
  }
}

class _Reminders extends StatefulWidget {
  const _Reminders();
  @override
  State<_Reminders> createState() => _RemindersState();
}

class _RemindersState extends State<_Reminders> {
  bool _changing = false;

  Future<void> _pickReminderTime(
    BuildContext context, {
    required int currentHour,
    required int currentMinute,
  }) async {
    final deps = AppScope.of(context);
    final picked = await showIziTimePicker(
      context,
      initialTime: TimeOfDay(hour: currentHour, minute: currentMinute),
    );
    if (picked == null || !context.mounted) return;
    setState(() => _changing = true);
    try {
      final push = PushNotificationCoordinator.active;
      if (push != null) {
        await push.setReminderTime(
          picked.hour,
          picked.minute,
          store: deps.profileStore,
        );
      } else {
        await PushNotificationCoordinator.writeReminderTime(
          deps.profileStore,
          picked.hour,
          picked.minute,
        );
      }
    } catch (_) {
      if (context.mounted) {
        showIziNotice(
          context,
          'Xatırlatma saatı yadda saxlanılmadı. Yenidən cəhd et.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _changing = false);
      } else {
        _changing = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final auth = deps.authRepository;
    return ListenableBuilder(
        listenable: Listenable.merge([
          auth.changes,
          PushNotificationCoordinator.reminderTimeVersion,
        ]),
        builder: (context, _) {
          final user = auth.currentUser;
          if (user == null) return const SizedBox.shrink();
          final time = PushNotificationCoordinator.readReminderTime(
            deps.profileStore,
          );
          final timeLabel = PushNotificationCoordinator.formatReminderTime(
            time.hour,
            time.minute,
          );
          return SettingsPage(title: 'Xatırlatmalar', children: [
            const SizedBox(height: 12),
            SettingsToggle('Gündəlik xatırlatmalar',
                value: user.remindersEnabled,
                onChanged: _changing
                    ? null
                    : (value) async {
                        if (_changing) return;
                        setState(() => _changing = true);
                        try {
                          final id = user.accountKey;
                          final push = PushNotificationCoordinator.active;
                          if (value &&
                              push != null &&
                              !await push.allowStudy()) {
                            if (context.mounted) {
                              showIziNotice(context,
                                  'Cihazın ayarlarında bildirişlərə icazə ver.');
                            }
                            return;
                          }
                          if (auth.currentUser?.accountKey == id) {
                            await auth.updateRemindersEnabled(value);
                            if (value &&
                                push != null &&
                                !await push.reminderReady &&
                                context.mounted &&
                                auth.currentUser?.accountKey == id) {
                              showIziNotice(context,
                                  'Xatırlatma qurulmadı. Bildiriş ayarlarını yoxlayıb yenidən cəhd et.');
                            }
                          }
                        } catch (_) {
                          if (context.mounted) {
                            showIziNotice(context,
                                'Bildiriş ayarı yadda saxlanılmadı. Yenidən cəhd et.');
                          }
                        } finally {
                          if (mounted) {
                            setState(() => _changing = false);
                          } else {
                            _changing = false;
                          }
                        }
                      }),
            const SizedBox(height: 12),
            IziReminderTimeChip(
              timeLabel: timeLabel,
              onTap: _changing
                  ? null
                  : () => _pickReminderTime(
                        context,
                        currentHour: time.hour,
                        currentMinute: time.minute,
                      ),
            ),
            const SizedBox(height: 12),
            Text(
                'Hər gün saat $timeLabel-da bildiriş ala bilərsən. Çatdırılma cihazın ayarlarından asılıdır.',
                style: TextStyle(color: context.palette.muted)),
            const SettingsHeading('BİLDİRİŞ NÜMUNƏSİ'),
            IziNotificationPreviewCard(timeLabel: timeLabel),
            if (kDebugMode) ...[
              const SizedBox(height: 18),
              TactileButton(
                  label: 'Test bildirişi göndər',
                  variant: TactileButtonVariant.neutral,
                  onPressed: () async {
                    try {
                      final push = PushNotificationCoordinator.active;
                      if (push == null || !await push.allowStudy()) {
                        if (context.mounted) {
                          showIziNotice(context, 'Bildirişlərə icazə ver.');
                        }
                        return;
                      }
                      await push.showDebugPreviewNotification();
                    } catch (_) {
                      if (context.mounted) {
                        showIziNotice(context, 'Bildiriş göndərilmədi.');
                      }
                    }
                  }),
            ]
          ]);
        });
  }
}
