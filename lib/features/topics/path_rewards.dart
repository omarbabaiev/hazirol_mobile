import 'package:hazirol_mobile/features/rewards/highlights.dart';
import 'package:hazirol_mobile/features/rewards/highlight_player.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/widgets/streak_chest.dart';
import 'package:hazirol_mobile/features/topics/topics_controller.dart';

mixin PathRewards<T extends StatefulWidget> on State<T> {
  PathController? get pathController;
  bool get pathVisible => true;
  bool _showingAutoReward = false;
  bool _autoRewardScheduled = false;

  void scheduleAutoRewards() {
    final controller = pathController;
    if (controller == null || _showingAutoReward || _autoRewardScheduled) {
      return;
    }
    if (!controller.unlockedTopic &&
        !controller.newlyCompleted &&
        controller.newlyUnlockedChest == null) {
      return;
    }
    _autoRewardScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _autoRewardScheduled = false;
      if (!mounted ||
          !pathVisible ||
          _showingAutoReward ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      final showTopic = controller.takeUnlockedTopic();
      final showSubject = controller.takeNewlyCompleted();
      final chest = controller.takeNewlyUnlockedChest();
      final items = [
        if (showTopic) const HighlightItem(Highlight.topic, sample: false),
        if (showSubject) const HighlightItem(Highlight.subject, sample: false),
      ];
      if (items.isEmpty && chest == null) return;
      _showingAutoReward = true;
      try {
        if (items.isNotEmpty) {
          await Navigator.of(context).push(
            HighlightPlayer.route(context, items),
          );
        }
        if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
        if (chest != null &&
            !AppScope.of(context).rewards.state.claimed(chest)) {
          await showStreakChest(context, chest: chest);
        }
      } finally {
        _showingAutoReward = false;
        if (mounted) scheduleAutoRewards();
      }
    });
  }
}
