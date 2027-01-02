import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_time_picker.dart';
import 'package:hazirol_mobile/core/network/notification_route.dart';
import 'package:hazirol_mobile/core/network/push_notifications.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/models/study_preferences.dart';
import 'settings_widgets.dart';

enum _ReminderScope { all, daily, weekly, offers }

class NotificationSettings extends StatefulWidget {
  const NotificationSettings({super.key});
  @override
  State<NotificationSettings> createState() => _NotificationSettingsState();
}

class _NotificationSettingsState extends State<NotificationSettings> {
  bool _changing = false;

  Future<void> _setReminders(bool value,
      [_ReminderScope scope = _ReminderScope.all]) async {
    final deps = AppScope.of(context);
    final auth = deps.authRepository;
    final user = auth.currentUser;
    if (_changing || user == null) return;
    setState(() => _changing = true);
    try {
      final push = PushNotificationCoordinator.active;
      if (value && push != null && !await push.allowStudy()) {
        if (mounted) {
          showIziNotice(context, 'Cihazın ayarlarında bildirişlərə icazə ver.');
        }
        return;
      }
      if (auth.currentUser?.accountKey != user.accountKey) return;
      final all = scope == _ReminderScope.all;
      final daily = all || scope == _ReminderScope.daily;
      final weekly = all || scope == _ReminderScope.weekly;
      final offers = all || scope == _ReminderScope.offers;
      if (auth is ApiAuthRepository) {
        await auth.updatePushSettings(
          streak: daily ? value : null,
          study: weekly ? value : null,
          offers: offers ? value : null,
        );
        if (auth.currentUser?.id != user.id) return;
        if (daily) await deps.studyPreferences.setRemindersEnabled(value);
      } else {
        if (weekly) {
          await deps.profileStore
              .write(PushNotificationCoordinator.weeklyKey(user.id), value);
        }
        if (offers) {
          await deps.profileStore
              .write(ApiAuthRepository.offersPushKey(user.id), value);
        }
        if (auth.currentUser?.id != user.id) return;
        if (daily) await auth.updateRemindersEnabled(value);
      }
      if (all && auth.currentUser?.id == user.id) {
        await NotificationPreferencesStore.setAllGranular(
          deps.profileStore,
          user.id,
          value,
        );
        if (!value) {
          await push?.cancelScheduledExtras();
        }
      }
      if (!daily || auth.currentUser?.id != user.id) return;
      if (scope == _ReminderScope.all) {
        await deps.studyPreferences.setNotifications(value);
      }
      if (value && push != null && !await push.reminderReady && mounted) {
        showIziNotice(context,
            'Xatırlatma qurulmadı. Bildiriş ayarlarını yoxlayıb yenidən cəhd et.');
      }
    } catch (_) {
      if (mounted) {
        showIziNotice(
            context, 'Bildiriş ayarı yadda saxlanılmadı. Yenidən cəhd et.');
      }
    } finally {
      if (mounted) setState(() => _changing = false);
    }
  }

  Future<void> _setGranularCategory(
    NotificationCategory category,
    bool value,
  ) async {
    final deps = AppScope.of(context);
    final user = deps.authRepository.currentUser;
    if (_changing || user == null) return;
    setState(() => _changing = true);
    try {
      await NotificationPreferencesStore.setCategoryEnabled(
        deps.profileStore,
        user.id,
        category,
        value,
      );
      if (category == NotificationCategory.energyAndRewards && !value) {
        await PushNotificationCoordinator.active?.syncEnergyFullReminder(
          userId: user.id,
          fullAt: null,
          isFull: true,
        );
      } else if (category == NotificationCategory.friendStreaks && !value) {
        await PushNotificationCoordinator.active?.syncFriendStreakRiskReminder(
          userId: user.id,
          dayOrdinal: 0,
          pendingPartnerNames: const [],
          anyPartnerDoneToday: false,
        );
      }
      PushNotificationCoordinator.reminderTimeVersion.value++;
    } catch (_) {
      if (mounted) showIziNotice(context, 'Ayar yadda saxlanmadı.');
    } finally {
      if (mounted) setState(() => _changing = false);
    }
  }

