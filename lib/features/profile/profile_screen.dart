import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:hazirol_mobile/features/rewards/demo/reward_demo.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_exit_dialog.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_refresh_scroll_view.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/subject_visuals.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/widgets/streak_chest.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/track_picker_sheet.dart';
import 'package:hazirol_mobile/data/models/exam_track.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import 'profile_achievements.dart';
import 'profile_friends.dart';
import 'profile_invite.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _settings = GlobalKey();
  static const _avatars = [
    'mascot_fox',
    'mascot_fox_study',
    'mascot_fox_celebrate'
  ];

  Future<void> _chooseAvatar(String key, String current) async {
    final store = AppScope.of(context).profileStore;
    final choice = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
            child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('İzini seç',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 20),
                  Row(children: [
                    for (final item in _avatars)
                      Expanded(
                          child: InkWell(
                              onTap: () => Navigator.pop(context, item),
                              child: Container(
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                        width: 2,
                                        color: current == item
                                            ? context.palette.primary
                                            : context.palette.border)),
                                child: AspectRatio(
                                    aspectRatio: 1,
                                    child: Image.asset(
                                        'assets/images/$item.png',
                                        semanticLabel: const [
                                          'Salam',
                                          'Dərs',
                                          'Qələbə'
                                        ][_avatars.indexOf(item)])),
                              )))
                  ]),
                ]))));
    if (choice == null || !mounted) return;
    await store.write(key, choice);
    if (mounted) setState(() {});
  }

  bool _isLoggingOut = false;

  String _providerLabel(AuthProviderType provider) {
    return switch (provider) {
      AuthProviderType.apple => 'Apple hesabı',
      AuthProviderType.google => 'Google hesabı',
      AuthProviderType.email => 'E-poçt hesabı',
    };
  }

  Future<void> _confirmLogout(BuildContext context) async {
    if (_isLoggingOut) return;
    final auth = AppScope.of(context).authRepository;

    final confirm = await showIziExitDialog(
      context,
      title: 'Hesabdan çıxmaq istəyirsən?',
      signingOut: true,
      message:
          'İstənilən vaxt yenidən daxil olub qaldığın yerdən davam edə bilərsən.',
    );
    if (confirm == true && mounted) {
      setState(() => _isLoggingOut = true);
      try {
        await auth.logout();
      } finally {
        if (mounted) setState(() => _isLoggingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final palette = context.palette;
    final isDark = palette.brightness == Brightness.dark;

    return ListenableBuilder(
        listenable: Listenable.merge([
          deps.authRepository.changes,
          deps.progressRepository.changes,
          deps.rewards,
        ]),
        builder: (context, _) {
          final user = deps.authRepository.currentUser;
          if (user == null) return const SizedBox.shrink();

          final track = deps.catalogRepository.trackById(user.activeTrackId) ??
              const ExamTrack(
                id: '',
                code: '',
                name: 'İmtahan istiqaməti',
                subtitle: '',
                accentKey: 'informatics',
                iconKey: 'cpu',
                ordinal: 0,
              );
          final accent = palette.accentFor(track.accentKey);
          final dailySolved = deps.progressRepository.getDailySolvedCount();
          final wallet = deps.rewards.state;
          final goalProgress = user.dailyGoalQuestions == 0
              ? 0.0
              : (dailySolved / user.dailyGoalQuestions).clamp(0.0, 1.0);

          final avatarKey = 'profile.avatar.${user.id}';
          final avatar = deps.profileStore.read<String>(avatarKey);
          final selected = _avatars.contains(avatar) ? avatar! : _avatars.first;
          final tests = deps.progressRepository.getCompletedQuizzesCount();
          final handle = publicHandle(user);
          final text = Theme.of(context).textTheme;
          return Scaffold(
              backgroundColor: palette.canvas,
              appBar: AppBar(
                  backgroundColor: palette.surface,
                  scrolledUnderElevation: 0,
                  leading: const CloseButton(),
                  centerTitle: true,
                  title: Text(user.fullName,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  actions: [
                    IconButton(
                        tooltip: 'Ayarlar',
                        icon: const Icon(Icons.settings_outlined),
                        onPressed: () {
                          final target = _settings.currentContext;
                          if (target != null) {
                            Scrollable.ensureVisible(target,
                                duration: const Duration(milliseconds: 350),
                                curve: Curves.easeOut);
                          }
                        })
                  ]),
              body: SafeArea(
                  top: false,
                  child: IziRefreshScrollView.single(
                    onRefresh: deps.rewards.refreshCoins,
                    padding: EdgeInsets.zero,
                    child: Column(children: [
                      Container(
                          width: double.infinity,
                          color: palette.surface,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.only(top: 6, bottom: 14),
                          child: Semantics(
                              button: true,
                              label: 'Avatarı dəyiş',
                              child: GestureDetector(
                                  onTap: () =>
                                      _chooseAvatar(avatarKey, selected),
                                  child: Stack(
                                      alignment: Alignment.bottomRight,
                                      children: [
                                        AnimatedSwitcher(
                                            duration: const Duration(
                                                milliseconds: 220),
                                            child: Image.asset(
                                                'assets/images/$selected.png',
                                                key: ValueKey(selected),
                                                height: 168,
                                                width: 206,
                                                fit: BoxFit.contain)),
                                        CircleAvatar(
                                            backgroundColor: palette.canvas,
                                            radius: 23,
                                            child: CircleAvatar(
                                                radius: 19,
                                                backgroundColor:
                                                    palette.primary,
                                                child: const Icon(
                                                    Icons.edit_rounded,
                                                    size: 19,
                                                    color:
                                                        AppColors.lightText))),
                                      ])))),
                      Padding(
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 36),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (handle.isNotEmpty) ...[
                                  Text(handle,
                                      style: text.titleMedium
                                          ?.copyWith(color: palette.muted)),
                                  const SizedBox(height: 12)
                                ],
                                Row(children: [
                                  _ProfileStat(
                                      AppIconAssets.nodeBook, '$tests', 'Test'),
                                  _ProfileStat(AppIconAssets.xpGem,
                                      '${user.xpPoints}', 'XP'),
                                  _ProfileStat(AppIconAssets.iziDailyChest,
                                      '${wallet.balance}', 'Coin'),
                                ]),
                                const SizedBox(height: 18),
                                ProfileFriends(
                                    key: ValueKey(user.id), user: user),
                                const SizedBox(height: 24),
                                ProfileAchievements(
                                    tests: tests,
                                    xp: user.xpPoints,
                                    streak: user.longestStreak > wallet.streak
                                        ? user.longestStreak
                                        : wallet.streak),
                                const SizedBox(height: 26),
                                Text('Hazırlığım', style: text.titleLarge),
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.all(AppSpacing.lg),
                                  decoration: BoxDecoration(
                                      color: palette.surface,
                                      borderRadius:
                                          BorderRadius.circular(AppRadius.lg),
                                      border: Border.all(
                                          color: palette.border, width: 1.5)),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                            color:
                                                accent.tint(palette.brightness),
                                            borderRadius: BorderRadius.circular(
                                                AppRadius.md)),
                                        child: AppSvgIcon(
                                          subjectSvgFor(track.iconKey),
                                          size: 24,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.md),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Aktiv istiqamət',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyMedium
                                                  ?.copyWith(
                                                    color: palette.muted,
                                                    fontSize: 12,
                                                  ),
                                            ),
                                            Text(
                                              track.name,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (deps.catalogRepository.cachedTracks
                                              .length >
                                          1)
                                        TextButton(
                                          onPressed: () => showTrackPickerSheet(
                                            context,
                                            activeTrackId: user.activeTrackId,
                                          ),
                                          child: Text(
                                            'Dəyiş',
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelLarge
                                                ?.copyWith(
                                                    color: accent.primary),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                Container(
                                  padding: const EdgeInsets.all(AppSpacing.lg),
                                  decoration: BoxDecoration(
                                    color: palette.surface,
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.lg),
                                    border: Border.all(
                                        color: palette.border, width: 1.5),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      InkWell(
                                        onTap: () => showStreakChest(context),
                                        child: Row(children: [
                                          RewardAnimation(
                                              RewardMotion.streak(
                                                  wallet.streak),
                                              size: 32),
                                          const SizedBox(width: AppSpacing.sm),
                                          Expanded(
                                              child: Text(
                                            wallet.canRepair
                                                ? 'Seriyanı bərpa et'
                                                : '${wallet.streak} günlük seriya',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium,
                                          )),
                                          const PhosphorIcon(
                                              PhosphorIconsBold.caretRight),
                                        ]),
                                      ),
                                      const Divider(height: 24),
                                      Row(
                                        children: [
                                          if (goalProgress >= 1)
                                            const RewardAnimation(
                                                RewardMotion.goal,
                                                size: 30)
                                          else
                                            const AppSvgIcon(
                                              AppIconAssets.streakFlame,
                                              size: 20,
                                            ),
                                          const SizedBox(width: AppSpacing.sm),
                                          Expanded(
                                              child: Text(
                                            'Günlük hədəf',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium,
                                          )),
                                          const SizedBox(width: AppSpacing.sm),
                                          Flexible(
                                              child: Align(
                                                  alignment:
                                                      Alignment.centerRight,
                                                  child: Text(
                                                    '$dailySolved / ${user.dailyGoalQuestions} sual',
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .labelLarge
                                                        ?.copyWith(
                                                          color:
                                                              palette.primary,
                                                          fontSize: 13,
                                                        ),
                                                  ))),
                                        ],
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      ChunkyProgressBar(
                                        value: goalProgress,
                                        color: palette.warning,
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      Row(
                                        children: [
                                          for (final goal in const [
                                            10,
                                            20,
                                            30
                                          ]) ...[
                                            if (goal != 10)
                                              const SizedBox(
                                                  width: AppSpacing.sm),
                                            Expanded(
                                              child: _GoalChip(
                                                goal: goal,
                                                selected:
                                                    user.dailyGoalQuestions ==
                                                        goal,
                                                onTap: () => deps.authRepository
                                                    .updateDailyGoal(goal),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                if (user.diagnosticScorePercent != null)
                                  Text(
                                      'İlk yoxlama: ${user.diagnosticScorePercent}%',
                                      style: text.titleMedium),
                                const SizedBox(height: 22),
                                Text('Ayarlar',
                                    key: _settings, style: text.titleLarge),
                                const SizedBox(height: 8),
                                Text(user.email, style: text.titleMedium),
                                Text(_providerLabel(user.provider),
                                    style: text.bodyMedium
                                        ?.copyWith(color: palette.muted)),
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.lg,
                                    vertical: AppSpacing.sm,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.surface,
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.lg),
                                    border: Border.all(
                                        color: palette.border, width: 1.5),
                                  ),
                                  child: Column(
                                    children: [
                                      ValueListenableBuilder<bool>(
                                          valueListenable: AppHaptics.enabled,
                                          builder: (context, enabled, _) =>
                                              SwitchListTile(
                                                  contentPadding:
                                                      EdgeInsets.zero,
                                                  secondary: Icon(
                                                      Icons.vibration,
                                                      color: palette.ink),
                                                  title: Text('Titrəmə',
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .titleMedium),
                                                  value: enabled,
                                                  onChanged:
                                                      AppHaptics.toggle)),
                                      const Divider(height: 1),
                                      ValueListenableBuilder<bool>(
                                          valueListenable: Sfx.enabled,
                                          builder: (context, value, child) =>
                                              SwitchListTile(
                                                  contentPadding:
                                                      EdgeInsets.zero,
                                                  secondary: Icon(
                                                      value
                                                          ? Icons
                                                              .volume_up_rounded
                                                          : Icons
                                                              .volume_off_rounded,
                                                      color: palette.ink),
                                                  title: Text('Səs effektləri',
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .titleMedium),
                                                  value: value,
                                                  onChanged: Sfx.toggle)),
                                      const Divider(height: 1),
                                      SwitchListTile(
                                        contentPadding: EdgeInsets.zero,
                                        secondary: PhosphorIcon(
                                          PhosphorIconsDuotone.bell,
                                          color: palette.ink,
                                        ),
                                        title: Text(
                                          'Bildiriş xatırlatmaları',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                        value: user.remindersEnabled,
                                        onChanged: (enabled) => deps
                                            .authRepository
                                            .updateRemindersEnabled(enabled),
                                      ),
                                      const Divider(height: 1),
                                      SwitchListTile(
                                        contentPadding: EdgeInsets.zero,
                                        secondary: PhosphorIcon(
                                          isDark
                                              ? PhosphorIconsDuotone.sun
                                              : PhosphorIconsDuotone.moon,
                                          color: palette.ink,
                                        ),
                                        title: Text(
                                          'Tünd tema',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                        value: isDark,
                                        onChanged: (_) => deps.themeController
                                            .toggle(palette.brightness),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xxl),
                                if (kDebugMode) ...[
                                  TactileButton(
                                    label: 'Mükafat demosu',
                                    icon: PhosphorIconsBold.gift,
                                    onPressed: () => Navigator.of(context,
                                            rootNavigator: true)
                                        .push(MaterialPageRoute<void>(
                                      builder: (_) => const RewardDemo(),
                                    )),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                ],
                                TactileButton(
                                  label: 'Hesabdan çıx',
                                  icon: PhosphorIconsBold.signOut,
                                  variant: TactileButtonVariant.neutral,
                                  onPressed: _isLoggingOut
                                      ? null
                                      : () => _confirmLogout(context),
                                ),
                              ])),
                    ]),
                  )));
        });
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat(this.asset, this.value, this.label);
  final String asset, value, label;
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
        child: Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        AppSvgIcon(asset, size: 25),
        const SizedBox(width: 5),
        Flexible(
            child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, style: text.titleLarge))),
      ]),
      Text(label,
          style: text.labelLarge?.copyWith(color: context.palette.muted)),
    ]));
  }
}

class _GoalChip extends StatelessWidget {
  const _GoalChip({
    required this.goal,
    required this.selected,
    required this.onTap,
  });

  final int goal;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm + 2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? palette.primary : palette.canvas,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected ? palette.primary : palette.borderStrong,
            width: 1.5,
          ),
        ),
        child: Text(
          '$goal sual',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontSize: 13,
                color: selected ? Colors.white : palette.ink,
              ),
        ),
      ),
    );
  }
}
