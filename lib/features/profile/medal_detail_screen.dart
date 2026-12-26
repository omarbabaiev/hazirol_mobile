import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';

import '../achievements/achievement_store.dart';
import '../achievements/medals.dart';
import '../achievements/widgets/collection_detail.dart';
import '../achievements/widgets/medal_art.dart';

class MedalDetailScreen extends StatelessWidget {
  const MedalDetailScreen(
      {super.key,
      required this.medal,
      required this.earned,
      required this.report});

  final Medal medal;
  final bool earned;
  final AchievementReport report;

  @override
  Widget build(BuildContext context) {
    return CollectionDetail(
      category: 'Medal',
      title: medal.title,
      earned: earned,
      status: earned ? 'Qazanılıb' : 'Kilidlidir',
      accent: medal.accent,
      artBuilder: (size, spin) => spin
          ? SpinningMedal(medal, size: size)
          : MedalArt(medal, locked: !earned, size: size),
      progress: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('İrəliləyiş',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
        for (final goal in medal.goals)
          _GoalProgress(
            goal: goal,
            value:
                earned ? goal.$2 : report.byId(goal.$1).value.clamp(0, goal.$2),
          ),
      ]),
    );
  }
}

class _GoalProgress extends StatelessWidget {
  const _GoalProgress({required this.goal, required this.value});
  final MedalGoal goal;
  final int value;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final done = value == goal.$2;
    return Padding(
        padding: const EdgeInsets.only(top: 18),
        child: Column(children: [
          Row(children: [
            Expanded(
                child: Text(goal.$3,
                    style: text.bodyLarge
                        ?.copyWith(fontWeight: FontWeight.w600, height: 1.25))),
            const SizedBox(width: 12),
            if (done)
              Icon(Icons.check_circle_rounded, color: p.success)
            else
              Text('$value / ${goal.$2}',
                  style: text.labelLarge
                      ?.copyWith(color: p.muted, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 10),
          ChunkyProgressBar(
              value: value / goal.$2,
              height: 15,
              color: done ? p.success : p.primary),
        ]));
  }
}