  Future<void> _setQuietEnabled(bool value) async {
    final deps = AppScope.of(context);
    final user = deps.authRepository.currentUser;
    if (_changing || user == null) return;
    setState(() => _changing = true);
    try {
      await NotificationPreferencesStore.setQuietHours(
        deps.profileStore,
        user.id,
        enabled: value,
      );
      PushNotificationCoordinator.reminderTimeVersion.value++;
    } catch (_) {
      if (mounted) showIziNotice(context, 'Sakit saat ayarı saxlanmadı.');
    } finally {
      if (mounted) setState(() => _changing = false);
    }
  }

  Future<void> _pickQuietTime(
    BuildContext context, {
    required bool isStart,
    required String current,
  }) async {
    final deps = AppScope.of(context);
    final userId = deps.authRepository.currentUser?.id;
    if (_changing || userId == null) return;
    final initial = TimeOfDay(
      hour: int.parse(current.substring(0, 2)),
      minute: int.parse(current.substring(3, 5)),
    );
    final picked = await showIziTimePicker(context, initialTime: initial);
    if (picked == null ||
        !context.mounted ||
        deps.authRepository.currentUser?.id != userId) {
      return;
    }
    setState(() => _changing = true);
    try {
      final formatted = PushNotificationCoordinator.formatReminderTime(
        picked.hour,
        picked.minute,
      );
      await NotificationPreferencesStore.setQuietHours(
        deps.profileStore,
        userId,
        start: isStart ? formatted : null,
        end: isStart ? null : formatted,
      );
      PushNotificationCoordinator.reminderTimeVersion.value++;
    } catch (_) {
      if (context.mounted) {
        showIziNotice(context, 'Sakit saat vaxtı saxlanmadı.');
      }
    } finally {
      if (mounted) {
        setState(() => _changing = false);
      } else {
        _changing = false;
      }
    }
  }

