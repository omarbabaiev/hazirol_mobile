import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/widgets/app_segmented_tabs.dart';
import 'package:hazirol_mobile/data/models/leaderboard_models.dart';

class LeaderboardPeriodTabs extends StatelessWidget {
  final LeaderboardPeriod selected;
  final ValueChanged<LeaderboardPeriod> onChanged;

  const LeaderboardPeriodTabs({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final periods = LeaderboardPeriod.values;
    final labels = [
      'leaderboard_today'.tr,
      'leaderboard_week'.tr,
      'leaderboard_overall'.tr,
    ];

    return AppSegmentedTabs(
      labels: labels,
      selectedIndex: periods.indexOf(selected),
      onChanged: (index) => onChanged(periods[index]),
    );
  }
}
