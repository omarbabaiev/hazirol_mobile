import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/data/models/study_preferences.dart';
import 'settings_widgets.dart';

class LearningSettings extends StatelessWidget {
  const LearningSettings({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
        listenable: Listenable.merge([Sfx.enabled, AppHaptics.enabled]),
        builder: (_, __) => SettingsPage(title: 'Parametrlər', children: [
              const SettingsHeading('MƏŞQ', first: true),
              SettingsToggle('Səs effektləri',
                  value: Sfx.enabled.value, onChanged: Sfx.toggle),
              SettingsToggle('Titrəmə',
                  value: AppHaptics.enabled.value,
                  onChanged: AppHaptics.toggle),
              const StudyToggle(
                  'İzi ilə motivasiya fasilələri', StudyOption.checkpoints),
              const StudyToggle(
                  'Ardıcıl düzgün cavab effektləri', StudyOption.combos),
              const StudyToggle(
                  'Testdən sonra qısa icmal', StudyOption.results),
            ]));
  }
}

class GoalSettings extends StatelessWidget {
  const GoalSettings({super.key});
  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    return ListenableBuilder(
        listenable:
            Listenable.merge([deps.authRepository.changes, deps.rewards]),
        builder: (_, __) {
          final user = deps.authRepository.currentUser;
          if (user == null) return const SizedBox.shrink();
          return SettingsPage(title: 'Gündəlik hədəf', children: [
            const SizedBox(height: 24),
            Image.asset('assets/images/mascot_fox_study.png',
                height: 124, excludeFromSemantics: true),
            const SizedBox(height: 20),
            Text('Hər gün neçə sual həll etmək istəyirsən?',
                textAlign: TextAlign.center, style: settingsLabel(context)),
            const SizedBox(height: 20),
            _DailyGoal(user),
          ]);
        });
  }
}

class _DailyGoal extends StatelessWidget {
  const _DailyGoal(this.user);
  final UserProfile user;
  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    return Column(children: [
      for (final goal in const [10, 20, 30])
        SettingsRow('$goal sual',
            trailing: Icon(
                user.dailyGoalQuestions == goal
                    ? Icons.check_circle_rounded
                    : Icons.circle_outlined,
                color: user.dailyGoalQuestions == goal
                    ? settingsControl(context)
                    : context.palette.borderStrong,
                size: 27), onTap: () async {
          try {
            await deps.rewards.checkIn();
            if (deps.authRepository.currentUser?.accountKey !=
                user.accountKey) {
              return;
            }
            await deps.authRepository.updateDailyGoal(goal);
          } catch (_) {
            if (context.mounted) {
              showIziNotice(
                  context, 'Gündəlik hədəf yenilənmədi. Yenidən cəhd et.');
            }
          }
        }),
      if (deps.rewards.state.goalFor(user.dailyGoalQuestions) !=
          user.dailyGoalQuestions)
        Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
                'Bugünkü hədəfin ${deps.rewards.state.goalFor(user.dailyGoalQuestions)} sualdır. Dəyişiklik sabahdan qüvvəyə minəcək.')),
    ]);
  }
}