  Future<void> _pickReminderTime(
    BuildContext context, {
    required int currentHour,
    required int currentMinute,
  }) async {
    final deps = AppScope.of(context);
    final userId = deps.authRepository.currentUser?.id;
    if (_changing || userId == null) return;
    final picked = await showIziTimePicker(
      context,
      initialTime: TimeOfDay(hour: currentHour, minute: currentMinute),
    );
    if (picked == null ||
        !context.mounted ||
        deps.authRepository.currentUser?.id != userId) {
      return;
    }
    setState(() => _changing = true);
    try {
      await deps.studyPreferences.setReminderTime(
        PushNotificationCoordinator.formatReminderTime(
            picked.hour, picked.minute),
      );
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

  Future<void> _setOption(StudyOption option, bool value) async {
    if (_changing) return;
    setState(() => _changing = true);
    try {
      await AppScope.of(context).studyPreferences.setEnabled(option, value);
    } catch (_) {
      if (mounted) showIziNotice(context, 'Ayar yadda saxlanmadı.');
    } finally {
      if (mounted) setState(() => _changing = false);
    }
  }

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
            user.id,
          );
          final timeLabel = PushNotificationCoordinator.formatReminderTime(
            time.hour,
            time.minute,
          );
          final weekly = deps.profileStore
                  .read<bool>(PushNotificationCoordinator.weeklyKey(user.id)) ==
              true;
          final offers = deps.profileStore
                  .read<bool>(ApiAuthRepository.offersPushKey(user.id)) ==
              true;
          final quietEnabled = NotificationPreferencesStore.quietHoursEnabled(
            deps.profileStore,
            user.id,
          );
          final quietStart = NotificationPreferencesStore.quietHoursStart(
            deps.profileStore,
            user.id,
          );
          final quietEnd = NotificationPreferencesStore.quietHoursEnd(
            deps.profileStore,
            user.id,
          );
          final enabled = offers ||
              user.remindersEnabled ||
              weekly ||
              StudyPreferences.notificationOptions.any(prefs.enabled);
          final locked = !enabled || _changing;
          return SettingsPage(title: 'Bildirişlər', children: [
            SettingsToggle('Bütün bildirişlər',
                value: enabled, onChanged: _changing ? null : _setReminders),
            Opacity(
                opacity: locked ? 0.45 : 1,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SettingsHeading('XATIRLATMALAR', first: true),
                      SettingsToggle('Gündəlik xatırlatmalar',
                          value: user.remindersEnabled,
                          onChanged: locked
                              ? null
                              : (value) =>
                                  _setReminders(value, _ReminderScope.daily)),
                      IziReminderTimeChip(
                          timeLabel: timeLabel,
                          onTap: locked
                              ? null
                              : () => _pickReminderTime(context,
                                  currentHour: time.hour,
                                  currentMinute: time.minute)),
                      const SizedBox(height: 8),
                      SettingsToggle('Həftəlik hesabat',
                          description:
                              'Bazar ertəsi saat 09:00-da (Bakı vaxtı). Zəif mövzular və reytinq bildirişlərini də idarə edir.',
                          value: weekly,
                          onChanged: locked
                              ? null
                              : (value) =>
                                  _setReminders(value, _ReminderScope.weekly)),
                      SettingsToggle('Təkliflər',
                          description:
                              'Endirimlər və abunə planları barədə xəbər ver.',
                          value: offers,
                          onChanged: locked
                              ? null
                              : (value) =>
                                  _setReminders(value, _ReminderScope.offers)),
                      const SettingsHeading('KATEQORİYALAR'),
                      for (final category in NotificationCategory.granularOptions)
                        SettingsToggle(
                          category.label,
                          description: category.description,
                          value: NotificationPreferencesStore.isCategoryEnabled(
                            deps.profileStore,
                            user.id,
                            category,
                          ),
                          onChanged: locked
                              ? null
                              : (value) =>
                                  _setGranularCategory(category, value),
                        ),
                      const SettingsHeading('SAKİT SAATLAR'),
                      SettingsToggle(
                        'Sakit saatlar',
                        description:
                            'Bu saatlarda (Bakı vaxtı) qeyri-təcili bildirişlər səhərə təxirə salınır.',
                        value: quietEnabled,
                        onChanged: locked ? null : _setQuietEnabled,
                      ),
                      if (quietEnabled) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Başlama',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 4),
                        IziReminderTimeChip(
                          timeLabel: quietStart,
                          onTap: locked
                              ? null
                              : () => _pickQuietTime(
                                    context,
                                    isStart: true,
                                    current: quietStart,
                                  ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Bitmə',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 4),
                        IziReminderTimeChip(
                          timeLabel: quietEnd,
                          onTap: locked
                              ? null
                              : () => _pickQuietTime(
                                    context,
                                    isStart: false,
                                    current: quietEnd,
                                  ),
                        ),
                        const SizedBox(height: 8),
                      ],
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
                        SettingsToggle(entry.$1,
                            description: entry.$2,
                            value: prefs.enabled(entry.$3),
                            onChanged: locked
                                ? null
                                : (value) => _setOption(entry.$3, value)),
                      if (!prefs.enabled(StudyOption.results))
                        SettingsToggle('Testdən sonra qısa icmal',
                            description:
                                'Seriya və kurs bildirişlərini görmək üçün icmalı aktiv et.',
                            value: false,
                            onChanged: locked
                                ? null
                                : (value) =>
                                    _setOption(StudyOption.results, value)),
                      const SizedBox(height: 8),
                      Text(
                        NotificationCategory.system.description,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ])),
          ]);
        });
  }
}
