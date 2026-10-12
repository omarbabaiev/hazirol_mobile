import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/widgets/app_segmented_tabs.dart';
import 'package:hazirol_mobile/modules/leaderboard/leaderboard_period.dart';

class LeaderboardPeriodTabs extends StatelessWidget {
  final LeaderboardRange selected;
  final ValueChanged<LeaderboardRange> onChanged;

  const LeaderboardPeriodTabs({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final periods = LeaderboardRange.values;
    final labels = [
      'leaderboard_week'.tr,
      'leaderboard_month'.tr,
      'leaderboard_overall'.tr,
    ];

    return AppSegmentedTabs(
      labels: labels,
      selectedIndex: periods.indexOf(selected),
      onChanged: (index) => onChanged(periods[index]),
    );
  }
}
