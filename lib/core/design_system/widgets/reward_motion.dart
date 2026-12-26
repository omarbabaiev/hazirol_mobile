import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

enum RewardMotion {
  lessonStart('lesson_start'),
  topicMastered('topic_mastered'),
  mistakeFixed('mistake_fixed'),
  streakFreeze('streak_freeze'),
  streakUnfreeze('streak_unfreeze'),
  streakMilestone365('streak_milestone_365'),
  diamondWallet('diamond_wallet'),
  diamondSpend('diamond_spend'),
  mysteryGift('mystery_gift'),
  legendaryChest('legendary_chest'),
  badgeCollection('badge_collection'),
  comboFive('combo_five'),
  comboTen('combo_ten'),
  chestIdle('streak_chest_idle'),
  chestPress('streak_chest_press'),
  chestOpen('streak_chest_open'),
  burst('streak_reward_burst'),
  flame('streak_flame'),
  week('streak_milestone_7'),
  month('streak_milestone_30'),
  hundred('streak_milestone_100'),
  repair('streak_repair'),
  goal('daily_goal_complete'),
  correct('quiz_correct'),
  encourage('quiz_wrong_encouragement'),
  level('level_up'),
  topic('subject_unlock'),
  medal('achievement_unlock'),
  rankUp('rank_up'),
  rankDown('rank_down'),
  diamond('diamond_collect'),
  xp('xp_collect'),
  loading('loading_fox'),
  refresh('izi_refresh'),
  empty('empty_state_fox'),
  celebration('celebration_full_screen');

  const RewardMotion(this.name);
  final String name;
  String get path => 'assets/animations/$name.json';

  static RewardMotion streak(int days) => switch (days) {
        7 => week,
        30 => month,
        100 => hundred,
        365 => streakMilestone365,
        _ => flame,
      };
}

class RewardAnimation extends StatelessWidget {
  const RewardAnimation(this.motion, {super.key, this.size, this.controller});

  final RewardMotion motion;
  final double? size;
  final Animation<double>? controller;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce && motion == RewardMotion.celebration) {
      return const SizedBox.shrink();
    }
    return ExcludeSemantics(
      child: Lottie.asset(
        motion.path,
        key: ValueKey(motion),
        width: size,
        height: size,
        fit: motion == RewardMotion.celebration ? BoxFit.fill : BoxFit.contain,
        repeat: !reduce &&
            (motion == RewardMotion.loading || motion == RewardMotion.refresh),
        // A static frame can carry state (a locked or unclaimed chest).
        controller: reduce && controller is! AlwaysStoppedAnimation<double>
            ? const AlwaysStoppedAnimation(1.0)
            : controller,
      ),
    );
  }
}
